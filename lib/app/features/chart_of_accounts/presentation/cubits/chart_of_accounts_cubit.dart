import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_validation_exception.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/services/account_tree_engine.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/usecases/chart_of_accounts_usecases.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/cubits/chart_of_accounts_state.dart';

class ChartOfAccountsCubit extends Cubit<ChartOfAccountsState> {
  final GetAllAccountsUseCase _getAllAccounts;
  final SuggestNextAccountCodeUseCase _suggestNextCode;
  final CreateAccountUseCase _createAccount;
  final UpdateAccountUseCase _updateAccount;
  final DeleteAccountUseCase _deleteAccount;
  final ToggleAccountActiveUseCase _toggleAccountActive;
  final ReparentAccountUseCase _reparentAccount;

  ChartOfAccountsCubit({
    required GetAllAccountsUseCase getAllAccounts,
    required SuggestNextAccountCodeUseCase suggestNextCode,
    required CreateAccountUseCase createAccount,
    required UpdateAccountUseCase updateAccount,
    required DeleteAccountUseCase deleteAccount,
    required ToggleAccountActiveUseCase toggleAccountActive,
    required ReparentAccountUseCase reparentAccount,
  }) : _getAllAccounts = getAllAccounts,
       _suggestNextCode = suggestNextCode,
       _createAccount = createAccount,
       _updateAccount = updateAccount,
       _deleteAccount = deleteAccount,
       _toggleAccountActive = toggleAccountActive,
       _reparentAccount = reparentAccount,
       super(const ChartOfAccountsInitial());

  Future<void> loadAccounts({bool preserveExpansion = false}) async {
    final prevState = state is ChartOfAccountsLoaded
        ? state as ChartOfAccountsLoaded
        : null;

    if (prevState == null) {
      emit(const ChartOfAccountsLoading());
    }

    try {
      final flat = await _getAllAccounts();
      final fullTree = AccountTreeEngine.buildTree(flat);

      final expandedIds = preserveExpansion && prevState != null
          ? Set<String>.from(prevState.expandedIds)
          : flat
                .where((a) => a.level <= 2 && a.isHeader)
                .map((a) => a.id)
                .toSet();

      final searchQuery = prevState?.searchQuery ?? '';
      final typeFilter = prevState?.typeFilter;
      final showInactive = prevState?.showInactive ?? true;

      final visibleTree = AccountTreeEngine.filterTree(
        fullTree,
        query: searchQuery,
        typeFilter: typeFilter,
        showInactive: showInactive,
      );

      emit(
        ChartOfAccountsLoaded(
          flatAccounts: flat,
          fullTree: fullTree,
          visibleTree: visibleTree,
          expandedIds: expandedIds,
          searchQuery: searchQuery,
          typeFilter: typeFilter,
          showInactive: showInactive,
        ),
      );
    } catch (e) {
      emit(ChartOfAccountsError(e.toString()));
    }
  }

  void setSearchQuery(String query) {
    final current = state;
    if (current is! ChartOfAccountsLoaded) return;

    final visibleTree = AccountTreeEngine.filterTree(
      current.fullTree,
      query: query,
      typeFilter: current.typeFilter,
      showInactive: current.showInactive,
    );

    // Auto-expand matching branches while searching so matches are immediately visible.
    final nextExpanded = query.trim().isNotEmpty
        ? _collectAllHeaderIds(visibleTree)
        : current.expandedIds;

    emit(
      current.copyWith(
        searchQuery: query,
        visibleTree: visibleTree,
        expandedIds: nextExpanded,
        clearLastValidationError: true,
      ),
    );
  }

  void setTypeFilter(AccountType? type) {
    final current = state;
    if (current is! ChartOfAccountsLoaded) return;

    final visibleTree = AccountTreeEngine.filterTree(
      current.fullTree,
      query: current.searchQuery,
      typeFilter: type,
      showInactive: current.showInactive,
    );

    emit(
      current.copyWith(
        typeFilter: type,
        clearTypeFilter: type == null,
        visibleTree: visibleTree,
        clearLastValidationError: true,
      ),
    );
  }

  void toggleShowInactive(bool value) {
    final current = state;
    if (current is! ChartOfAccountsLoaded) return;

    final visibleTree = AccountTreeEngine.filterTree(
      current.fullTree,
      query: current.searchQuery,
      typeFilter: current.typeFilter,
      showInactive: value,
    );

    emit(
      current.copyWith(
        showInactive: value,
        visibleTree: visibleTree,
        clearLastValidationError: true,
      ),
    );
  }

