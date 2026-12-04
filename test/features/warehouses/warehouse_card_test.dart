import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/widgets/warehouse_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap({required Widget child, Locale locale = const Locale('en')}) {
  final isArabic = locale.languageCode == 'ar';
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: BkTheme.light(
      arabic: isArabic,
    ).copyWith(splashFactory: InkRipple.splashFactory),
    home: Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets(
    'WarehouseCard renders warehouse metadata and invokes admin actions',
    (tester) async {
      var edited = false;
      var deleted = false;
      var setDefault = false;

      final warehouse = WarehouseEntity(
        id: 1,
        name: 'Branch Warehouse',
        code: 'WH-02',
        type: WarehouseType.branch,
        managerName: 'Khaled',
        phone: '0509998888',
        address: 'King Fahd Rd',
        isDefault: false,
        isActive: true,
        createdAt: DateTime(2026),
      );

      await tester.pumpWidget(
        _wrap(
          child: WarehouseCard(
            warehouse: warehouse,
            canManage: true,
            onEdit: () => edited = true,
            onDelete: () => deleted = true,
            onSetDefault: () => setDefault = true,
          ),
        ),
      );

      expect(find.text('Branch Warehouse'), findsOneWidget);
      expect(find.text('WH-02'), findsOneWidget);
      expect(find.text('Branch'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Khaled'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.star_outline_rounded));
      expect(setDefault, isTrue);

      await tester.tap(find.byIcon(Icons.edit_outlined));
      expect(edited, isTrue);

      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      expect(deleted, isTrue);
    },
  );

  testWidgets(
    'WarehouseCard hides admin actions when canManage is false and renders in Arabic RTL',
    (tester) async {
      final warehouse = WarehouseEntity(
        id: 1,
        name: 'المستودع الرئيسي',
        code: 'WH-01',
        type: WarehouseType.main,
        isDefault: true,
        isActive: true,
        createdAt: DateTime(2026),
      );

      await tester.pumpWidget(
        _wrap(
          locale: const Locale('ar'),
          child: WarehouseCard(
            warehouse: warehouse,
            canManage: false,
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      );

      expect(find.text('المستودع الرئيسي'), findsOneWidget);
      expect(find.text('رئيسي'), findsOneWidget);
      expect(find.text('افتراضي'), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    },
  );
}
