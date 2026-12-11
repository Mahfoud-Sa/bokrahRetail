import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:equatable/equatable.dart';

/// Standard paper formats supported by the Windows print/PDF renderer.
enum DocumentPaperSize {
  a4('a4', 210.0, 297.0),
  a5('a5', 148.0, 210.0),
  thermal80mm('thermal_80mm', 80.0, 297.0),
  thermal58mm('thermal_58mm', 58.0, 297.0),
  custom('custom', 210.0, 297.0);

  final String key;
  final double defaultWidthMm;
  final double defaultHeightMm;

  const DocumentPaperSize(
    this.key,
    this.defaultWidthMm,
    this.defaultHeightMm,
  );

  bool get isThermal =>
      this == DocumentPaperSize.thermal80mm ||
      this == DocumentPaperSize.thermal58mm;

  static DocumentPaperSize fromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final value in DocumentPaperSize.values) {
      if (value.key == normalized || value.name.toLowerCase() == normalized) {
        return value;
      }
    }
    return DocumentPaperSize.a4;
  }
}

enum DocumentPageOrientation {
  portrait('portrait'),
  landscape('landscape');

  final String key;
  const DocumentPageOrientation(this.key);

  static DocumentPageOrientation fromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final value in DocumentPageOrientation.values) {
      if (value.key == normalized || value.name.toLowerCase() == normalized) {
        return value;
      }
    }
    return DocumentPageOrientation.portrait;
  }
}

/// Physical page margins in millimeters.
class DocumentPageMargins extends Equatable {
  final double topMm;
  final double bottomMm;
  final double leftMm;
  final double rightMm;

  const DocumentPageMargins({
    this.topMm = 10.0,
    this.bottomMm = 10.0,
    this.leftMm = 10.0,
    this.rightMm = 10.0,
  });

  const DocumentPageMargins.thermal()
    : topMm = 4.0,
      bottomMm = 6.0,
      leftMm = 3.0,
      rightMm = 3.0;

  factory DocumentPageMargins.fromMap(Map<String, dynamic> map) {
    return DocumentPageMargins(
      topMm: (map['topMm'] as num?)?.toDouble() ?? 10.0,
      bottomMm: (map['bottomMm'] as num?)?.toDouble() ?? 10.0,
      leftMm: (map['leftMm'] as num?)?.toDouble() ?? 10.0,
      rightMm: (map['rightMm'] as num?)?.toDouble() ?? 10.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'topMm': topMm,
      'bottomMm': bottomMm,
      'leftMm': leftMm,
      'rightMm': rightMm,
    };
  }

  DocumentPageMargins copyWith({
    double? topMm,
    double? bottomMm,
    double? leftMm,
    double? rightMm,
  }) {
    return DocumentPageMargins(
      topMm: topMm ?? this.topMm,
      bottomMm: bottomMm ?? this.bottomMm,
      leftMm: leftMm ?? this.leftMm,
      rightMm: rightMm ?? this.rightMm,
    );
  }

  @override
  List<Object?> get props => [topMm, bottomMm, leftMm, rightMm];
}

/// Workstation-local printing configuration — strictly decoupled from
/// [DocumentTemplate] content.
class PrinterConfiguration extends Equatable {
  final String id;
  final String name;
  final String? selectedPrinterName;
  final DocumentPaperSize paperSize;
  final double paperWidthMm;
  final double paperHeightMm;
  final DocumentPageOrientation orientation;
  final DocumentPageMargins margins;
  final int copies;

  const PrinterConfiguration({
    required this.id,
    required this.name,
    this.selectedPrinterName,
    this.paperSize = DocumentPaperSize.a4,
    this.paperWidthMm = 210.0,
    this.paperHeightMm = 297.0,
    this.orientation = DocumentPageOrientation.portrait,
    this.margins = const DocumentPageMargins(),
    this.copies = 1,
  });

  PrinterConfiguration copyWith({
    String? id,
    String? name,
    String? selectedPrinterName,
    bool clearSelectedPrinter = false,
    DocumentPaperSize? paperSize,
    double? paperWidthMm,
    double? paperHeightMm,
    DocumentPageOrientation? orientation,
    DocumentPageMargins? margins,
    int? copies,
  }) {
    return PrinterConfiguration(
      id: id ?? this.id,
      name: name ?? this.name,
      selectedPrinterName: clearSelectedPrinter
          ? null
          : (selectedPrinterName ?? this.selectedPrinterName),
      paperSize: paperSize ?? this.paperSize,
      paperWidthMm: paperWidthMm ?? this.paperWidthMm,
      paperHeightMm: paperHeightMm ?? this.paperHeightMm,
      orientation: orientation ?? this.orientation,
      margins: margins ?? this.margins,
      copies: copies ?? this.copies,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    selectedPrinterName,
    paperSize,
    paperWidthMm,
    paperHeightMm,
    orientation,
    margins,
    copies,
  ];
}

/// Workstation-local binding mapping a [DocumentType] on this computer to a
/// specific [DocumentTemplate] and [PrinterConfiguration].
class WorkstationDocumentBinding extends Equatable {
  final DocumentType documentType;
  final String templateId;
  final String printerConfigId;

  const WorkstationDocumentBinding({
    required this.documentType,
    required this.templateId,
    required this.printerConfigId,
  });

  WorkstationDocumentBinding copyWith({
    String? templateId,
    String? printerConfigId,
  }) {
    return WorkstationDocumentBinding(
      documentType: documentType,
      templateId: templateId ?? this.templateId,
      printerConfigId: printerConfigId ?? this.printerConfigId,
    );
  }

  @override
  List<Object?> get props => [documentType, templateId, printerConfigId];
}
