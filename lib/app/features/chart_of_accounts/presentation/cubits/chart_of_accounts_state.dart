import 'package:equatable/equatable.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_validation_exception.dart';

abstract class ChartOfAccountsState extends Equatable {
  const ChartOfAccountsState();

  @override
  List<Object?> get props => [];
}

class ChartOfAccountsInitial extends ChartOfAccountsState {
  const ChartOfAccountsInitial();
}

class ChartOfAccountsLoading extends ChartOfAccountsState {
  const ChartOfAccountsLoading();
}

class ChartOfAccountsLoaded extends ChartOfAccountsState {
  final List<AccountEntity> flatAccounts;
  final List<AccountTreeNode> fullTree;
  final List<AccountTreeNode> visibleTree;
  final Set<String> expandedIds;
  final String searchQuery;
  final AccountType? typeFilter;
  final bool showInactive;
  final AccountValidationError? lastValidationError;

  const ChartOfAccountsLoaded({
    required this.flatAccounts,
    required this.fullTree,
    required this.visibleTree,
    required this.expandedIds,
    this.searchQuery = '',
    this.typeFilter,
    this.showInactive = true,
    this.lastValidationError,
  });

  int get totalCount => flatAccounts.length;
  int get postingCount => flatAccounts.where((a) => a.isPosting).length;
  int get headerCount => flatAccounts.where((a) => a.isHeader).length;

  /// Rollup balance of a given root [AccountType].
  double totalBalanceForType(AccountType type) {
    return fullTree
        .where((node) => node.account.accountType == type)
        .fold<double>(0.0, (sum, node) => sum + node.rollupBalance);
  }

  ChartOfAccountsLoaded copyWith({
    List<AccountEntity>? flatAccounts,
    List<AccountTreeNode>? fullTree,
    List<AccountTreeNode>? visibleTree,
    Set<String>? expandedIds,
    String? searchQuery,
    AccountType? typeFilter,
    bool clearTypeFilter = false,
    bool? showInactive,
    AccountValidationError? lastValidationError,
    bool clearLastValidationError = false,
  }) {
    return ChartOfAccountsLoaded(
      flatAccounts: flatAccounts ?? this.flatAccounts,
      fullTree: fullTree ?? this.fullTree,
      visibleTree: visibleTree ?? this.visibleTree,
      expandedIds: expandedIds ?? this.expandedIds,
      searchQuery: searchQuery ?? this.searchQuery,
      typeFilter: clearTypeFilter ? null : (typeFilter ?? this.typeFilter),
      showInactive: showInactive ?? this.showInactive,
      lastValidationError: clearLastValidationError
          ? null
          : (lastValidationError ?? this.lastValidationError),
    );
  }

  @override
  List<Object?> get props => [
    flatAccounts,
    fullTree,
    visibleTree,
    expandedIds,
    searchQuery,
    typeFilter,
    showInactive,
    lastValidationError,
  ];
}

class ChartOfAccountsError extends ChartOfAccountsState {
  final String message;

  const ChartOfAccountsError(this.message);

  @override
  List<Object?> get props => [message];
}
