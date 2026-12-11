import 'package:flutter/material.dart';
import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/widgets/account_l10n_helper.dart';

/// Interactive hierarchical row for a single [AccountTreeNode].
class AccountTreeTile extends StatelessWidget {
  final AccountTreeNode node;
  final int depth;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final VoidCallback? onAddSubAccount;
  final VoidCallback onEdit;
  final VoidCallback? onMove;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;

  const AccountTreeTile({
    super.key,
    required this.node,
    required this.depth,
    required this.isExpanded,
    required this.onToggleExpand,
    this.onAddSubAccount,
    required this.onEdit,
    this.onMove,
    required this.onToggleActive,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final account = node.account;
    final typeColor = AccountL10nHelper.accountTypeColor(
      scheme,
      account.accountType,
    );
    final normalColor = account.normalBalance == NormalBalance.debit
        ? scheme.primary
        : scheme.secondary;
    final secondaryName = account.secondaryName(isArabic);

    final indent = depth * 28.0;

    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent, bottom: 4),
      child: Opacity(
        opacity: account.isActive ? 1.0 : 0.62,
        child: Material(
          color: account.isRoot
              ? scheme.surfaceContainerHigh.withValues(alpha: 0.7)
              : (account.isHeader
                    ? scheme.surfaceContainerLow
                    : scheme.surface),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BkRadius.md),
            side: BorderSide(
              color: account.isRoot
                  ? typeColor.withValues(alpha: 0.35)
                  : scheme.outlineVariant.withValues(alpha: 0.55),
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(BkRadius.md),
            onTap: node.hasChildren ? onToggleExpand : null,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 12, 10),
              child: Row(
                children: [
                  // Expand / Collapse chevron
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: node.hasChildren
                        ? IconButton(
                            key: ValueKey('coa_expand_${account.code}'),
                            padding: EdgeInsets.zero,
                            iconSize: 20,
                            onPressed: onToggleExpand,
                            icon: Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_down_rounded
                                  : (isArabic
                                        ? Icons.keyboard_arrow_left_rounded
                                        : Icons.keyboard_arrow_right_rounded),
                              color: scheme.onSurfaceVariant,
                            ),
                          )
                        : Center(
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: scheme.outlineVariant,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                  ),

                  const SizedBox(width: 6),

                  // Header folder vs Posting ledger icon
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: typeColor.withValues(
                        alpha: account.isHeader ? 0.14 : 0.08,
                      ),
                      borderRadius: BorderRadius.circular(BkRadius.sm),
                    ),
                    child: Icon(
                      account.isHeader
                          ? (isExpanded && node.hasChildren
                                ? Icons.folder_open_rounded
                                : Icons.folder_rounded)
                          : Icons.receipt_long_outlined,
                      size: 18,
                      color: typeColor,
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Code pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(BkRadius.sm),
                    ),
                    child: Text(
                      account.code,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Bilingual account name & badges
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                account.localizedName(isArabic),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: account.isHeader
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (secondaryName != null) ...[
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  secondaryName,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _AccountBadge(
                              label: AccountL10nHelper.accountTypeLabel(
                                l10n,
                                account.accountType,
                              ),
                              color: typeColor,
                            ),
                            _AccountBadge(
                              label: AccountL10nHelper.normalBalanceLabel(
                                l10n,
                                account.normalBalance,
                              ),
                              color: normalColor,
                            ),
                            _AccountBadge(
                              label: account.isHeader
                                  ? l10n.coaHeaderBadge
                                  : l10n.coaPostingBadge,
                              color: account.isHeader
                                  ? scheme.tertiary
                                  : scheme.onSurfaceVariant,
                            ),
                            if (account.hasTransactions)
                              _AccountBadge(
                                label: l10n.coaHasTransactionsBadge,
                                color: scheme.primary,
                              ),
                            if (!account.isActive)
                              _AccountBadge(
                                label: l10n.coaInactiveBadge,
                                color: scheme.error,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Balance (direct for posting, rollup for header)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AccountL10nHelper.formatBalance(node.rollupBalance),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: account.isHeader
                              ? FontWeight.w700
                              : FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(width: 8),

                  // Quick actions
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (account.isHeader && onAddSubAccount != null)
                        IconButton(
                          key: ValueKey('coa_add_sub_${account.code}'),
                          tooltip: l10n.coaAddSubAccount,
                          icon: Icon(
                            Icons.add_circle_outline_rounded,
                            size: 20,
                            color: scheme.primary,
                          ),
                          onPressed: onAddSubAccount,
                        ),
                      IconButton(
                        key: ValueKey('coa_edit_${account.code}'),
                        tooltip: l10n.coaEditAccount,
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 19,
                          color: scheme.onSurfaceVariant,
                        ),
                        onPressed: onEdit,
                      ),
                      PopupMenuButton<String>(
                        key: ValueKey('coa_more_${account.code}'),
                        icon: Icon(
                          Icons.more_vert_rounded,
                          size: 19,
                          color: scheme.onSurfaceVariant,
                        ),
                        onSelected: (value) {
                          switch (value) {
                            case 'move':
                              onMove?.call();
                            case 'toggle_active':
                              onToggleActive();
                            case 'delete':
                              onDelete();
                          }
                        },
                        itemBuilder: (ctx) => [
                          if (!account.isRoot && onMove != null)
                            PopupMenuItem(
                              value: 'move',
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.drive_file_move_outlined,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(l10n.coaMoveAccount),
                                ],
                              ),
                            ),
                          PopupMenuItem(
                            value: 'toggle_active',
                            child: Row(
                              children: [
                                Icon(
                                  account.isActive
                                      ? Icons.pause_circle_outline_rounded
                                      : Icons.play_circle_outline_rounded,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  account.isActive
                                      ? l10n.coaDeactivateAccount
                                      : l10n.coaActivateAccount,
                                ),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: scheme.error,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l10n.coaDeleteAccount,
                                  style: TextStyle(color: scheme.error),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _AccountBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(BkRadius.sm),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
