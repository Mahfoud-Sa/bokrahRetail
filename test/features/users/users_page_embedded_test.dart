import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/users/presentation/pages/users_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildEmbeddedUsersHarness({required Locale locale}) {
  final isArabic = locale.languageCode == 'ar';
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: BkTheme.light(arabic: isArabic),
    home: Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: const UsersPage(embedded: true),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'UsersPage(embedded: true) renders without AppBar and respects LTR English directionality',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        _buildEmbeddedUsersHarness(locale: const Locale('en')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('users_page_embedded')), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Users & Roles'), findsOneWidget);
      expect(find.text('Staff & Users'), findsOneWidget);
      expect(find.text('Roles & Permissions'), findsOneWidget);

      final embeddedContext = tester.element(
        find.byKey(const ValueKey('users_page_embedded')),
      );
      expect(Directionality.of(embeddedContext), TextDirection.ltr);
    },
  );

  testWidgets(
    'UsersPage(embedded: true) renders localized Arabic header and respects RTL directionality',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        _buildEmbeddedUsersHarness(locale: const Locale('ar')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('users_page_embedded')), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('المستخدمون والأدوار'), findsOneWidget);

      final embeddedContext = tester.element(
        find.byKey(const ValueKey('users_page_embedded')),
      );
      expect(Directionality.of(embeddedContext), TextDirection.rtl);
    },
  );
}
