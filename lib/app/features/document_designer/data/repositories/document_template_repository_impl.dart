import 'package:bokrah_retailer/app/features/document_designer/data/datasources/document_template_local_datasource.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/models/document_template_model.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/repositories/document_template_repository.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_type_registry.dart';

class DocumentTemplateRepositoryImpl implements DocumentTemplateRepository {
  final DocumentTemplateLocalDataSource _localDataSource;

  const DocumentTemplateRepositoryImpl(this._localDataSource);

  @override
  Future<List<DocumentTemplate>> getTemplates({
    required int storeId,
    DocumentType? documentType,
  }) async {
    final all = await _localDataSource.loadTemplates(storeId: storeId);
    if (documentType == null) {
      return all
          .where((t) => DocumentTypeRegistry.isEnabled(t.documentType))
          .toList(growable: false);
    }
    return all
        .where((t) => t.documentType == documentType)
        .toList(growable: false);
  }

  @override
  Future<DocumentTemplate?> getTemplateById({
    required int storeId,
    required String templateId,
  }) async {
    final all = await _localDataSource.loadTemplates(storeId: storeId);
    for (final template in all) {
      if (template.id == templateId) return template;
    }
    return null;
  }

  @override
  Future<DocumentTemplate> saveTemplate({
    required int storeId,
    required DocumentTemplate template,
  }) async {
    final all = List<DocumentTemplate>.from(
      await _localDataSource.loadTemplates(storeId: storeId),
    );
    final sanitized = DocumentTypeRegistry.sanitizeTemplate(
      template.copyWith(
        id: template.id.trim().isEmpty
            ? 'tpl_${DateTime.now().microsecondsSinceEpoch}'
            : template.id.trim(),
        updatedAt: DateTime.now(),
      ),
    );

    final existingIndex = all.indexWhere((t) => t.id == sanitized.id);
    if (existingIndex >= 0) {
      all[existingIndex] = sanitized;
    } else {
      all.add(sanitized);
    }

    if (sanitized.isDefault) {
      for (var i = 0; i < all.length; i++) {
        final current = all[i];
        if (current.documentType == sanitized.documentType &&
            current.id != sanitized.id &&
            current.isDefault) {
          all[i] = current.copyWith(isDefault: false);
        }
      }
    }

    await _localDataSource.saveAll(storeId: storeId, templates: all);
    return sanitized;
  }

  @override
  Future<DocumentTemplate> duplicateTemplate({
    required int storeId,
    required String sourceTemplateId,
    required String newName,
  }) async {
    final source = await getTemplateById(
      storeId: storeId,
      templateId: sourceTemplateId,
    );
    if (source == null) {
      throw StateError('Template not found: $sourceTemplateId');
    }

    final copy = source.copyWith(
      id: 'tpl_${DateTime.now().microsecondsSinceEpoch}',
      name: newName.trim().isEmpty ? '${source.name} (Copy)' : newName.trim(),
      isDefault: false,
      isSystemTemplate: false,
      updatedAt: DateTime.now(),
    );

    return saveTemplate(storeId: storeId, template: copy);
  }

  @override
  Future<void> deleteTemplate({
    required int storeId,
    required String templateId,
  }) async {
    final all = List<DocumentTemplate>.from(
      await _localDataSource.loadTemplates(storeId: storeId),
    );
    final targetIndex = all.indexWhere((t) => t.id == templateId);
    if (targetIndex < 0) return;

    final target = all[targetIndex];
    if (target.isSystemTemplate) return;

    final siblings = all
        .where(
          (t) =>
              t.documentType == target.documentType && t.id != target.id,
        )
        .toList();
    if (siblings.isEmpty) return;

    all.removeAt(targetIndex);
    if (target.isDefault) {
      final replacementId = siblings.first.id;
      final idx = all.indexWhere((t) => t.id == replacementId);
      if (idx >= 0) {
        all[idx] = all[idx].copyWith(isDefault: true);
      }
    }

    await _localDataSource.saveAll(storeId: storeId, templates: all);
  }

  @override
  Future<void> setDefaultTemplate({
    required int storeId,
    required DocumentType documentType,
    required String templateId,
  }) async {
    final all = List<DocumentTemplate>.from(
      await _localDataSource.loadTemplates(storeId: storeId),
    );
    var found = false;
    for (var i = 0; i < all.length; i++) {
      final current = all[i];
      if (current.documentType == documentType) {
        final isMatch = current.id == templateId;
        if (isMatch) found = true;
        all[i] = current.copyWith(isDefault: isMatch);
      }
    }
    if (found) {
      await _localDataSource.saveAll(storeId: storeId, templates: all);
    }
  }

  @override
  Future<List<DocumentTemplate>> resetDefaults({
    required int storeId,
    DocumentType? documentType,
  }) async {
    final seeds = DocumentTemplateModel.defaultSeeds(now: DateTime.now());
    if (documentType == null) {
      await _localDataSource.saveAll(storeId: storeId, templates: seeds);
      return seeds;
    }

    final existing = List<DocumentTemplate>.from(
      await _localDataSource.loadTemplates(storeId: storeId),
    )..removeWhere((t) => t.documentType == documentType);
    existing.addAll(seeds.where((s) => s.documentType == documentType));
    await _localDataSource.saveAll(storeId: storeId, templates: existing);
    return existing
        .where((t) => t.documentType == documentType)
        .toList(growable: false);
  }
}
