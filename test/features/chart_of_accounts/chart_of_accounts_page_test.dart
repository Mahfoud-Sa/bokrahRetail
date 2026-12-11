import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/data/datasources/chart_of_accounts_local_datasource.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/data/datasources/chart_of_accounts_seed.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/data/models/account_model.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/data/repositories/chart_of_accounts_repository_impl.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/usecases/chart_of_accounts_usecases.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/cubits/chart_of_accounts_cubit.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/pages/chart_of_accounts_page.dart';

class _MemoryDataSource implements ChartOfAccountsLocalDataSource {
  List<AccountModel> _accounts = ChartOfAccountsSeed.defaultAccounts();

  @override
  Future<List<AccountModel>> getAllAccounts() async => List.from(_accounts);

  @override
  Future<void> saveAllAccounts(List<AccountModel> accounts) async {
    _accounts = List.from(accounts);
  }

  @override
  Future<List<AccountModel>> resetToDefaultSeed() async {
    _accounts = ChartOfAccountsSeed.defaultAccounts();
    return List.from(_accounts);
  }
}

ChartOfAccountsCubit _buildCubit() {
  final repo = ChartOfAccountsRepositoryImpl(
    localDataSource: _MemoryDataSource(),
  );
  return ChartOfAccountsCubit(
    getAllAccounts: GetAllAccountsUseCase(repo),
    suggestNextCode: SuggestNextAccountCodeUseCase(repo),
    createAccount: CreateAccountUseCase(repo),
    updateAccount: UpdateAccountUseCase(repo),
    deleteAccount: DeleteAccountUseCase(repo),
    toggleAccountActive: ToggleAccountActiveUseCase(repo),
    reparentAccount: ReparentAccountUseCase(repo),
  )..loadAccounts();
}

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets(
    'renders hierarchical Chart of Accounts, expands/collapses, and filters by search',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final cubit = _buildCubit();
      addTearDown(cubit.close);

      await tester.pumpWidget(
        _wrap(ChartOfAccountsPage(showAppBar: false, cubit: cubit)),
      );
      await tester.pumpAndSettle();

      // Root & level 2 accounts are visible on initial load
      expect(find.text('1000'), findsOneWidget);
      expect(find.text('1100'), findsOneWidget);
      expect(find.text('1101'), findsOneWidget);

      // Collapse All hides children
      await tester.tap(find.byKey(const ValueKey('coa_collapse_all_btn')));
      await tester.pumpAndSettle();
      expect(find.text('1000'), findsOneWidget);
      expect(find.text('1100'), findsNothing);

      // Search by Arabic name auto-expands matching path
      await tester.enterText(
        find.byKey(const ValueKey('coa_search_field')),
        'البنك الأهلي',
      );
      await tester.pumpAndSettle();
      expect(find.text('110201'), findsOneWidget);
    },
  );

  testWidgets('opens Add Sub-account dialog with auto-suggested code', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cubit = _buildCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      _wrap(
        ChartOfAccountsPage(showAppBar: false, cubit: cubit),
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();

    // Tap + Add Sub-account on 1100 (Current Assets)
    await tester.tap(find.byKey(const ValueKey('coa_add_sub_1100')));
    await tester.pumpAndSettle();

    // Auto-suggested next code after 1104 should be 1105
    expect(find.text('1105'), findsOneWidget);
  });
}