  void toggleNodeExpanded(String accountId) {
    final current = state;
    if (current is! ChartOfAccountsLoaded) return;

    final next = Set<String>.from(current.expandedIds);
    if (!next.add(accountId)) {
      next.remove(accountId);
    }
    emit(current.copyWith(expandedIds: next, clearLastValidationError: true));
  }

  void expandAll() {
    final current = state;
    if (current is! ChartOfAccountsLoaded) return;

    final allHeaders = current.flatAccounts
        .where((a) => a.isHeader)
        .map((a) => a.id)
        .toSet();
    emit(
      current.copyWith(expandedIds: allHeaders, clearLastValidationError: true),
    );
  }

  void collapseAll() {
    final current = state;
    if (current is! ChartOfAccountsLoaded) return;

    emit(
      current.copyWith(
        expandedIds: const <String>{},
        clearLastValidationError: true,
      ),
    );
  }

  Future<String> suggestNextCode({String? parentId}) {
    return _suggestNextCode(parentId: parentId);
  }

  Future<AccountValidationError?> createAccount({
    required String? parentId,
    String? code,
    required String nameAr,
    required String nameEn,
    AccountType? accountType,
    required bool isPosting,
  }) async {
    try {
      await _createAccount(
        parentId: parentId,
        code: code,
        nameAr: nameAr,
        nameEn: nameEn,
        accountType: accountType,
        isPosting: isPosting,
      );
      if (parentId != null && state is ChartOfAccountsLoaded) {
        final current = state as ChartOfAccountsLoaded;
        final nextExpanded = Set<String>.from(current.expandedIds)
          ..add(parentId);
        emit(current.copyWith(expandedIds: nextExpanded));
      }
      await loadAccounts(preserveExpansion: true);
      return null;
    } on AccountValidationException catch (e) {
      _recordValidationError(e.error);
      return e.error;
    }
  }

  Future<AccountValidationError?> updateAccount({
    required String id,
    required String code,
    required String nameAr,
    required String nameEn,
    required bool isPosting,
    required bool isActive,
  }) async {
    try {
      await _updateAccount(
        id: id,
        code: code,
        nameAr: nameAr,
        nameEn: nameEn,
        isPosting: isPosting,
        isActive: isActive,
      );
      await loadAccounts(preserveExpansion: true);
      return null;
    } on AccountValidationException catch (e) {
      _recordValidationError(e.error);
      return e.error;
    }
  }

  Future<AccountValidationError?> deleteAccount(String id) async {
    try {
      await _deleteAccount(id);
      await loadAccounts(preserveExpansion: true);
      return null;
    } on AccountValidationException catch (e) {
      _recordValidationError(e.error);
      return e.error;
    }
  }

  Future<AccountValidationError?> toggleAccountActive(
    String id,
    bool isActive,
  ) async {
    try {
      await _toggleAccountActive(id, isActive);
      await loadAccounts(preserveExpansion: true);
      return null;
    } on AccountValidationException catch (e) {
      _recordValidationError(e.error);
      return e.error;
    }
  }

  Future<AccountValidationError?> reparentAccount({
    required String id,
    required String newParentId,
  }) async {
    try {
      await _reparentAccount(id: id, newParentId: newParentId);
      if (state is ChartOfAccountsLoaded) {
        final current = state as ChartOfAccountsLoaded;
        final nextExpanded = Set<String>.from(current.expandedIds)
          ..add(newParentId);
        emit(current.copyWith(expandedIds: nextExpanded));
      }
      await loadAccounts(preserveExpansion: true);
      return null;
    } on AccountValidationException catch (e) {
      _recordValidationError(e.error);
      return e.error;
    }
  }

  void _recordValidationError(AccountValidationError error) {
    final current = state;
    if (current is ChartOfAccountsLoaded) {
      emit(current.copyWith(lastValidationError: error));
    }
  }

  Set<String> _collectAllHeaderIds(List<AccountTreeNode> nodes) {
    final ids = <String>{};
    void visit(AccountTreeNode node) {
      if (node.children.isNotEmpty) {
        ids.add(node.account.id);
        for (final child in node.children) {
          visit(child);
        }
      }
    }

    for (final n in nodes) {
      visit(n);
    }
    return ids;
  }
}
