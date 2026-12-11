import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_rbac_cubit.dart';
import 'package:bokrah_retailer/app/features/users/data/entities/user_entity.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Access control helper for Admin / Store Owner supplier management.
///
/// Mirrors [CompanyAccess]: non-admin operators can still view the Suppliers
/// directory and select suppliers on Purchase Invoices, while create, edit,
/// status toggle, and delete operations require Admin or Store Owner access.
class SupplierAccess {
  static bool canManage(BuildContext context) {
    try {
      final roles = context.read<AuthCubit>().state.roles;
      if (roles.any((role) => role.toLowerCase().trim() == 'admin')) {
        return true;
      }
    } catch (_) {}

    try {
      if (context.read<SessionCubit>().state.currentOperator?.role ==
          OperatorRole.admin) {
        return true;
      }
    } catch (_) {}

    try {
      final state = context.read<StoreRbacCubit>().state;
      return state.isCurrentMemberOwner ||
          state.can('store.settings.manage') ||
          state.can('store.inventory.manage');
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requireManage(BuildContext context) async {
    if (canManage(context)) return true;
    if (!context.mounted) return false;

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.lg),
        ),
        title: Row(
          children: [
            Icon(
              Icons.admin_panel_settings_outlined,
              color: theme.colorScheme.error,
            ),
            const SizedBox(width: BkSpace.sm),
            Expanded(child: Text(l10n.supplierAdminRequiredTitle)),
          ],
        ),
        content: Text(
          l10n.supplierAdminRequiredMessage,
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
    return false;
  }
}
