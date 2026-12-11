import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_template.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';

/// Repository contract for store-scoped [DocumentTemplate] persistence.
abstract class DocumentTemplateRepository {
  Future<List<DocumentTemplate>> getTemplates({
    required int storeId,
    DocumentType? documentType,
  });

  Future<DocumentTemplate?> getTemplateById({
    required int storeId,
    required String templateId,
  });

  Future<DocumentTemplate> saveTemplate({
    required int storeId,
    required DocumentTemplate template,
  });

  Future<DocumentTemplate> duplicateTemplate({
    required int storeId,
    required String sourceTemplateId,
    required String newName,
  });

  Future<void> deleteTemplate({
    required int storeId,
    required String templateId,
  });

  Future<void> setDefaultTemplate({
    required int storeId,
    required DocumentType documentType,
    required String templateId,
  });

  Future<List<DocumentTemplate>> resetDefaults({
    required int storeId,
    DocumentType? documentType,
  });
}
