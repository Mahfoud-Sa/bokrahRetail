import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/document_designer_labels.dart';
import 'package:flutter/material.dart';

class WorkstationPrinterPanel extends StatefulWidget {
  final DocumentType documentType;
  final List<DocumentTemplate> templatesForType;
  final List<PrinterConfiguration> printerConfigs;
  final List<String> availableOsPrinters;
  final String boundTemplateId;
  final PrinterConfiguration activePrinterConfig;
  final ValueChanged<PrinterConfiguration>? onDraftPrinterChanged;
  final Future<bool> Function(PrinterConfiguration config) onSavePrinterConfig;
  final Future<bool> Function(String templateId, String printerConfigId)
  onSaveBinding;

  const WorkstationPrinterPanel({
    super.key,
    required this.documentType,
    required this.templatesForType,
    required this.printerConfigs,
    required this.availableOsPrinters,
    required this.boundTemplateId,
    required this.activePrinterConfig,
    this.onDraftPrinterChanged,
    required this.onSavePrinterConfig,
    required this.onSaveBinding,
  });

  @override
  State<WorkstationPrinterPanel> createState() =>
      _WorkstationPrinterPanelState();
}

class _WorkstationPrinterPanelState extends State<WorkstationPrinterPanel> {
  late String _selectedTemplateId;
  late String _selectedPrinterConfigId;
  late PrinterConfiguration _draftPrinter;

