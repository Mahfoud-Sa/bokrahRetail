import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/onboarding/onboarding.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildOnboardingHarness({
  required Widget child,
  Locale locale = const Locale('en'),
  bool dark = false,
}) {
  final isArabic = locale.languageCode == 'ar';
  final theme = dark
      ? BkTheme.dark(arabic: isArabic)
      : BkTheme.light(arabic: isArabic);
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: theme.copyWith(splashFactory: InkRipple.splashFactory),
    home: Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: child,
    ),
  );
}

void main() {
  group('Onboarding feature', () {
    test('OnboardingLocalDataSourceImpl persists completion and reset state', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final dataSource = OnboardingLocalDataSourceImpl(
        sharedPreferences: prefs,
      );

      expect(dataSource.hasCompletedOnboarding(), isFalse);

      await dataSource.markOnboardingCompleted();
      expect(dataSource.hasCompletedOnboarding(), isTrue);
      expect(prefs.getBool(kHasCompletedAppOnboardingKey), isTrue);

      await dataSource.resetOnboarding();
      expect(dataSource.hasCompletedOnboarding(), isFalse);
    });

    testWidgets(
      'showAppOnboardingTour falls back to AppOnboardingDialog when no targets are mounted',
      (tester) async {
        var finished = false;

        await tester.pumpWidget(
          _buildOnboardingHarness(
            child: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showAppOnboardingTour(
                    context: context,
                    targets: HomeOnboardingTargets(
                      posKey: GlobalKey(),
                      purchasesKey: GlobalKey(),
                      itemsKey: GlobalKey(),
                      accountMenuKey: GlobalKey(),
                    ),
                    onFinish: () => finished = true,
                  ),
                  child: const Text('Start'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Start'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('app_onboarding_dialog')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('app_onboarding_close_button')),
        );
        await tester.pumpAndSettle();

        expect(finished, isTrue);
      },
    );
  });
}
