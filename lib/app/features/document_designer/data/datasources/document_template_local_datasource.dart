import 'dart:convert';

import 'package:bokrah_retailer/app/features/document_designer/data/models/document_template_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_type_registry.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Store-scoped `SharedPreferences` datasource for [DocumentTemplate]s.
///
/// Uses key `doc_templates_store_<storeId>` following the store-namespaced
/// persistence pattern established by `SyncOutboxLocalDataSource`.
class DocumentTemplateLocalDataSource {
  static const String _keyPrefix = 'doc_templates_store_';

  final SharedPreferences _prefs;

  const DocumentTemplateLocalDataSource(this._prefs);

  static String storageKeyForStore(int storeId) => '$_keyPrefix$storeId';

  Future<List<DocumentTemplate>> loadTemplates({required int storeId}) async {
    final key = storageKeyForStore(storeId);
    final rawList = _prefs.getStringList(key);
    if (rawList == null || rawList.isEmpty) {
      final defaults = DocumentTemplateModel.defaultSeeds();
      await _persist(storeId, defaults);
      return defaults;
    }

    final parsed = <DocumentTemplate>[];
    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          parsed.add(
            DocumentTemplateModel.fromMap(Map<String, dynamic>.from(decoded)),
          );
        }
      } catch (_) {
        // Ignore corrupted entries and recover via default seeds below.
      }
    }

    if (parsed.isEmpty) {
      final defaults = DocumentTemplateModel.defaultSeeds();
      await _persist(storeId, defaults);
      return defaults;
    }

    // Ensure every enabled document type has at least one template.
    var mutated = false;
    final seeds = DocumentTemplateModel.defaultSeeds();
    for (final enabledType in DocumentTypeRegistry.enabledTypes) {
      final hasAny = parsed.any((t) => t.documentType == enabledType);
      if (!hasAny) {
        parsed.addAll(seeds.where((s) => s.documentType == enabledType));
        mutated = true;
      }
    }

    if (mutated) {
      await _persist(storeId, parsed);
    }

    return parsed;
  }

  Future<void> saveAll({
    required int storeId,
    required List<DocumentTemplate> templates,
  }) async {
    await _persist(storeId, templates);
  }

  Future<void> _persist(int storeId, List<DocumentTemplate> templates) async {
    final encoded = templates
        .map(
          (template) =>
              jsonEncode(DocumentTemplateModel.fromEntity(template).toMap()),
        )
        .toList(growable: false);
    await _prefs.setStringList(storageKeyForStore(storeId), encoded);
  }
}
