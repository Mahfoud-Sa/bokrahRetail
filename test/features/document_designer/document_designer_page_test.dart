import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/datasources/document_template_local_datasource.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/datasources/workstation_printer_local_datasource.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/repositories/document_template_repository_impl.dart';
import 'package:bokrah_retailer/app/features/document_designer/data/repositories/workstation_printer_repository_impl.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/cubits/document_designer_cubit.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/pages/document_designer_page.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'DocumentDesignerPage renders split-pane preview and read-only guard in AR RTL',
    (tester) async {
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
      await cubit.load(storeId: 1);

      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          theme: BkTheme.light(arabic: true),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DocumentDesignerPage(
            cubit: cubit,
            canEditOverride: false,
            storeOverride: StoreEntity.defaultStore(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('مصمم المستندات والقوالب'), findsOneWidget);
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
}
