import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/document_designer_labels.dart';
import 'package:flutter/material.dart';

class WorkstationPrinterPanel extends StatefulWidget {
  final List<DocumentTemplate> templatesForType;
  final List<PrinterConfiguration> printerConfigs;
  final List<String> availableOsPrinters;
  final String boundTemplateId;
  final PrinterConfiguration activePrinterConfig;
  final Future<void> Function(PrinterConfiguration config) onSavePrinterConfig;
  final Future<void> Function(String templateId, String printerConfigId)
  onSaveBinding;

  const WorkstationPrinterPanel({
    super.key,
    required this.templatesForType,
    required this.printerConfigs,
    required this.availableOsPrinters,
    required this.boundTemplateId,
    required this.activePrinterConfig,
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

  @override
  void initState() {
    super.initState();
    _syncFromWidget();
  }

  @override
  void didUpdateWidget(covariant WorkstationPrinterPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.boundTemplateId != widget.boundTemplateId ||
        oldWidget.activePrinterConfig.id != widget.activePrinterConfig.id) {
      _syncFromWidget();
    }
  }

  void _syncFromWidget() {
    _selectedTemplateId = widget.boundTemplateId;
    _selectedPrinterConfigId = widget.activePrinterConfig.id;
    _draftPrinter = widget.activePrinterConfig;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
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

    return ListView(
      padding: const EdgeInsetsDirectional.all(BkSpace.md),
      children: [
        Text(
          l10n.docDesignerWorkstationBinding,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: BkSpace.xs),
        Text(
          l10n.docDesignerWorkstationBindingDesc,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: BkSpace.md),
        if (validTemplateId.isNotEmpty)
          DropdownButtonFormField<String>(
            initialValue: validTemplateId,
            decoration: InputDecoration(
              labelText: l10n.docDesignerTemplate,
              border: const OutlineInputBorder(),
            ),
            items: widget.templatesForType
                .map(
                  (t) => DropdownMenuItem(value: t.id, child: Text(t.name)),
                )
                .toList(growable: false),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedTemplateId = val);
              }
            },
          ),
        const SizedBox(height: BkSpace.md),
        DropdownButtonFormField<String>(
          initialValue: validPrinterConfigId,
          decoration: InputDecoration(
            labelText: l10n.docDesignerPrinterProfile,
            border: const OutlineInputBorder(),
          ),
          items: widget.printerConfigs
              .map(
                (p) => DropdownMenuItem(value: p.id, child: Text(p.name)),
              )
              .toList(growable: false),
          onChanged: (val) {
            if (val == null) return;
            final found = widget.printerConfigs.firstWhere(
              (c) => c.id == val,
              orElse: () => widget.activePrinterConfig,
            );
            setState(() {
              _selectedPrinterConfigId = val;
              _draftPrinter = found;
            });
          },
        ),
        const SizedBox(height: BkSpace.md),
        DropdownButtonFormField<String?>(
          initialValue: _draftPrinter.selectedPrinterName,
          decoration: InputDecoration(
            labelText: l10n.docDesignerSystemPrinter,
            border: const OutlineInputBorder(),
          ),
          items: osPrinterOptions
              .map(
                (name) => DropdownMenuItem<String?>(
                  value: name,
                  child: Text(name ?? l10n.docDesignerSystemDefaultPrinter),
                ),
              )
              .toList(growable: false),
          onChanged: (val) {
            setState(() {
              _draftPrinter = val == null
                  ? _draftPrinter.copyWith(clearSelectedPrinter: true)
                  : _draftPrinter.copyWith(selectedPrinterName: val);
            });
          },
        ),
        const SizedBox(height: BkSpace.md),
        DropdownButtonFormField<DocumentPaperSize>(
          initialValue: _draftPrinter.paperSize,
          decoration: InputDecoration(
            labelText: l10n.docDesignerPaperSize,
            border: const OutlineInputBorder(),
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
            setState(() {
              _draftPrinter = _draftPrinter.copyWith(
                paperSize: val,
                paperWidthMm: val.defaultWidthMm,
                paperHeightMm: val.defaultHeightMm,
                margins: val.isThermal
                    ? const DocumentPageMargins.thermal()
                    : const DocumentPageMargins(),
              );
            });
          },
        ),
        const SizedBox(height: BkSpace.md),
        if (!_draftPrinter.paperSize.isThermal) ...[
          Text(
            l10n.docDesignerOrientation,
            style: Theme.of(context).textTheme.labelLarge,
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
              setState(() {
                _draftPrinter = _draftPrinter.copyWith(orientation: set.first);
              });
            },
          ),
          const SizedBox(height: BkSpace.md),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                '${l10n.docDesignerCopies}: ${_draftPrinter.copies}',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: _draftPrinter.copies > 1
                  ? () => setState(() {
                      _draftPrinter = _draftPrinter.copyWith(
                        copies: _draftPrinter.copies - 1,
                      );
                    })
                  : null,
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: _draftPrinter.copies < 20
                  ? () => setState(() {
                      _draftPrinter = _draftPrinter.copyWith(
                        copies: _draftPrinter.copies + 1,
                      );
                    })
                  : null,
            ),
          ],
        ),
        const SizedBox(height: BkSpace.lg),
        BkButton(
          label: l10n.docDesignerSaveWorkstation,
          icon: Icons.save_outlined,
          onPressed: () async {
            await widget.onSavePrinterConfig(_draftPrinter);
            if (validTemplateId.isNotEmpty) {
              await widget.onSaveBinding(validTemplateId, _draftPrinter.id);
            }
            if (context.mounted) {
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
