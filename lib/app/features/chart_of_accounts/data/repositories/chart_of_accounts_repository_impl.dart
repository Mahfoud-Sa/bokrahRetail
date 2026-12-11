import 'package:bokrah_retailer/app/features/chart_of_accounts/data/datasources/chart_of_accounts_local_datasource.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/data/models/account_model.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_validation_exception.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/repositories/chart_of_accounts_repository.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/services/account_tree_engine.dart';

class ChartOfAccountsRepositoryImpl implements ChartOfAccountsRepository {
  final ChartOfAccountsLocalDataSource _localDataSource;

  const ChartOfAccountsRepositoryImpl({
    required ChartOfAccountsLocalDataSource localDataSource,
  }) : _localDataSource = localDataSource;

  @override
  Future<List<AccountEntity>> getAllAccounts() async {
    return _localDataSource.getAllAccounts();
  }

  @override
  Future<String> suggestNextCode({String? parentId}) async {
    final accounts = await _localDataSource.getAllAccounts();
    return AccountTreeEngine.suggestNextCode(accounts, parentId: parentId);
  }

  @override
  Future<AccountEntity> createAccount({
    required String? parentId,
    required String? code,
    required String nameAr,
    required String nameEn,
    required AccountType? accountType,
    required bool isPosting,
  }) async {
    final trimmedAr = nameAr.trim();
    final trimmedEn = nameEn.trim();
    if (trimmedAr.isEmpty && trimmedEn.isEmpty) {
      throw const AccountValidationException(AccountValidationError.emptyName);
    }

    final accounts = List<AccountModel>.from(
      await _localDataSource.getAllAccounts(),
    );

    AccountModel? parent;
    if (parentId != null) {
      final parentIndex = accounts.indexWhere((a) => a.id == parentId);
      if (parentIndex == -1) {
        throw const AccountValidationException(
          AccountValidationError.parentNotFound,
        );
      }
      parent = accounts[parentIndex];
      if (parent.isPosting) {
        throw const AccountValidationException(
          AccountValidationError.parentIsPosting,
        );
      }
    }

    final resolvedType =
        parent?.accountType ?? accountType ?? AccountType.asset;
    final resolvedNormalBalance = resolvedType.defaultNormalBalance;
    final resolvedIsPosting = parent == null ? false : isPosting;
    final resolvedCode = (code == null || code.trim().isEmpty)
        ? AccountTreeEngine.suggestNextCode(accounts, parentId: parentId)
        : code.trim();

    if (resolvedCode.isEmpty) {
      throw const AccountValidationException(AccountValidationError.emptyCode);
    }

    final codeExists = accounts.any(
      (a) => a.code.trim().toLowerCase() == resolvedCode.toLowerCase(),
    );
    if (codeExists) {
      throw AccountValidationException(
        AccountValidationError.duplicateCode,
        detail: resolvedCode,
      );
    }

    final now = DateTime.now();
    final created = AccountModel(
      id: 'acc_${now.microsecondsSinceEpoch}',
      code: resolvedCode,
      nameAr: trimmedAr.isEmpty ? trimmedEn : trimmedAr,
      nameEn: trimmedEn.isEmpty ? trimmedAr : trimmedEn,
      parentId: parent?.id,
      accountType: resolvedType,
      normalBalance: resolvedNormalBalance,
      isPosting: resolvedIsPosting,
      level: (parent?.level ?? 0) + 1,
      isActive: true,
      currentBalance: 0.0,
      hasTransactions: false,
      createdAt: now,
      updatedAt: now,
    );

    accounts.add(created);
    await _localDataSource.saveAllAccounts(accounts);
    return created;
  }

  @override
  Future<AccountEntity> updateAccount({
    required String id,
    required String code,
    required String nameAr,
    required String nameEn,
    required bool isPosting,
    required bool isActive,
  }) async {
    final trimmedCode = code.trim();
    final trimmedAr = nameAr.trim();
    final trimmedEn = nameEn.trim();

    if (trimmedCode.isEmpty) {
      throw const AccountValidationException(AccountValidationError.emptyCode);
    }
    if (trimmedAr.isEmpty && trimmedEn.isEmpty) {
      throw const AccountValidationException(AccountValidationError.emptyName);
    }

    final accounts = List<AccountModel>.from(
      await _localDataSource.getAllAccounts(),
    );
    final index = accounts.indexWhere((a) => a.id == id);
    if (index == -1) {
      throw const AccountValidationException(
        AccountValidationError.accountNotFound,
      );
    }

    final existing = accounts[index];

    // Rule: Prevent converting a Posting account with transactions into a Header account.
    if (existing.isPosting && !isPosting && existing.hasTransactions) {
      throw const AccountValidationException(
        AccountValidationError.cannotConvertPostingWithTransactionsToHeader,
      );
    }

    // Rule: Root accounts must remain Header accounts.
    if (existing.isRoot && isPosting) {
      throw const AccountValidationException(
        AccountValidationError.cannotConvertRootToPosting,
      );
    }

    // Rule: Prevent converting a Header account with child accounts into a Posting account.
    if (!existing.isPosting && isPosting) {
      final hasChildren = accounts.any((a) => a.parentId == id);
      if (hasChildren) {
        throw const AccountValidationException(
          AccountValidationError.cannotConvertHeaderWithChildrenToPosting,
        );
      }
    }

    // Rule: Account code must remain unique.
    final duplicate = accounts.any(
      (a) =>
          a.id != id &&
          a.code.trim().toLowerCase() == trimmedCode.toLowerCase(),
    );
    if (duplicate) {
      throw AccountValidationException(
        AccountValidationError.duplicateCode,
        detail: trimmedCode,
      );
    }

    final updated = AccountModel.fromEntity(
      existing.copyWith(
        code: trimmedCode,
        nameAr: trimmedAr.isEmpty ? trimmedEn : trimmedAr,
        nameEn: trimmedEn.isEmpty ? trimmedAr : trimmedEn,
        isPosting: isPosting,
        isActive: isActive,
        updatedAt: DateTime.now(),
      ),
    );

    accounts[index] = updated;
    await _localDataSource.saveAllAccounts(accounts);
    return updated;
  }

