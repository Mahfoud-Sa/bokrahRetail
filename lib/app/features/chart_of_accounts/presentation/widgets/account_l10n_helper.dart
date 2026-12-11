import 'package:flutter/material.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_validation_exception.dart';

/// Presentation helpers mapping Chart of Accounts domain enums and errors to
/// localized text, icons, and theme-aware semantic colors.
class AccountL10nHelper {
  const AccountL10nHelper._();

  static String accountTypeLabel(AppLocalizations l10n, AccountType type) {
    switch (type) {
      case AccountType.asset:
        return l10n.coaTypeAsset;
      case AccountType.liability:
        return l10n.coaTypeLiability;
      case AccountType.equity:
        return l10n.coaTypeEquity;
      case AccountType.revenue:
        return l10n.coaTypeRevenue;
      case AccountType.expense:
        return l10n.coaTypeExpense;
    }
  }

  static String normalBalanceLabel(
    AppLocalizations l10n,
    NormalBalance normalBalance,
  ) {
    switch (normalBalance) {
      case NormalBalance.debit:
        return l10n.coaNormalDebit;
      case NormalBalance.credit:
        return l10n.coaNormalCredit;
    }
  }

  static IconData accountTypeIcon(AccountType type) {
    switch (type) {
      case AccountType.asset:
        return Icons.account_balance_wallet_outlined;
      case AccountType.liability:
        return Icons.credit_card_outlined;
      case AccountType.equity:
        return Icons.pie_chart_outline_rounded;
      case AccountType.revenue:
        return Icons.trending_up_rounded;
      case AccountType.expense:
        return Icons.trending_down_rounded;
    }
  }

  static Color accountTypeColor(ColorScheme scheme, AccountType type) {
    switch (type) {
      case AccountType.asset:
        return scheme.primary;
      case AccountType.liability:
        return scheme.error;
      case AccountType.equity:
        return scheme.tertiary;
      case AccountType.revenue:
        return scheme.secondary;
      case AccountType.expense:
        return scheme.errorContainer == scheme.surface
            ? scheme.error
            : scheme.onTertiaryContainer;
    }
  }

  static String validationErrorMessage(
    AppLocalizations l10n,
    AccountValidationError error,
  ) {
    switch (error) {
      case AccountValidationError.duplicateCode:
        return l10n.coaErrDuplicateCode;
      case AccountValidationError.emptyCode:
        return l10n.coaErrEmptyCode;
      case AccountValidationError.emptyName:
        return l10n.coaErrEmptyName;
      case AccountValidationError.parentNotFound:
        return l10n.coaErrParentNotFound;
      case AccountValidationError.parentIsPosting:
        return l10n.coaErrParentIsPosting;
      case AccountValidationError.accountNotFound:
        return l10n.coaErrAccountNotFound;
      case AccountValidationError.cannotDeleteWithChildren:
        return l10n.coaErrDeleteHasChildren;
      case AccountValidationError.cannotDeleteWithTransactions:
        return l10n.coaErrDeleteHasTransactions;
      case AccountValidationError.cannotConvertPostingWithTransactionsToHeader:
        return l10n.coaErrConvertPostingWithTx;
      case AccountValidationError.cannotConvertHeaderWithChildrenToPosting:
        return l10n.coaErrConvertHeaderWithChildren;
      case AccountValidationError.cannotConvertRootToPosting:
        return l10n.coaErrConvertRootToPosting;
      case AccountValidationError.cannotReparentToSelfOrDescendant:
        return l10n.coaErrReparentCycle;
      case AccountValidationError.cannotReparentCrossRootWithTransactions:
        return l10n.coaErrReparentCrossRootTx;
      case AccountValidationError.cannotReparentToRoot:
        return l10n.coaErrGeneric;
    }
  }

  static String formatBalance(double amount) {
    final negative = amount < 0;
    final abs = amount.abs();
    final fixed = abs.toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final buffer = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      final remaining = intPart.length - i;
      buffer.write(intPart[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(',');
      }
    }
    return '${negative ? '-' : ''}${buffer.toString()}.${parts[1]}';
  }
}
