import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_rbac_cubit.dart';
import 'package:bokrah_retailer/app/features/users/data/entities/user_entity.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Role and permission checks for defining and managing warehouses.
abstract final class WarehouseAccess {
  static bool canManage(BuildContext context) {
    try {
      final authState = context.read<AuthCubit>().state;
      if (authState.isGuest) return false;
      if (authState.roles.any((role) => role.toLowerCase().trim() == 'admin')) {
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
      final rbacState = context.read<StoreRbacCubit>().state;
      return rbacState.isCurrentMemberOwner ||
          rbacState.can('warehouses.manage') ||
          rbacState.can('store.inventory.manage') ||
          rbacState.can('store.settings.manage');
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requireManage(BuildContext context) async {
    if (canManage(context)) return true;
    if (!context.mounted) return false;

    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.lg),
        ),
        title: Row(
          children: [
            Icon(Icons.admin_panel_settings_outlined, color: tokens['danger']!),
            const SizedBox(width: BkSpace.sm),
            Expanded(child: Text(l10n.warehouseAdminRequiredTitle)),
          ],
        ),
        content: Text(
          l10n.warehouseAdminRequiredMessage,
          style: const TextStyle(height: 1.5),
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
