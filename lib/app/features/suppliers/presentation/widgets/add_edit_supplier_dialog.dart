import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:flutter/material.dart';

/// Modal dialog for creating or editing a [SupplierEntity].
///
/// Returns the constructed [SupplierEntity] on save, or `null` if cancelled.
class AddEditSupplierDialog extends StatefulWidget {
  final SupplierEntity? initialSupplier;

  const AddEditSupplierDialog({super.key, this.initialSupplier});

  @override
  State<AddEditSupplierDialog> createState() => _AddEditSupplierDialogState();
}

class _AddEditSupplierDialogState extends State<AddEditSupplierDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _arabicNameController;
  late final TextEditingController _englishNameController;
  late final TextEditingController _codeController;
  late final TextEditingController _contactPersonController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _taxNumberController;
  late final TextEditingController _crNumberController;
  late final TextEditingController _notesController;
  late bool _isActive;

  bool get _isEditing => widget.initialSupplier != null;

  @override
  void initState() {
    super.initState();
    final s = widget.initialSupplier;
    _arabicNameController = TextEditingController(text: s?.arabicName ?? '');
    _englishNameController = TextEditingController(text: s?.englishName ?? '');
    _codeController = TextEditingController(text: s?.code ?? '');
    _contactPersonController = TextEditingController(
      text: s?.contactPerson ?? '',
    );
    _phoneController = TextEditingController(text: s?.phone ?? '');
    _emailController = TextEditingController(text: s?.email ?? '');
    _addressController = TextEditingController(text: s?.address ?? '');
    _taxNumberController = TextEditingController(text: s?.taxNumber ?? '');
    _crNumberController = TextEditingController(
      text: s?.commercialRegistration ?? '',
    );
    _notesController = TextEditingController(text: s?.notes ?? '');
    _isActive = s?.isActive ?? true;
  }

  @override
  void dispose() {
    _arabicNameController.dispose();
    _englishNameController.dispose();
    _codeController.dispose();
    _contactPersonController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _taxNumberController.dispose();
    _crNumberController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _validateNames(AppLocalizations l10n) {
    if (_arabicNameController.text.trim().isEmpty &&
        _englishNameController.text.trim().isEmpty) {
      return l10n.supplierNameRequired;
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final base = widget.initialSupplier;
    final arabic = _arabicNameController.text.trim();
    final english = _englishNameController.text.trim();

    final result = SupplierEntity(
      id: base?.id,
      arabicName: arabic.isNotEmpty ? arabic : english,
      englishName: english.isNotEmpty ? english : arabic,
      code: _codeController.text.trim(),
      contactPerson: _contactPersonController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      address: _addressController.text.trim(),
      taxNumber: _taxNumberController.text.trim(),
      commercialRegistration: _crNumberController.text.trim(),
      notes: _notesController.text.trim(),
      isActive: _isActive,
      createdAt: base?.createdAt,
      updatedAt: _isEditing ? DateTime.now() : null,
    );

    Navigator.of(context).pop(result);
  }

  InputDecoration _fieldDecoration(String label, IconData icon) {
    return InputDecoration(
      isDense: true,
      labelText: label,
      prefixIcon: Icon(icon, size: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(BkRadius.sm),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                BkSpace.lg,
                BkSpace.md,
                BkSpace.md,
                BkSpace.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: BkSpace.sm),
                  Expanded(
                    child: Text(
                      _isEditing
                          ? l10n.supplierEditTitle
                          : l10n.supplierAddTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: l10n.close,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.all(BkSpace.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TwoColRow(
                        first: TextFormField(
                          key: const ValueKey('supplier_arabic_name_field'),
                          controller: _arabicNameController,
                          decoration: _fieldDecoration(
                            l10n.supplierArabicName,
                            Icons.store_outlined,
                          ),
                          validator: (_) => _validateNames(l10n),
                        ),
                        second: TextFormField(
                          key: const ValueKey('supplier_english_name_field'),
                          controller: _englishNameController,
                          decoration: _fieldDecoration(
                            l10n.supplierEnglishName,
                            Icons.translate_outlined,
                          ),
                          validator: (_) => _validateNames(l10n),
                        ),
                      ),
                      const SizedBox(height: BkSpace.md),
                      _TwoColRow(
                        first: TextFormField(
                          key: const ValueKey('supplier_code_field'),
                          controller: _codeController,
                          decoration: _fieldDecoration(
                            l10n.supplierCode,
                            Icons.tag_outlined,
                          ),
                        ),
                        second: TextFormField(
                          key: const ValueKey('supplier_contact_field'),
                          controller: _contactPersonController,
                          decoration: _fieldDecoration(
                            l10n.supplierContactPerson,
                            Icons.person_outline,
                          ),
                        ),
                      ),
                      const SizedBox(height: BkSpace.md),
                      _TwoColRow(
                        first: TextFormField(
                          key: const ValueKey('supplier_phone_field'),
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: _fieldDecoration(
                            l10n.supplierPhone,
                            Icons.phone_outlined,
                          ),
                        ),
                        second: TextFormField(
                          key: const ValueKey('supplier_email_field'),
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: _fieldDecoration(
                            l10n.supplierEmail,
                            Icons.email_outlined,
                          ),
                        ),
                      ),
                      const SizedBox(height: BkSpace.md),
                      _TwoColRow(
                        first: TextFormField(
                          key: const ValueKey('supplier_tax_field'),
                          controller: _taxNumberController,
                          decoration: _fieldDecoration(
                            l10n.supplierTaxNumber,
                            Icons.badge_outlined,
                          ),
                        ),
                        second: TextFormField(
                          key: const ValueKey('supplier_cr_field'),
                          controller: _crNumberController,
                          decoration: _fieldDecoration(
                            l10n.supplierCommercialReg,
                            Icons.assignment_outlined,
                          ),
                        ),
                      ),
                      const SizedBox(height: BkSpace.md),
                      TextFormField(
                        key: const ValueKey('supplier_address_field'),
                        controller: _addressController,
                        decoration: _fieldDecoration(
                          l10n.supplierAddress,
                          Icons.location_on_outlined,
                        ),
                      ),
                      const SizedBox(height: BkSpace.md),
                      TextFormField(
                        key: const ValueKey('supplier_notes_field'),
                        controller: _notesController,
                        maxLines: 2,
                        decoration: _fieldDecoration(
                          l10n.supplierNotes,
                          Icons.notes_outlined,
                        ),
                      ),
                      const SizedBox(height: BkSpace.sm),
                      SwitchListTile(
                        key: const ValueKey('supplier_active_switch'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          _isActive
                              ? l10n.supplierStatusActive
                              : l10n.supplierStatusInactive,
                        ),
                        value: _isActive,
                        onChanged: (value) => setState(() => _isActive = value),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: BkSpace.lg,
                vertical: BkSpace.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                  const SizedBox(width: BkSpace.sm),
                  FilledButton.icon(
                    key: const ValueKey('supplier_save_button'),
                    onPressed: _submit,
                    icon: const Icon(Icons.check, size: 18),
                    label: Text(l10n.save),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TwoColRow extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _TwoColRow({required this.first, required this.second});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              const SizedBox(height: BkSpace.md),
              second,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: BkSpace.md),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}
