import 'package:flutter/material.dart';
import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_validation_exception.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/widgets/account_l10n_helper.dart';

/// Dialog allowing an operator to safely move/re-parent an account to another
/// active Header account (excluding itself and its descendants).
class AccountReparentDialog extends StatefulWidget {
  final AccountEntity account;
  final List<AccountEntity> validTargets;
  final Future<AccountValidationError?> Function(String newParentId) onConfirm;

  const AccountReparentDialog({
    super.key,
    required this.account,
    required this.validTargets,
    required this.onConfirm,
  });

  @override
  State<AccountReparentDialog> createState() => _AccountReparentDialogState();
}

class _AccountReparentDialogState extends State<AccountReparentDialog> {
  String? _selectedParentId;
  bool _submitting = false;
  AccountValidationError? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.validTargets.cast<AccountEntity?>().firstWhere(
      (a) => a?.id != widget.account.parentId,
      orElse: () =>
          widget.validTargets.isNotEmpty ? widget.validTargets.first : null,
    );
    _selectedParentId = initial?.id;
  }

  Future<void> _submit() async {
    if (_selectedParentId == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    final err = await widget.onConfirm(_selectedParentId!);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _submitting = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      title: Row(
        children: [
          Icon(Icons.drive_file_move_outlined, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(l10n.coaMoveAccount)),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.account.code} — ${widget.account.localizedName(isArabic)}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.coaMoveWarning,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(BkRadius.md),
                ),
                child: Text(
                  AccountL10nHelper.validationErrorMessage(l10n, _error!),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<String>(
              initialValue: _selectedParentId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.coaNewParentLabel,
                border: const OutlineInputBorder(),
              ),
              items: widget.validTargets
                  .map(
                    (target) => DropdownMenuItem<String>(
                      value: target.id,
                      child: Text(
                        '${'  ' * (target.level - 1)}${target.code} — ${target.localizedName(isArabic)} (${AccountL10nHelper.accountTypeLabel(l10n, target.accountType)})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _selectedParentId = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: (_submitting || _selectedParentId == null)
              ? null
              : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.save),
        ),
      ],
    );
  }
}
