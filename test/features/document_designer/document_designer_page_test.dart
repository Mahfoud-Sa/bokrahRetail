import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/datasources/document_template_local_datasource.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/datasources/workstation_printer_local_datasource.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/repositories/document_template_repository_impl.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/repositories/workstation_printer_repository_impl.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/entities/document_type.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/cubits/document_designer_cubit.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/cubits/document_designer_state.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/pages/document_designer_page.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/fluent_region_tab_bar.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<DocumentDesignerCubit> _createLoadedCubit({int storeId = 1}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final cubit = DocumentDesignerCubit(
    templateRepository: DocumentTemplateRepositoryImpl(
      DocumentTemplateLocalDataSource(prefs),
    ),
    printerRepository: WorkstationPrinterRepositoryImpl(
      WorkstationPrinterLocalDataSource(prefs),
    ),
  );
  await cubit.load(storeId: storeId);
  return cubit;
}

Widget _wrapDesigner({
  required DocumentDesignerCubit cubit,
  Locale locale = const Locale('ar'),
  bool canEdit = true,
}) {
  final isArabic = locale.languageCode == 'ar';
  return MaterialApp(
    locale: locale,
    theme: BkTheme.light(arabic: isArabic),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: DocumentDesignerPage(
      cubit: cubit,
      canEditOverride: canEdit,
      storeOverride: StoreEntity.defaultStore(),
    ),
  );
}

void main() {
  testWidgets(
    'DocumentDesignerPage renders Fluent region tabs, split-pane preview, and read-only guard in AR RTL',
    (tester) async {
      final cubit = await _createLoadedCubit();

      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(_wrapDesigner(cubit: cubit, canEdit: false));
      await tester.pump();

      expect(find.text('مصمم المستندات والقوالب'), findsOneWidget);
      expect(find.byType(FluentRegionTabBar), findsOneWidget);
      expect(
        find.text(
          'وضع العرض فقط: يلزم صلاحية مالك المتجر أو المسؤول لتعديل القوالب',
        ),
        findsOneWidget,
      );
      expect(find.text('INV-20261211-0001'), findsOneWidget);

      await cubit.close();
    },
  );

  testWidgets(
    'switches Fluent region tabs, edits custom column label, and updates live preview',
    (tester) async {
      final cubit = await _createLoadedCubit();

      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(_wrapDesigner(cubit: cubit));
      await tester.pump();

      // Switch to Columns region tab.
      final columnsTab = find.byKey(
        const ValueKey('fluent_region_tab_columns'),
      );
      await tester.ensureVisible(columnsTab);
      await tester.pumpAndSettle();
      await tester.tap(columnsTab);
      await tester.pump();

      final itemLabelArField = find.byKey(
        const ValueKey('col_label_ar_item_name'),
      );
      expect(itemLabelArField, findsOneWidget);

      await tester.enterText(itemLabelArField, 'اسم المنتج المخصص');
      await tester.pump();

      // Custom label immediately appears in live preview table header.
      expect(find.text('اسم المنتج المخصص'), findsWidgets);

      await cubit.close();
    },
  );

  testWidgets(
    'switches document type without dropdown assertion error and opens printer margins',
    (tester) async {
      final cubit = await _createLoadedCubit();

      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(_wrapDesigner(cubit: cubit));
      await tester.pump();

      // Switch to Printer region tab first so both toolbar and printer dropdowns are mounted.
      final printerTab = find.byKey(
        const ValueKey('fluent_region_tab_printer'),
      );
      await tester.ensureVisible(printerTab);
      await tester.tap(printerTab);
      await tester.pump();

      expect(find.byKey(const ValueKey('printer_margin_top')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('printer_margin_bottom')),
        findsOneWidget,
      );

      // Switch Document Type to Purchase Invoice — must not throw dropdown assertion error.
      cubit.selectDocumentType(DocumentType.purchaseInvoice);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('PUR-20261211-0001'), findsOneWidget);

      await cubit.close();
    },
  );

  testWidgets(
    'reset defaults requires confirmation and refreshes template name text field',
    (tester) async {
      final cubit = await _createLoadedCubit();

      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(_wrapDesigner(cubit: cubit));
      await tester.pump();

      final originalName =
          (cubit.state as DocumentDesignerLoaded).activeTemplate.name;

      // Edit template name in the Sections region.
      final nameField = find.widgetWithText(TextField, 'اسم القالب');
      await tester.enterText(nameField, 'قالب معدل مؤقت');
      await tester.pump();
      expect(find.text('قالب معدل مؤقت'), findsOneWidget);

      // Click Reset Defaults icon and confirm dialog.
      await tester.tap(find.byTooltip('استعادة الافتراضي'));
      await tester.pumpAndSettle();

      expect(find.text('استعادة القوالب الافتراضية؟'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'استعادة الافتراضي'));
      await tester.pumpAndSettle();

      final controller = tester.widget<TextField>(nameField).controller!;
      expect(controller.text, originalName);

      await cubit.close();
    },
  );

  test('duplicateActiveTemplate preserves unsaved draft changes', () async {
    final cubit = await _createLoadedCubit();
    final initial = cubit.state as DocumentDesignerLoaded;

    cubit.updateDraft(
      initial.activeTemplate.copyWith(customHeaderNote: 'ملاحظة مسودة جديدة'),
    );
    final ok = await cubit.duplicateActiveTemplate('نسخة مع التعديلات');

    expect(ok, isTrue);
    final loaded = cubit.state as DocumentDesignerLoaded;
    expect(loaded.activeTemplate.name, 'نسخة مع التعديلات');
    expect(loaded.activeTemplate.customHeaderNote, 'ملاحظة مسودة جديدة');
    expect(loaded.hasUnsavedChanges, isFalse);

    await cubit.close();
  });
}