  final TextEditingController _marginTopCtrl = TextEditingController();
  final TextEditingController _marginBottomCtrl = TextEditingController();
  final TextEditingController _marginLeftCtrl = TextEditingController();
  final TextEditingController _marginRightCtrl = TextEditingController();
  final TextEditingController _customWidthCtrl = TextEditingController();
  final TextEditingController _customHeightCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _syncFromWidget();
  }

  @override
  void didUpdateWidget(covariant WorkstationPrinterPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.documentType != widget.documentType ||
        oldWidget.boundTemplateId != widget.boundTemplateId ||
        oldWidget.activePrinterConfig != widget.activePrinterConfig) {
      _syncFromWidget();
    }
  }

  @override
  void dispose() {
    _marginTopCtrl.dispose();
    _marginBottomCtrl.dispose();
    _marginLeftCtrl.dispose();
    _marginRightCtrl.dispose();
    _customWidthCtrl.dispose();
    _customHeightCtrl.dispose();
    super.dispose();
  }

  void _syncFromWidget() {
    _selectedTemplateId = widget.boundTemplateId;
    _selectedPrinterConfigId = widget.activePrinterConfig.id;
    _draftPrinter = widget.activePrinterConfig;
    _syncNumericControllers(_draftPrinter);
  }

  void _syncNumericControllers(PrinterConfiguration config) {
    _marginTopCtrl.text = _formatMm(config.margins.topMm);
    _marginBottomCtrl.text = _formatMm(config.margins.bottomMm);
    _marginLeftCtrl.text = _formatMm(config.margins.leftMm);
    _marginRightCtrl.text = _formatMm(config.margins.rightMm);
    _customWidthCtrl.text = _formatMm(config.paperWidthMm);
    _customHeightCtrl.text = _formatMm(config.paperHeightMm);
  }

  String _formatMm(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  void _updateDraftPrinter(
    PrinterConfiguration next, {
    bool syncControllers = false,
  }) {
    setState(() {
      _draftPrinter = next;
      if (syncControllers) {
        _syncNumericControllers(next);
      }
    });
    widget.onDraftPrinterChanged?.call(next);
  }

  void _onMarginChanged({
    String? top,
    String? bottom,
    String? left,
    String? right,
  }) {
    double parse(String? raw, double fallback) {
      final parsed = double.tryParse(raw?.trim() ?? '');
      if (parsed == null || parsed.isNaN || parsed.isInfinite) return fallback;
      return parsed.clamp(0.0, 50.0);
    }

    final margins = _draftPrinter.margins;
    final nextMargins = margins.copyWith(
      topMm: top != null ? parse(top, margins.topMm) : null,
      bottomMm: bottom != null ? parse(bottom, margins.bottomMm) : null,
      leftMm: left != null ? parse(left, margins.leftMm) : null,
      rightMm: right != null ? parse(right, margins.rightMm) : null,
    );
    _updateDraftPrinter(_draftPrinter.copyWith(margins: nextMargins));
  }

  void _onCustomDimensionsChanged({String? width, String? height}) {
    double parse(String? raw, double fallback, double min, double max) {
      final parsed = double.tryParse(raw?.trim() ?? '');
      if (parsed == null || parsed.isNaN || parsed.isInfinite) return fallback;
      return parsed.clamp(min, max);
    }

    _updateDraftPrinter(
      _draftPrinter.copyWith(
        paperWidthMm: width != null
            ? parse(width, _draftPrinter.paperWidthMm, 40.0, 420.0)
            : null,
        paperHeightMm: height != null
            ? parse(height, _draftPrinter.paperHeightMm, 60.0, 600.0)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final validTemplateId =
        widget.templatesForType.any((t) => t.id == _selectedTemplateId)
        ? _selectedTemplateId
        : (widget.templatesForType.isNotEmpty
              ? widget.templatesForType.first.id
              : '');

    final validPrinterConfigId =
        widget.printerConfigs.any((c) => c.id == _selectedPrinterConfigId)
        ? _selectedPrinterConfigId
        : widget.printerConfigs.first.id;

    final osPrinterOptions = <String?>[
      null,
      ...widget.availableOsPrinters,
      if (_draftPrinter.selectedPrinterName != null &&
          !widget.availableOsPrinters.contains(
            _draftPrinter.selectedPrinterName,
          ))
        _draftPrinter.selectedPrinterName,
    ];

    final templateIdsKey = widget.templatesForType.map((t) => t.id).join(',');

    return ListView(
      padding: const EdgeInsetsDirectional.all(BkSpace.lg),
      children: [
        _FluentPrinterSectionCard(
          tokens: tokens,
          title: l10n.docDesignerWorkstationBinding,
          subtitle: l10n.docDesignerWorkstationBindingDesc,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (validTemplateId.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  key: ValueKey(
                    'ws_tpl_${widget.documentType.key}_${validTemplateId}_$templateIdsKey',
                  ),
                  initialValue: validTemplateId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.docDesignerTemplate,
                    isDense: true,
                  ),
                  items: widget.templatesForType
                      .map(
                        (t) => DropdownMenuItem(
                          value: t.id,
                          child: Text(t.name, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedTemplateId = val);
                    }
                  },
                ),
                const SizedBox(height: BkSpace.md),
              ],
              DropdownButtonFormField<String>(
                key: ValueKey(
                  'ws_profile_${widget.documentType.key}_$validPrinterConfigId',
                ),
                initialValue: validPrinterConfigId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.docDesignerPrinterProfile,
                  isDense: true,
                ),
                items: widget.printerConfigs
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.id,
                        child: Text(p.name, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (val) {
                  if (val == null) return;
                  final found = widget.printerConfigs.firstWhere(
                    (c) => c.id == val,
                    orElse: () => widget.activePrinterConfig,
                  );
                  _selectedPrinterConfigId = val;
                  _updateDraftPrinter(found, syncControllers: true);
                },
              ),
              const SizedBox(height: BkSpace.md),
              DropdownButtonFormField<String?>(
                key: ValueKey(
                  'ws_os_printer_${_draftPrinter.id}_${_draftPrinter.selectedPrinterName}',
                ),
                initialValue: _draftPrinter.selectedPrinterName,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.docDesignerSystemPrinter,
                  isDense: true,
                ),
                items: osPrinterOptions
                    .map(
                      (name) => DropdownMenuItem<String?>(
                        value: name,
                        child: Text(
                          name ?? l10n.docDesignerSystemDefaultPrinter,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (val) {
                  _updateDraftPrinter(
                    val == null
                        ? _draftPrinter.copyWith(clearSelectedPrinter: true)
                        : _draftPrinter.copyWith(selectedPrinterName: val),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: BkSpace.md),
        _FluentPrinterSectionCard(
          tokens: tokens,
          title: l10n.docDesignerPaperSize,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<DocumentPaperSize>(
                key: ValueKey(
                  'ws_paper_${_draftPrinter.id}_${_draftPrinter.paperSize.key}',
                ),
                initialValue: _draftPrinter.paperSize,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.docDesignerPaperSize,
                  isDense: true,
                ),
                items: DocumentPaperSize.values
                    .map(
                      (size) => DropdownMenuItem(
                        value: size,
                        child: Text(
                          DocumentDesignerLabels.paperSizeLabel(
                            size,
                            isArabic: isArabic,
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (val) {
                  if (val == null) return;
                  _updateDraftPrinter(
                    _draftPrinter.copyWith(
                      paperSize: val,
                      paperWidthMm: val.defaultWidthMm,
                      paperHeightMm: val.defaultHeightMm,
                      margins: val.isThermal
                          ? const DocumentPageMargins.thermal()
                          : const DocumentPageMargins(),
                    ),
                    syncControllers: true,
                  );
                },
              ),
              if (_draftPrinter.paperSize == DocumentPaperSize.custom) ...[
                const SizedBox(height: BkSpace.md),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('printer_custom_width_mm'),
                        controller: _customWidthCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.docDesignerPaperWidthMm,
                          isDense: true,
                        ),
                        onChanged: (val) =>
                            _onCustomDimensionsChanged(width: val),
                      ),
                    ),
                    const SizedBox(width: BkSpace.sm),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('printer_custom_height_mm'),
                        controller: _customHeightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.docDesignerPaperHeightMm,
                          isDense: true,
                        ),
                        onChanged: (val) =>
                            _onCustomDimensionsChanged(height: val),
                      ),
                    ),
                  ],
                ),
              ],
              if (!_draftPrinter.paperSize.isThermal) ...[
                const SizedBox(height: BkSpace.md),
                Text(
                  l10n.docDesignerOrientation,
                  style: TextStyle(
                    fontSize: BkFontSize.caption,
                    fontWeight: FontWeight.w600,
                    color: tokens['muted']!,
                  ),
                ),
                const SizedBox(height: BkSpace.xs),
                SegmentedButton<DocumentPageOrientation>(
                  segments: [
                    ButtonSegment(
                      value: DocumentPageOrientation.portrait,
                      label: Text(l10n.docDesignerPortrait),
                    ),
                    ButtonSegment(
                      value: DocumentPageOrientation.landscape,
                      label: Text(l10n.docDesignerLandscape),
                    ),
                  ],
                  selected: {_draftPrinter.orientation},
                  onSelectionChanged: (set) {
                    _updateDraftPrinter(
                      _draftPrinter.copyWith(orientation: set.first),
                    );
                  },
                ),
              ],
              const SizedBox(height: BkSpace.md),
              Text(
                l10n.docDesignerMargins,
                style: TextStyle(
                  fontSize: BkFontSize.caption,
                  fontWeight: FontWeight.w600,
                  color: tokens['muted']!,
                ),
              ),
              const SizedBox(height: BkSpace.xs),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('printer_margin_top'),
                      controller: _marginTopCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.docDesignerMarginTop,
                        isDense: true,
                      ),
                      onChanged: (val) => _onMarginChanged(top: val),
                    ),
                  ),
                  const SizedBox(width: BkSpace.xs),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('printer_margin_bottom'),
                      controller: _marginBottomCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.docDesignerMarginBottom,
                        isDense: true,
                      ),
                      onChanged: (val) => _onMarginChanged(bottom: val),
                    ),
                  ),
                  const SizedBox(width: BkSpace.xs),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('printer_margin_left'),
                      controller: _marginLeftCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.docDesignerMarginLeft,
                        isDense: true,
                      ),
                      onChanged: (val) => _onMarginChanged(left: val),
                    ),
                  ),
                  const SizedBox(width: BkSpace.xs),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('printer_margin_right'),
                      controller: _marginRightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.docDesignerMarginRight,
                        isDense: true,
                      ),
                      onChanged: (val) => _onMarginChanged(right: val),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BkSpace.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${l10n.docDesignerCopies}: ${_draftPrinter.copies}',
                      style: TextStyle(
                        fontSize: BkFontSize.small,
                        fontWeight: FontWeight.w600,
                        color: tokens['text']!,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: _draftPrinter.copies > 1
                        ? () => _updateDraftPrinter(
                            _draftPrinter.copyWith(
                              copies: _draftPrinter.copies - 1,
                            ),
                          )
                        : null,
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: _draftPrinter.copies < 20
                        ? () => _updateDraftPrinter(
                            _draftPrinter.copyWith(
                              copies: _draftPrinter.copies + 1,
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: BkSpace.md),
        BkButton(
          label: l10n.docDesignerSaveWorkstation,
          icon: Icons.save_outlined,
          onPressed: () async {
            final savedPrinter = await widget.onSavePrinterConfig(
              _draftPrinter,
            );
            var savedBinding = true;
            if (savedPrinter && validTemplateId.isNotEmpty) {
              savedBinding = await widget.onSaveBinding(
                validTemplateId,
                _draftPrinter.id,
              );
            }
            if (savedPrinter && savedBinding && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.docDesignerWorkstationSaved)),
              );
            }
          },
        ),
      ],
    );
  }
}

class _FluentPrinterSectionCard extends StatelessWidget {
  final Map<String, Color> tokens;
  final String title;
  final String? subtitle;
  final Widget child;

  const _FluentPrinterSectionCard({
    required this.tokens,
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tokens['surface']!,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.md),
        side: BorderSide(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(BkSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: BkFontSize.small,
                fontWeight: FontWeight.w600,
                color: tokens['text']!,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: BkSpace.xs),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: BkFontSize.caption,
                  color: tokens['muted']!,
                ),
              ),
            ],
            const SizedBox(height: BkSpace.md),
            child,
          ],
        ),
      ),
    );
  }
}