  @override
  Future<void> deleteAccount(String id) async {
    final accounts = List<AccountModel>.from(
      await _localDataSource.getAllAccounts(),
    );
    final index = accounts.indexWhere((a) => a.id == id);
    if (index == -1) {
      throw const AccountValidationException(
        AccountValidationError.accountNotFound,
      );
    }

    final existing = accounts[index];

    // Rule: Prevent deleting an account if it has child accounts.
    final hasChildren = accounts.any((a) => a.parentId == id);
    if (hasChildren) {
      throw const AccountValidationException(
        AccountValidationError.cannotDeleteWithChildren,
      );
    }

    // Rule: Prevent deleting an account if it has linked journal entries.
    if (existing.hasTransactions) {
      throw const AccountValidationException(
        AccountValidationError.cannotDeleteWithTransactions,
      );
    }

    accounts.removeAt(index);
    await _localDataSource.saveAllAccounts(accounts);
  }

  @override
  Future<AccountEntity> toggleAccountActive(String id, bool isActive) async {
    final accounts = List<AccountModel>.from(
      await _localDataSource.getAllAccounts(),
    );
    final index = accounts.indexWhere((a) => a.id == id);
    if (index == -1) {
      throw const AccountValidationException(
        AccountValidationError.accountNotFound,
      );
    }

    final updated = AccountModel.fromEntity(
      accounts[index].copyWith(isActive: isActive, updatedAt: DateTime.now()),
    );
    accounts[index] = updated;
    await _localDataSource.saveAllAccounts(accounts);
    return updated;
  }

  @override
  Future<void> reparentAccount({
    required String id,
    required String newParentId,
  }) async {
    final accounts = List<AccountModel>.from(
      await _localDataSource.getAllAccounts(),
    );
    final index = accounts.indexWhere((a) => a.id == id);
    if (index == -1) {
      throw const AccountValidationException(
        AccountValidationError.accountNotFound,
      );
    }
    final targetIndex = accounts.indexWhere((a) => a.id == newParentId);
    if (targetIndex == -1) {
      throw const AccountValidationException(
        AccountValidationError.parentNotFound,
      );
    }

    final account = accounts[index];
    final newParent = accounts[targetIndex];

    if (newParent.isPosting) {
      throw const AccountValidationException(
        AccountValidationError.parentIsPosting,
      );
    }

    if (AccountTreeEngine.isSelfOrDescendant(
      accounts,
      ancestorId: id,
      candidateDescendantId: newParentId,
    )) {
      throw const AccountValidationException(
        AccountValidationError.cannotReparentToSelfOrDescendant,
      );
    }

    final subtreeIds = AccountTreeEngine.collectSubtreeIds(accounts, id);
    final crossRoot = newParent.accountType != account.accountType;
    if (crossRoot) {
      final subtreeHasTx = accounts.any(
        (a) => subtreeIds.contains(a.id) && a.hasTransactions,
      );
      if (subtreeHasTx) {
        throw const AccountValidationException(
          AccountValidationError.cannotReparentCrossRootWithTransactions,
        );
      }
    }

    final levelDelta = (newParent.level + 1) - account.level;
    final now = DateTime.now();

    for (var i = 0; i < accounts.length; i++) {
      final node = accounts[i];
      if (!subtreeIds.contains(node.id)) continue;

      accounts[i] = AccountModel.fromEntity(
        node.copyWith(
          parentId: node.id == id ? newParent.id : node.parentId,
          level: node.level + levelDelta,
          accountType: newParent.accountType,
          normalBalance: newParent.normalBalance,
          updatedAt: now,
        ),
      );
    }

    await _localDataSource.saveAllAccounts(accounts);
  }

  @override
  Future<void> resetToDefaultSeed() async {
    await _localDataSource.resetToDefaultSeed();
  }
}
