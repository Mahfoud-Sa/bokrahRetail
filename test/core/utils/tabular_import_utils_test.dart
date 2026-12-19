import 'dart:convert';
import 'dart:typed_data';

import 'package:bokrah_retailer/app/core/utils/tabular_import_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TabularImportUtils.cleanNumericString', () {
    test('treats a lone comma as a decimal separator and groups thousands', () {
      expect(TabularImportUtils.cleanNumericString('12,5'), '12.5');
      expect(TabularImportUtils.cleanNumericString('1,234'), '1234');
      expect(TabularImportUtils.cleanNumericString('1,234.50'), '1234.50');
      expect(TabularImportUtils.cleanNumericString(' 25 '), '25');
    });

    test('normalizes Arabic-Indic digits and separators', () {
      expect(TabularImportUtils.cleanNumericString('١٢٣٤'), '1234');
      expect(TabularImportUtils.cleanNumericString('۱۲٫۵'), '12.5');
      expect(TabularImportUtils.cleanNumericString('١٬٢٣٤'), '1234');
      expect(TabularImportUtils.normalizeDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
      expect(TabularImportUtils.normalizeDigits('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    });
  });

  group('TabularImportUtils numeric parsers', () {
    test('parseNonNegativeDouble handles commas and rejects bad input', () {
      expect(TabularImportUtils.parseNonNegativeDouble('12,5'), 12.5);
      expect(TabularImportUtils.parseNonNegativeDouble('1,234.5'), 1234.5);
      expect(TabularImportUtils.parseNonNegativeDouble('-1'), isNull);
      expect(TabularImportUtils.parseNonNegativeDouble('abc'), isNull);
      expect(TabularImportUtils.parseNonNegativeDouble('NaN'), isNull);
      expect(TabularImportUtils.parseNonNegativeDouble('Infinity'), isNull);
    });

    test('parseNonNegativeInt returns null instead of throwing', () {
      // A decimal-comma value is a fraction, not 125.
      expect(TabularImportUtils.parseNonNegativeInt('12,5'), isNull);
      expect(TabularImportUtils.parseNonNegativeInt('1,250'), 1250);
      expect(TabularImportUtils.parseNonNegativeInt('١٢٣'), 123);
      expect(TabularImportUtils.parseNonNegativeInt('NaN'), isNull);
      expect(TabularImportUtils.parseNonNegativeInt('Infinity'), isNull);
      expect(TabularImportUtils.parseNonNegativeInt('1e20'), isNull);
      expect(TabularImportUtils.parseNonNegativeInt('-3'), isNull);
    });

    test('parseManufactureYear validates the supported range', () {
      expect(TabularImportUtils.parseManufactureYear('2025'), 2025);
      expect(TabularImportUtils.parseManufactureYear('٢٠٢٥'), 2025);
      expect(TabularImportUtils.parseManufactureYear('1800'), isNull);
      expect(TabularImportUtils.parseManufactureYear('2101'), isNull);
      expect(TabularImportUtils.parseManufactureYear(''), isNull);
    });
  });

  group('TabularImportUtils.decodeBytesToString', () {
    test('strips a UTF-8 BOM and decodes Arabic', () {
      final bytes = Uint8List.fromList([
        0xEF,
        0xBB,
        0xBF,
        ...utf8.encode('اسم الصنف'),
      ]);
      expect(TabularImportUtils.decodeBytesToString(bytes), 'اسم الصنف');
    });

    test('falls back to Latin-1 when bytes are not valid UTF-8', () {
      // 0xE9 is "é" in Latin-1 but an invalid single UTF-8 byte.
      final bytes = Uint8List.fromList([0x63, 0x61, 0x66, 0xE9]);
      expect(TabularImportUtils.decodeBytesToString(bytes), 'café');
    });
  });

  group('TabularImportUtils.parseDelimitedRows', () {
    test('parses quoted cells with commas, escaped quotes, and newlines', () {
      const csv =
          'name,note\r\n'
          '"Widget, large",He said "hi"\r\n'
          '"Wrap ""quoted""","Line 1\nLine 2"\r\n';
      final rows = TabularImportUtils.parseDelimitedRows(csv);
      expect(rows, [
        ['name', 'note'],
        ['Widget, large', 'He said "hi"'],
        ['Wrap "quoted"', 'Line 1\nLine 2'],
      ]);
    });

    test('keeps a literal quote inside an unquoted field', () {
      const csv = 'Item,Size\n24" TV,54"';
      final rows = TabularImportUtils.parseDelimitedRows(csv);
      expect(rows, [
        ['Item', 'Size'],
        ['24" TV', '54"'],
      ]);
    });

    test('auto-detects tab and semicolon delimiters', () {
      expect(TabularImportUtils.parseDelimitedRows('a\tb\n1\t2'), [
        ['a', 'b'],
        ['1', '2'],
      ]);
      expect(TabularImportUtils.parseDelimitedRows('a;b\n1;2'), [
        ['a', 'b'],
        ['1', '2'],
      ]);
    });

    test('strips a BOM, skips blank lines, and keeps the last row', () {
      final rows = TabularImportUtils.parseDelimitedRows(
        '\uFEFFname,price\n\nA,1\nB,2',
      );
      expect(rows, [
        ['name', 'price'],
        ['A', '1'],
        ['B', '2'],
      ]);
      expect(TabularImportUtils.parseDelimitedRows('   \n  '), isEmpty);
    });
  });

  group('TabularImportUtils.splitMultiValue / CSV encoding', () {
    test('splits on comma, Arabic comma, pipe, and semicolon uniquely', () {
      expect(
        TabularImportUtils.splitMultiValue('Red, Blue، Red | green;Blue'),
        ['Red', 'Blue', 'green'],
      );
      expect(TabularImportUtils.splitMultiValue('  '), isEmpty);
    });

    test('encodeCsvBytesWithBom round-trips special characters', () {
      const rows = [
        ['name', 'note'],
        ['Widget, large', 'Says "hi"'],
        ['Line\nbreak', 'plain'],
      ];
      final bytes = TabularImportUtils.encodeCsvBytesWithBom(rows);
      expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      final decoded = TabularImportUtils.decodeBytesToString(bytes);
      expect(TabularImportUtils.parseDelimitedRows(decoded), rows);
    });
  });
}
