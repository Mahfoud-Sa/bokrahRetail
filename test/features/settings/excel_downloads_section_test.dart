import 'dart:typed_data';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/widgets/excel_downloads_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lists and downloads each available Excel template', (
    tester,
  ) async {
    final savedFiles = <(String, Uint8List)>[];

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ExcelDownloadsSection(
            templateSaver: (bytes, fileName) async {
              savedFiles.add((fileName, bytes));
              return fileName;
            },
          ),
        ),
      ),
    );

    expect(find.text('Excel Downloads'), findsOneWidget);
    expect(find.text('Item Catalog Template'), findsOneWidget);
    expect(find.text('Purchase Invoice Template'), findsOneWidget);

    for (final entry in [
      (
        key: const ValueKey('settings_download_items_excel'),
        filename: 'items_import_template.xlsx',
      ),
      (
        key: const ValueKey('settings_download_purchase_excel'),
        filename: 'purchase_invoice_template.xlsx',
      ),
    ]) {
      await tester.tap(
        find.descendant(
          of: find.byKey(entry.key),
          matching: find.byType(IconButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(savedFiles.last.$1, entry.filename);
      expect(savedFiles.last.$2, isNotEmpty);
      expect(savedFiles.last.$2.take(2), [0x50, 0x4b]);
    }

    expect(savedFiles, hasLength(2));
  });

  testWidgets('localizes the Excel download section in Arabic', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: ExcelDownloadsSection()),
      ),
    );

    expect(find.text('تنزيلات Excel'), findsOneWidget);
    expect(find.text('قالب دليل الأصناف'), findsOneWidget);
    expect(find.text('قالب فاتورة الشراء'), findsOneWidget);
  });
}
