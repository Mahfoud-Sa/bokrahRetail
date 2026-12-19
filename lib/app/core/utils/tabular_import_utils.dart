import 'dart:convert';
import 'dart:typed_data';

/// Shared normalization and RFC-4180 delimited text (CSV / TSV) helpers used by
/// catalog and invoice importers.
class TabularImportUtils {
  const TabularImportUtils._();

  /// Converts Arabic-Indic and Eastern Arabic-Indic digits to ASCII digits.
  static String normalizeDigits(String input) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      final ai = arabicIndic.indexOf(ch);
      if (ai != -1) {
        buffer.write(ai);
        continue;
      }
      final ea = easternArabic.indexOf(ch);
      if (ea != -1) {
        buffer.write(ea);
        continue;
      }
      buffer.write(ch);
    }
    return buffer.toString();
  }

  /// Normalizes Arabic and English text for forgiving header and name matching.
  static String normalizeText(String input) {
    var s = normalizeDigits(input).trim().toLowerCase();
    if (s.isEmpty) return '';
    s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
    s = s
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('_', ' ')
        .replaceAll('-', ' ');
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Normalizes a numeric string: Arabic-Indic digits to ASCII, decimal
  /// separators (`٫` / decimal `,`) to `.`, and thousands separators removed.
  ///
  /// A comma is treated as a decimal separator when it is a lone comma between
  /// digits without a following `.` and is not a 3-digit grouping (so `"12,5"`
  /// becomes `"12.5"` while `"1,234"` and `"1,234.50"` become `"1234"` /
  /// `"1234.50"`).
  static String cleanNumericString(String raw) {
    var s = normalizeDigits(raw).trim();
    s = s.replaceAll('٫', '.').replaceAll('٬', '');
    if (!s.contains(',')) return s;

    final isThousandsGrouped = RegExp(
      r'^\d{1,3}(,\d{3})+(\.\d+)?$',
    ).hasMatch(s);
    if (isThousandsGrouped) return s.replaceAll(',', '');

    final commaCount = ','.allMatches(s).length;
    if (commaCount == 1 && !s.contains('.')) {
      final match = RegExp(r'^(\d+),(\d+)$').firstMatch(s);
      if (match != null &&
          (match.group(2)!.length <= 2 ||
              (match.group(1)!.length > 3 && match.group(2)!.length > 3))) {
        return '${match.group(1)}.${match.group(2)}';
      }
    }
    return s.replaceAll(',', '');
  }

  static int? parseNonNegativeInt(String raw) {
    final cleaned = cleanNumericString(raw);
    if (cleaned.isEmpty) return null;
    final asInt = int.tryParse(cleaned);
    if (asInt != null) return asInt >= 0 ? asInt : null;
    final asDouble = double.tryParse(cleaned);
    if (asDouble == null ||
        !asDouble.isFinite ||
        asDouble < 0 ||
        asDouble > 9007199254740991) {
      return null;
    }
    if ((asDouble - asDouble.roundToDouble()).abs() > 0.0001) return null;
    return asDouble.round();
  }

  static double? parseNonNegativeDouble(String raw) {
    final cleaned = cleanNumericString(raw);
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed < 0 || parsed.isNaN || parsed.isInfinite) {
      return null;
    }
    return parsed;
  }

  static int? parseManufactureYear(String raw) {
    final cleaned = cleanNumericString(raw);
    if (cleaned.isEmpty) return null;
    final year = int.tryParse(cleaned);
    if (year == null || year < 1900 || year > 2100) return null;
    return year;
  }

  /// Splits comma-, Arabic-comma-, pipe-, or semicolon-separated values into
  /// unique, trimmed strings while preserving order.
  static List<String> splitMultiValue(String raw) {
    if (raw.trim().isEmpty) return const [];
    final out = <String>[];
    for (final part in raw.split(RegExp(r'[,،|;]+'))) {
      final t = part.trim();
      if (t.isNotEmpty && !out.any((e) => e.toLowerCase() == t.toLowerCase())) {
        out.add(t);
      }
    }
    return out;
  }

  /// Decodes UTF-8 bytes (stripping a leading BOM if present). Falls back to
  /// Latin-1 when bytes are not valid UTF-8.
  static String decodeBytesToString(Uint8List bytes) {
    String content;
    try {
      content = utf8.decode(bytes);
    } on FormatException {
      content = latin1.decode(bytes);
    }
    if (content.startsWith('\uFEFF')) {
      content = content.substring(1);
    }
    return content;
  }

  /// Parses CSV or TSV text into rows of cell strings, auto-detecting `\t`, `;`,
  /// or `,` from the first non-empty line and supporting RFC-4180 quotes.
  static List<List<String>> parseDelimitedRows(String text) {
    var content = text;
    if (content.startsWith('\uFEFF')) {
      content = content.substring(1);
    }
    if (content.trim().isEmpty) return const [];

    final delimiter = _detectDelimiter(content);
    final rows = <List<String>>[];
    var currentRow = <String>[];
    final currentField = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < content.length; i++) {
      final ch = content[i];

      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < content.length && content[i + 1] == '"') {
            currentField.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          currentField.write(ch);
        }
        continue;
      }

      if (ch == '"' && currentField.isEmpty) {
        // Quotes only open a quoted field at the start of that field; a quote
        // inside an unquoted value (e.g. `24" TV`) is a literal character.
        inQuotes = true;
      } else if (ch == '"') {
        currentField.write(ch);
      } else if (ch == delimiter) {
        currentRow.add(currentField.toString().trim());
        currentField.clear();
      } else if (ch == '\r' || ch == '\n') {
        if (ch == '\r' && i + 1 < content.length && content[i + 1] == '\n') {
          i++;
        }
        currentRow.add(currentField.toString().trim());
        currentField.clear();
        if (currentRow.any((c) => c.isNotEmpty)) {
          rows.add(currentRow);
        }
        currentRow = <String>[];
      } else {
        currentField.write(ch);
      }
    }

    if (currentField.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(currentField.toString().trim());
      if (currentRow.any((c) => c.isNotEmpty)) {
        rows.add(currentRow);
      }
    }

    return rows;
  }

  static String _detectDelimiter(String content) {
    final firstLine = content
        .split(RegExp(r'\r?\n'))
        .firstWhere((line) => line.trim().isNotEmpty, orElse: () => '');
    var tabs = 0;
    var semicolons = 0;
    var commas = 0;
    var inQuotes = false;

    for (var i = 0; i < firstLine.length; i++) {
      final ch = firstLine[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if (!inQuotes) {
        if (ch == '\t') tabs++;
        if (ch == ';') semicolons++;
        if (ch == ',') commas++;
      }
    }

    if (tabs > 0 && tabs >= commas && tabs >= semicolons) return '\t';
    if (semicolons > commas) return ';';
    return ',';
  }

  /// Encodes rows into UTF-8 bytes with a leading BOM so Microsoft Excel opens
  /// Arabic CSV files cleanly without mojibake.
  static Uint8List encodeCsvBytesWithBom(List<List<String>> rows) {
    final buffer = StringBuffer('\uFEFF');
    for (final row in rows) {
      buffer.writeln(row.map(_escapeCsvCell).join(','));
    }
    return Uint8List.fromList(utf8.encode(buffer.toString()));
  }

  static String _escapeCsvCell(String cell) {
    if (cell.contains(',') ||
        cell.contains('"') ||
        cell.contains('\n') ||
        cell.contains('\r')) {
      return '"${cell.replaceAll('"', '""')}"';
    }
    return cell;
  }
}
