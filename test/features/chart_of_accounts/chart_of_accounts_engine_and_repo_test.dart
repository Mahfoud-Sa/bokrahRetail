import 'package:flutter_test/flutter_test.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/data/datasources/chart_of_accounts_local_datasource.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/data/datasources/chart_of_accounts_seed.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/data/models/account_model.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/data/repositories/chart_of_accounts_repository_impl.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_validation_exception.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/services/account_tree_engine.dart';

class _InMemoryChartOfAccountsDataSource
    implements ChartOfAccountsLocalDataSource {
  List<AccountModel> _items;

  _InMemoryChartOfAccountsDataSource([List<AccountModel>? initial])
    : _items = List<AccountModel>.from(
        initial ?? ChartOfAccountsSeed.defaultAccounts(),
      );

  @override
  Future<List<AccountModel>> getAllAccounts() async =>
      List<AccountModel>.from(_items);

  @override
  Future<void> saveAllAccounts(List<AccountModel> accounts) async {
    _items = List<AccountModel>.from(accounts);
  }

  @override
  Future<List<AccountModel>> resetToDefaultSeed() async {
    _items = ChartOfAccountsSeed.defaultAccounts();
    return List<AccountModel>.from(_items);
  }
}

void main() {
  group('AccountTreeEngine', () {
    test('suggests sequential codes across all hierarchy levels', () {
      final seeded = ChartOfAccountsSeed.defaultAccounts();

      // Root after 5000 -> 6000
      expect(AccountTreeEngine.suggestNextCode(seeded), '6000');

      // Level 2 under 1000 (has 1100, 1200) -> 1300
      expect(
        AccountTreeEngine.suggestNextCode(seeded, parentId: 'acc_1000'),
        '1300',
      );

      // Level 3 under 1100 (has 1101..1104) -> 1105
      expect(
        AccountTreeEngine.suggestNextCode(seeded, parentId: 'acc_1100'),
        '1105',
      );

      // Level 4 under 1102 (has 110201) -> 110202
      expect(
        AccountTreeEngine.suggestNextCode(seeded, parentId: 'acc_1102'),
        '110202',
      );
    });

    test('builds nested tree and rolls up balances to header accounts', () {
      final seeded = ChartOfAccountsSeed.defaultAccounts();
      final tree = AccountTreeEngine.buildTree(seeded);

      expect(tree.length, 5);
      final assets = tree.firstWhere((n) => n.account.code == '1000');
      final currentAssets = assets.children.firstWhere(
        (n) => n.account.code == '1100',
      );

      // 25400 + 148500 + 18250 + 92000 = 284150
      expect(currentAssets.rollupBalance, 284150.0);
      // Current Assets (284150) + Fixed Assets (34000 + 21000 = 55000) = 339150
      expect(assets.rollupBalance, 339150.0);
    });

    test(
      'filters tree by Arabic name, English name, or code preserving ancestors',
      () {
        final tree = AccountTreeEngine.buildTree(
          ChartOfAccountsSeed.defaultAccounts(),
        );

        final byArabic = AccountTreeEngine.filterTree(
          tree,
          query: 'البنك الأهلي',
        );
        expect(byArabic.length, 1);
        expect(byArabic.first.account.code, '1000');
        expect(byArabic.first.children.first.account.code, '1100');
        expect(
          byArabic.first.children.first.children.first.account.code,
          '1102',
        );
        expect(
          byArabic
              .first
              .children
              .first
              .children
              .first
              .children
              .first
              .account
              .code,
          '110201',
        );

        final byEnglish = AccountTreeEngine.filterTree(
          tree,
          query: 'VAT Payable',
        );
        expect(byEnglish.length, 1);
        expect(byEnglish.first.account.code, '2000');

        final byCode = AccountTreeEngine.filterTree(tree, query: '5202');
        expect(byCode.length, 1);
        expect(byCode.first.account.code, '5000');
      },
    );
  });

  group('ChartOfAccountsRepositoryImpl validation rules', () {
    late _InMemoryChartOfAccountsDataSource ds;
    late ChartOfAccountsRepositoryImpl repo;

    setUp(() {
      ds = _InMemoryChartOfAccountsDataSource();
      repo = ChartOfAccountsRepositoryImpl(localDataSource: ds);
    });

    test(
      'inherits accountType and normalBalance from parent and auto-generates code',
      () async {
        final created = await repo.createAccount(
          parentId: 'acc_2100',
          code: null,
          nameAr: 'قروض قصيرة الأجل',
          nameEn: 'Short-term Loans',
          accountType: AccountType
              .asset, // intentionally mismatched; must inherit Liability
          isPosting: true,
        );

        expect(created.code, '2104');
        expect(created.accountType, AccountType.liability);
        expect(created.normalBalance, NormalBalance.credit);
        expect(created.level, 3);
        expect(created.isPosting, isTrue);
      },
    );

    test('prevents creating a sub-account under a Posting account', () async {
      await expectLater(
        () => repo.createAccount(
          parentId: 'acc_1101', // Main Cash Box (Posting)
          code: '110101',
          nameAr: 'صندوق فرعي',
          nameEn: 'Sub Cash',
          accountType: null,
          isPosting: true,
        ),
        throwsA(
          isA<AccountValidationException>().having(
            (e) => e.error,
            'error',
            AccountValidationError.parentIsPosting,
          ),
        ),
      );
    });

    test(
      'prevents deleting an account with children or linked transactions',
      () async {
        // Has children
        await expectLater(
          () => repo.deleteAccount('acc_1100'),
          throwsA(
            isA<AccountValidationException>().having(
              (e) => e.error,
              'error',
              AccountValidationError.cannotDeleteWithChildren,
            ),
          ),
        );

        // Has transactions
        await expectLater(
          () => repo.deleteAccount('acc_1101'),
          throwsA(
            isA<AccountValidationException>().having(
              (e) => e.error,
              'error',
              AccountValidationError.cannotDeleteWithTransactions,
            ),
          ),
        );

        // Leaf without transactions can be deleted
        await repo.deleteAccount('acc_5203');
        final remaining = await repo.getAllAccounts();
        expect(remaining.any((a) => a.id == 'acc_5203'), isFalse);
      },
    );

    test(
      'prevents converting Posting account with transactions to Header',
      () async {
        await expectLater(
          () => repo.updateAccount(
            id: 'acc_1101',
            code: '1101',
            nameAr: 'الصندوق الرئيسي',
            nameEn: 'Main Cash Box',
            isPosting: false,
            isActive: true,
          ),
          throwsA(
            isA<AccountValidationException>().having(
              (e) => e.error,
              'error',
              AccountValidationError
                  .cannotConvertPostingWithTransactionsToHeader,
            ),
          ),
        );
      },
    );

    test(
      'prevents converting Header account with children to Posting',
      () async {
        await expectLater(
          () => repo.updateAccount(
            id: 'acc_1100',
            code: '1100',
            nameAr: 'الأصول المتداولة',
            nameEn: 'Current Assets',
            isPosting: true,
            isActive: true,
          ),
          throwsA(
            isA<AccountValidationException>().having(
              (e) => e.error,
              'error',
              AccountValidationError.cannotConvertHeaderWithChildrenToPosting,
            ),
          ),
        );
      },
    );

    test(
      're-parents safely, blocks cycles, and blocks cross-root moves with transactions',
      () async {
        // Cycle check: moving 1100 under its child 1102
        await expectLater(
          () => repo.reparentAccount(id: 'acc_1100', newParentId: 'acc_1102'),
          throwsA(
            isA<AccountValidationException>().having(
              (e) => e.error,
              'error',
              AccountValidationError.cannotReparentToSelfOrDescendant,
            ),
          ),
        );

        // Cross-root move when account has transactions
        await expectLater(
          () => repo.reparentAccount(id: 'acc_1101', newParentId: 'acc_2100'),
          throwsA(
            isA<AccountValidationException>().having(
              (e) => e.error,
              'error',
              AccountValidationError.cannotReparentCrossRootWithTransactions,
            ),
          ),
        );

        // Valid move of transaction-free account (5203 Utilities) under 5000 directly
        await repo.reparentAccount(id: 'acc_5203', newParentId: 'acc_5000');
        final all = await repo.getAllAccounts();
        final moved = all.firstWhere((a) => a.id == 'acc_5203');
        expect(moved.parentId, 'acc_5000');
        expect(moved.level, 2);
        expect(moved.accountType, AccountType.expense);
        expect(moved.normalBalance, NormalBalance.debit);
      },
    );
  });
}
