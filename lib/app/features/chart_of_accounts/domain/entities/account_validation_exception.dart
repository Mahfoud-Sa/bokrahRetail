/// Typed domain validation errors for Chart of Accounts operations.
///
/// The presentation layer translates each error code via `AppLocalizations`
/// so no hardcoded user-facing strings leak out of the domain or data layers.
enum AccountValidationError {
  duplicateCode,
  emptyCode,
  emptyName,
  parentNotFound,
  parentIsPosting,
  accountNotFound,
  cannotDeleteWithChildren,
  cannotDeleteWithTransactions,
  cannotConvertPostingWithTransactionsToHeader,
  cannotConvertHeaderWithChildrenToPosting,
  cannotConvertRootToPosting,
  cannotReparentToSelfOrDescendant,
  cannotReparentCrossRootWithTransactions,
  cannotReparentToRoot,
}

class AccountValidationException implements Exception {
  final AccountValidationError error;
  final String? detail;

  const AccountValidationException(this.error, {this.detail});

  @override
  String toString() =>
      'AccountValidationException(${error.name}${detail != null ? ': $detail' : ''})';
}
