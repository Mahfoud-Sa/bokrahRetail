import 'package:bokrah_retailer/app/features/document_designer/data/datasources/workstation_printer_local_datasource.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/printer_configuration.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/repositories/workstation_printer_repository.dart';

class WorkstationPrinterRepositoryImpl implements WorkstationPrinterRepository {
  final WorkstationPrinterLocalDataSource _localDataSource;

  const WorkstationPrinterRepositoryImpl(this._localDataSource);

  @override
  Future<List<PrinterConfiguration>> getPrinterConfigurations() {
    return _localDataSource.loadPrinterConfigs();
  }

  @override
  Future<PrinterConfiguration> savePrinterConfiguration(
    PrinterConfiguration config,
  ) async {
    final list = List<PrinterConfiguration>.from(
      await _localDataSource.loadPrinterConfigs(),
    );
    final normalized = config.copyWith(
      id: config.id.trim().isEmpty
          ? 'ws_printer_${DateTime.now().microsecondsSinceEpoch}'
          : config.id.trim(),
      copies: config.copies.clamp(1, 20),
    );
    final idx = list.indexWhere((c) => c.id == normalized.id);
    if (idx >= 0) {
      list[idx] = normalized;
    } else {
      list.add(normalized);
    }
    await _localDataSource.savePrinterConfigs(list);
    return normalized;
  }

  @override
  Future<void> deletePrinterConfiguration(String configId) async {
    final list = List<PrinterConfiguration>.from(
      await _localDataSource.loadPrinterConfigs(),
    );
    if (list.length <= 1) return;
    list.removeWhere((c) => c.id == configId);
    await _localDataSource.savePrinterConfigs(list);
  }

  @override
  Future<List<WorkstationDocumentBinding>> getDocumentBindings() {
    return _localDataSource.loadDocumentBindings();
  }

  @override
  Future<WorkstationDocumentBinding?> getBindingForType(
    DocumentType documentType,
  ) async {
    final bindings = await _localDataSource.loadDocumentBindings();
    for (final binding in bindings) {
      if (binding.documentType == documentType) return binding;
    }
    return null;
  }

  @override
  Future<void> saveDocumentBinding(WorkstationDocumentBinding binding) async {
    final bindings = List<WorkstationDocumentBinding>.from(
      await _localDataSource.loadDocumentBindings(),
    );
    final idx = bindings.indexWhere(
      (b) => b.documentType == binding.documentType,
    );
    if (idx >= 0) {
      bindings[idx] = binding;
    } else {
      bindings.add(binding);
    }
    await _localDataSource.saveDocumentBindings(bindings);
  }
}
