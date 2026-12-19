import 'dart:convert';
import 'dart:typed_data';

import 'package:bokrah_retailer/app/features/categories/domain/entities/category_entity.dart';
import 'package:bokrah_retailer/app/features/companies/domain/entities/company_entity.dart';
import 'package:bokrah_retailer/app/features/departments/domain/entities/department_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/usecases/item_catalog_importer.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const importer = ItemCatalogImporter();

  final departments = [
    DepartmentEntity(id: 1, name: 'الكهرباء والأسلاك'),
    DepartmentEntity(id: 2, name: 'المشروبات'),
  ];
  final categories = [
    CategoryEntity(id: 10, name: 'كابلات الشبكة'),
    CategoryEntity(id: 20, name: 'مياه معدنية'),
  ];
  final companies = [
    CompanyEntity(id: 100, arabicName: 'شركة الفنار', englishName: 'Alfanar'),
  ];

  group('ItemCatalogImporter', () {
    test(
      'parses Excel .xlsx rows with Arabic headers and resolves relations',
      () {
        final excel = Excel.createExcel();
        final sheet = excel[excel.getDefaultSheet() ?? 'Sheet1'];
        sheet.appendRow([
          TextCellValue('اسم الصنف'),
          TextCellValue('الاسم الفرعي'),
          TextCellValue('القسم'),
          TextCellValue('الفئة'),
          TextCellValue('الشركة المصنعة'),
          TextCellValue('الوحدة الأساسية'),
          TextCellValue('الوحدات الإضافية'),
          TextCellValue('الباركود'),
          TextCellValue('سعر البيع'),
          TextCellValue('سعر الشراء'),
          TextCellValue('الكمية'),
        ]);
        sheet.appendRow([
          TextCellValue('سلك شبكة CAT6'),
          TextCellValue('نحاس صافي 305م'),
          TextCellValue('الكهرباء والأسلاك'),
          TextCellValue('كابلات الشبكة'),
          TextCellValue('شركة الفنار'),
          TextCellValue('متر'),
          TextCellValue('لفة=305; كرتون=12@لفة'),
          TextCellValue('628100000101, 628100000102'),
          DoubleCellValue(4.5),
          DoubleCellValue(2.5),
          IntCellValue(305),
        ]);
        final bytes = Uint8List.fromList(excel.encode()!);

        final result = importer.parseBytesByExtension(
          fileName: 'items.xlsx',
          bytes: bytes,
          departments: departments,
          categories: categories,
          companies: companies,
        );

        expect(result.hasError, isFalse);
        expect(result.format, ItemImportFormat.excel);
        expect(result.readyRows, hasLength(1));

        final row = result.readyRows.single;
        expect(row.item!.name, 'سلك شبكة CAT6');
        expect(row.item!.subname, 'نحاس صافي 305م');
        expect(row.item!.departmentId, 1);
        expect(row.item!.categoryId, 10);
        expect(row.companyId, 100);
        expect(row.item!.baseUnitName, 'متر');
        expect(row.extraUnits, hasLength(2));
        expect(row.extraUnits[0].name, 'لفة');
        expect(row.extraUnits[0].quantityInParent, 305.0);
        expect(row.extraUnits[1].name, 'كرتون');
        expect(row.extraUnits[1].quantityInParent, 12.0);
        expect(row.extraUnits[1].parentUnitName, 'لفة');
        expect(row.barcodes, ['628100000101', '628100000102']);
        expect(row.item!.sellPrice, 4.5);
        expect(row.item!.purchasePrice, 2.5);
        expect(row.item!.quantity, 305);
      },
    );

    test('parses UTF-8 BOM CSV with quoted commas and validates bad rows', () {
      const csv =
          '\uFEFF'
          'Item Name,Subname,Usage Status,Manufacture Year,Sell Price,Colors\n'
          '"Mineral Water, 500ml",Pack,new,2025,1.5,"Clear, Blue"\n'
          ',MissingName,new,2025,2.0,Red\n'
          'Bad Year Item,Test,used,1800,10,Black\n'
          'Bad Price Item,Test,renew,2024,-5,White\n';

      final result = importer.parseBytesByExtension(
        fileName: 'catalog.csv',
        bytes: Uint8List.fromList(utf8.encode(csv)),
      );

      expect(result.hasError, isFalse);
      expect(result.format, ItemImportFormat.csv);
      expect(result.readyRows, hasLength(1));
      expect(result.invalidRows, hasLength(3));

      expect(result.readyRows.single.item!.name, 'Mineral Water, 500ml');
      expect(result.readyRows.single.item!.colors, ['Clear', 'Blue']);
      expect(result.invalidRows[0].issue, ItemImportRowIssue.missingName);
      expect(result.invalidRows[1].issue, ItemImportRowIssue.invalidYear);
      expect(result.invalidRows[2].issue, ItemImportRowIssue.invalidPrice);
    });

    test('parses JSON array and pasted tab-separated spreadsheet rows', () {
      final jsonText = jsonEncode([
        {
          'name': 'iPhone 15 Pro',
          'usageStatus': 'used',
          'brand': 'Apple',
          'manufactureYear': 2024,
          'baseUnitName': 'Piece',
          'colors': ['Black', 'Titanium'],
          'advantages': ['256GB', 'Clean condition'],
          'sellPrice': 3200,
        },
      ]);

      final jsonRes = importer.parsePastedText(text: jsonText);
      expect(jsonRes.hasError, isFalse);
      expect(jsonRes.format, ItemImportFormat.json);
      expect(jsonRes.readyRows.single.item!.usageStatus, ItemUsageStatus.used);
      expect(jsonRes.readyRows.single.item!.brand, 'Apple');
      expect(jsonRes.readyRows.single.item!.sellPrice, 3200.0);

      const tsvText =
          'Item Name\tBase Unit\tSell Price\tBarcode\n'
          'Coffee Beans 1kg\tBag\t45\t628111222333\n';
      final tsvRes = importer.parsePastedText(text: tsvText);
      expect(tsvRes.hasError, isFalse);
      expect(tsvRes.format, ItemImportFormat.pastedTable);
      expect(tsvRes.readyRows.single.item!.name, 'Coffee Beans 1kg');
      expect(tsvRes.readyRows.single.item!.baseUnitName, 'Bag');
      expect(tsvRes.readyRows.single.barcodes, ['628111222333']);
    });

    test('generates valid Excel, CSV, and JSON templates that round-trip', () {
      final xlsxBytes = importer.generateExcelTemplateBytes(isArabic: true);
      final xlsxParsed = importer.parseExcelBytes(bytes: xlsxBytes);
      expect(xlsxParsed.hasError, isFalse);
      expect(xlsxParsed.readyRows, isNotEmpty);

      final csvBytes = importer.generateCsvTemplateBytes(isArabic: false);
      final csvParsed = importer.parseCsvBytes(bytes: csvBytes);
      expect(csvParsed.hasError, isFalse);
      expect(csvParsed.readyRows, isNotEmpty);

      final jsonStr = importer.generateJsonTemplateString(isArabic: true);
      final jsonParsed = importer.parseJsonString(content: jsonStr);
      expect(jsonParsed.hasError, isFalse);
      expect(jsonParsed.readyRows, isNotEmpty);
    });

    test('returns missingColumns error when Item Name header is absent', () {
      const badCsv = 'Price,Color\n10,Red\n';
      final res = importer.parseCsvString(content: badCsv);
      expect(res.error, ItemImportError.missingColumns);
    });
  });
}
