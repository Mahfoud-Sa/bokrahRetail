import 'dart:convert';

import 'package:bokrah_retailer/app/features/document_designer/data/models/printer_configuration_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Workstation-local `SharedPreferences` datasource for printer profiles
/// and document-to-template/printer bindings.
///
/// Intentionally NOT scoped per store or synced across machines because
/// installed OS printers and paper rolls are hardware-specific.
class WorkstationPrinterLocalDataSource {
  static const String printerConfigsKey = 'workstation_printer_configs_v1';
  static const String documentBindingsKey = 'workstation_doc_bindings_v1';

  final SharedPreferences _prefs;

  const WorkstationPrinterLocalDataSource(this._prefs);

  Future<List<PrinterConfiguration>> loadPrinterConfigs() async {
    final rawList = _prefs.getStringList(printerConfigsKey);
    if (rawList == null || rawList.isEmpty) {
      final defaults = PrinterConfigurationModel.defaultSeeds();
      await savePrinterConfigs(defaults);
      return defaults;
    }

    final parsed = <PrinterConfiguration>[];
    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          parsed.add(
            PrinterConfigurationModel.fromMap(
              Map<String, dynamic>.from(decoded),
            ),
          );
        }
      } catch (_) {
        // Skip corrupt entries.
      }
    }

    if (parsed.isEmpty) {
      final defaults = PrinterConfigurationModel.defaultSeeds();
      await savePrinterConfigs(defaults);
      return defaults;
    }

    return parsed;
  }

  Future<void> savePrinterConfigs(List<PrinterConfiguration> configs) async {
    final encoded = configs
        .map(
          (c) => jsonEncode(PrinterConfigurationModel.fromEntity(c).toMap()),
        )
        .toList(growable: false);
    await _prefs.setStringList(printerConfigsKey, encoded);
  }

  Future<List<WorkstationDocumentBinding>> loadDocumentBindings() async {
    final rawList = _prefs.getStringList(documentBindingsKey);
    if (rawList == null || rawList.isEmpty) {
      final defaults = WorkstationDocumentBindingModel.defaultBindings();
      await saveDocumentBindings(defaults);
      return defaults;
    }

    final parsed = <WorkstationDocumentBinding>[];
    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          parsed.add(
            WorkstationDocumentBindingModel.fromMap(
              Map<String, dynamic>.from(decoded),
            ),
          );
        }
      } catch (_) {
        // Skip corrupt entries.
      }
    }

    if (parsed.isEmpty) {
      final defaults = WorkstationDocumentBindingModel.defaultBindings();
      await saveDocumentBindings(defaults);
      return defaults;
    }

    return parsed;
  }

  Future<void> saveDocumentBindings(
    List<WorkstationDocumentBinding> bindings,
  ) async {
    final encoded = bindings
        .map(
          (b) => jsonEncode(
            WorkstationDocumentBindingModel.fromEntity(b).toMap(),
          ),
        )
        .toList(growable: false);
    await _prefs.setStringList(documentBindingsKey, encoded);
  }
}
