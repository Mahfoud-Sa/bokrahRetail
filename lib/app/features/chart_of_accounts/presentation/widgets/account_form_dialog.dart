import 'package:flutter/material.dart';
import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_validation_exception.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/widgets/account_l10n_helper.dart';

/// Result returned when the user submits [AccountFormDialog].
class AccountFormResult {
  final String code;
  final String nameAr;
  final String nameEn;
  final AccountType accountType;
  final bool isPosting;
  final bool isActive;

  const AccountFormResult({
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.accountType,
    required this.isPosting,
    required this.isActive,
  });
}

/// Dialog for creating a root/sub-account or editing an existing account.
class AccountFormDialog extends StatefulWidget {
  final AccountEntity? existingAccount;
  final AccountEntity? parentAccount;
  final String suggestedCode;
  final bool hasChildren;
  final Future<AccountValidationError?> Function(AccountFormResult result)
  onSubmit;

  const AccountFormDialog({
    super.key,
    this.existingAccount,
    this.parentAccount,
    required this.suggestedCode,
    this.hasChildren = false,
    required this.onSubmit,
  });

  bool get isEditing => existingAccount != null;

  @override
  State<AccountFormDialog> createState() => _AccountFormDialogState();
}

class _AccountFormDialogState extends State<AccountFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeController;
  late final TextEditingController _nameArController;
  late final TextEditingController _nameEnController;

  late AccountType _accountType;
  late bool _isPosting;
  late bool _isActive;
  bool _submitting = false;
  AccountValidationError? _serverError;

  bool get _isRootContext => widget.isEditing
      ? widget.existingAccount!.isRoot
      : widget.parentAccount == null;

  bool get _canChangeClassification {
    if (_isRootContext) return false;
    if (!widget.isEditing) return true;
    final acc = widget.existingAccount!;
    if (acc.isPosting && acc.hasTransactions) return false;
    if (acc.isHeader && widget.hasChildren) return false;
    return true;
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAccount;
    _codeController = TextEditingController(
      text: existing?.code ?? widget.suggestedCode,
    );
    _nameArController = TextEditingController(text: existing?.nameAr ?? '');
    _nameEnController = TextEditingController(text: existing?.nameEn ?? '');

    _accountType =
        existing?.accountType ??
        widget.parentAccount?.accountType ??
        AccountType.asset;
    _isPosting = existing?.isPosting ?? (widget.parentAccount != null);
    _isActive = existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameArController.dispose();
    _nameEnController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _serverError = null;
    });

    final result = AccountFormResult(
      code: _codeController.text.trim(),
      nameAr: _nameArController.text.trim(),
      nameEn: _nameEnController.text.trim(),
      accountType: _accountType,
      isPosting: _isRootContext ? false : _isPosting,
      isActive: _isActive,
    );

    final error = await widget.onSubmit(result);
    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _submitting = false;
        _serverError = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final normalBalance = _accountType.defaultNormalBalance;

    final dialogTitle = widget.isEditing
        ? l10n.coaEditAccount
        : (widget.parentAccount == null
              ? l10n.coaAddRootAccount
              : l10n.coaAddSubAccount);

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      title: Row(
        children: [
          Icon(
            widget.isEditing
                ? Icons.edit_outlined
                : Icons.add_circle_outline_rounded,
            color: scheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(dialogTitle)),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_serverError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: scheme.onErrorContainer,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AccountL10nHelper.validationErrorMessage(
                              l10n,
                              _serverError!,
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Parent info & inherited classification summary
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.45,
                    ),
                    borderRadius: BorderRadius.circular(BkRadius.md),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.coaParentLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.parentAccount != null
                            ? '${widget.parentAccount!.code} — ${widget.parentAccount!.localizedName(isArabic)}'
                            : l10n.coaRootLevelLabel,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (widget.parentAccount != null) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _InfoPill(
                              label:
                                  '${l10n.coaAccountTypeLabel}: ${AccountL10nHelper.accountTypeLabel(l10n, _accountType)}',
                              color: AccountL10nHelper.accountTypeColor(
                                scheme,
                                _accountType,
                              ),
                            ),
                            _InfoPill(
                              label:
                                  '${l10n.coaNormalBalanceLabel}: ${AccountL10nHelper.normalBalanceLabel(l10n, normalBalance)}',
                              color: normalBalance == NormalBalance.debit
                                  ? scheme.primary
                                  : scheme.secondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.coaInheritedFromParent,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Root category selector when creating a new root account
                if (!widget.isEditing && widget.parentAccount == null) ...[
                  DropdownButtonFormField<AccountType>(
                    initialValue: _accountType,
                    decoration: InputDecoration(
                      labelText: l10n.coaAccountTypeLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: AccountType.values
                        .map(
                          (type) => DropdownMenuItem(
                            value: type,
                            child: Text(
                              '${AccountL10nHelper.accountTypeLabel(l10n, type)} (${AccountL10nHelper.normalBalanceLabel(l10n, type.defaultNormalBalance)})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _accountType = value);
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                ],

                // Account Code
                TextFormField(
                  controller: _codeController,
                  decoration: InputDecoration(
                    labelText: l10n.coaCodeLabel,
                    helperText: widget.isEditing ? null : l10n.coaCodeHelper,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.tag_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return l10n.coaErrEmptyCode;
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                // Bilingual names
                TextFormField(
                  controller: _nameArController,
                  textDirection: TextDirection.rtl,
                  decoration: InputDecoration(
                    labelText: l10n.coaNameArLabel,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.translate_rounded),
                  ),
                  validator: (value) {
                    final ar = value?.trim() ?? '';
                    final en = _nameEnController.text.trim();
                    if (ar.isEmpty && en.isEmpty) {
                      return l10n.coaErrEmptyName;
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                TextFormField(
                  controller: _nameEnController,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: l10n.coaNameEnLabel,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.language_rounded),
                  ),
                ),

                const SizedBox(height: 16),

                // Classification: Header vs Posting
                Text(
                  l10n.coaClassificationLabel,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment<bool>(
                      value: false,
                      icon: const Icon(Icons.folder_outlined, size: 18),
                      label: Text(l10n.coaHeaderBadge),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      icon: const Icon(Icons.receipt_long_outlined, size: 18),
                      label: Text(l10n.coaPostingBadge),
                    ),
                  ],
                  selected: {_isRootContext ? false : _isPosting},
                  onSelectionChanged: _canChangeClassification
                      ? (selection) {
                          setState(() => _isPosting = selection.first);
                        }
                      : null,
                ),
                const SizedBox(height: 6),
                Text(
                  (_isRootContext || !_isPosting)
                      ? l10n.coaHeaderHint
                      : l10n.coaPostingHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),

                if (widget.isEditing) ...[
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.coaActiveLabel),
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _submitting ? null : _handleSave,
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

class _InfoPill extends StatelessWidget {
  final String label;
  final Color color;

  const _InfoPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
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
