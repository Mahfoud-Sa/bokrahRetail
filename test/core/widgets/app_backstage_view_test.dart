import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrapApp({
  required Widget home,
  Locale locale = const Locale('en'),
  BkThemeMode themeMode = BkThemeMode.light,
}) {
  final isArabic = locale.languageCode == 'ar';
  final theme = switch (themeMode) {
    BkThemeMode.dark => BkTheme.dark(arabic: isArabic),
    BkThemeMode.highContrast => BkTheme.highContrast(arabic: isArabic),
    BkThemeMode.light => BkTheme.light(arabic: isArabic),
  };

  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: theme.copyWith(splashFactory: InkRipple.splashFactory),
    home: home,
  );
}

class _StatefulWorkspaceHost extends StatefulWidget {
  final WidgetBuilder backstageBuilder;

  const _StatefulWorkspaceHost({required this.backstageBuilder});

  @override
  State<_StatefulWorkspaceHost> createState() => _StatefulWorkspaceHostState();
}

class _StatefulWorkspaceHostState extends State<_StatefulWorkspaceHost> {
  int _cartCount = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text('Cart Count: $_cartCount'),
          ElevatedButton(
            key: const ValueKey('increment_cart_button'),
            onPressed: () => setState(() => _cartCount++),
            child: const Text('Add Item'),
          ),
          ElevatedButton(
            key: const ValueKey('open_backstage_button'),
            onPressed: () => showAppBackstageView<void>(
              context,
              builder: widget.backstageBuilder,
            ),
            child: const Text('Open Backstage'),
          ),
        ],
      ),
    );
  }
}

void main() {
  group('AppBackstageView', () {
    testWidgets(
      'covers full workspace, preserves underlying workspace state, switches tabs lazily, and closes via Back or Escape',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        var secondTabBuilds = 0;
        String? lastSelectedTab;

        await tester.pumpWidget(
          _wrapApp(
            home: _StatefulWorkspaceHost(
              backstageBuilder: (ctx) => AppBackstageView(
                onTabChanged: (id) => lastSelectedTab = id,
                entries: [
                  const AppBackstageDivider(key: ValueKey('leading_divider')),
                  AppBackstageTab(
                    key: const ValueKey('tab_one'),
                    id: 'one',
                    label: 'Overview',
                    icon: Icons.dashboard_outlined,
                    contentBuilder: (innerCtx) => Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Tab One Body'),
                          TextButton(
                            key: const ValueKey('jump_to_two'),
                            onPressed: () =>
                                AppBackstageScope.of(innerCtx).selectTab('two'),
                            child: const Text('Go Two'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const AppBackstageDivider(key: ValueKey('mid_divider_1')),
                  const AppBackstageDivider(key: ValueKey('mid_divider_2')),
                  AppBackstageTab(
                    key: const ValueKey('tab_two'),
                    id: 'two',
                    label: 'Details',
                    icon: Icons.tune_rounded,
                    contentBuilder: (_) {
                      secondTabBuilds++;
                      return const Center(child: Text('Tab Two Body'));
                    },
                  ),
                  const AppBackstageDivider(key: ValueKey('trailing_divider')),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Mutate workspace state before opening Backstage
        await tester.tap(find.byKey(const ValueKey('increment_cart_button')));
        await tester.pump();
        expect(find.text('Cart Count: 1'), findsOneWidget);

        // Open Backstage View
        await tester.tap(find.byKey(const ValueKey('open_backstage_button')));
        await tester.pumpAndSettle();

        final backstageFinder = find.byKey(
          const ValueKey('app_backstage_view'),
        );
        expect(backstageFinder, findsOneWidget);
        expect(tester.getSize(backstageFinder), const Size(1280, 800));

        // Leading, trailing, and duplicate dividers are stripped
        expect(find.byKey(const ValueKey('leading_divider')), findsNothing);
        expect(find.byKey(const ValueKey('trailing_divider')), findsNothing);
        expect(find.byKey(const ValueKey('mid_divider_1')), findsOneWidget);
        expect(find.byKey(const ValueKey('mid_divider_2')), findsNothing);

        // Lazy tab mounting: tab two has not built yet
        expect(find.text('Tab One Body'), findsOneWidget);
        expect(secondTabBuilds, 0);

        // Rail sits on the left in LTR
        final railRect = tester.getRect(
          find.byKey(const ValueKey('app_backstage_rail')),
        );
        final paneRect = tester.getRect(
          find.byKey(const ValueKey('app_backstage_content_pane')),
        );
        expect(railRect.right, lessThanOrEqualTo(paneRect.left + 0.1));

        // Switch tab via AppBackstageScope
        await tester.tap(find.byKey(const ValueKey('jump_to_two')));
        await tester.pumpAndSettle();
        expect(find.text('Tab Two Body'), findsOneWidget);
        expect(secondTabBuilds, 1);
        expect(lastSelectedTab, 'two');

        // Dismiss via Back button and confirm underlying workspace state survived
        await tester.tap(find.byKey(const ValueKey('backstage_back_button')));
        await tester.pumpAndSettle();
        expect(backstageFinder, findsNothing);
        expect(find.text('Cart Count: 1'), findsOneWidget);

        // Re-open and dismiss via Escape key
        await tester.tap(find.byKey(const ValueKey('open_backstage_button')));
        await tester.pumpAndSettle();
        expect(backstageFinder, findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(backstageFinder, findsNothing);
        expect(find.text('Cart Count: 1'), findsOneWidget);
      },
    );

    testWidgets(
      'mirrors navigation rail to the right in Arabic RTL and handles closeBeforeAction',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        var stayOpenActionCount = 0;
        var closeActionCount = 0;

        await tester.pumpWidget(
          _wrapApp(
            locale: const Locale('ar'),
            home: _StatefulWorkspaceHost(
              backstageBuilder: (_) => AppBackstageView(
                entries: [
                  AppBackstageTab(
                    id: 'account',
                    label: 'الحساب',
                    icon: Icons.person_outline,
                    contentBuilder: (_) => const Center(child: Text('محتوى')),
                  ),
                ],
                footerEntries: [
                  AppBackstageAction(
                    key: const ValueKey('stay_open_action'),
                    label: 'إجراء مباشر',
                    icon: Icons.bolt_outlined,
                    closeBeforeAction: false,
                    onPressed: () => stayOpenActionCount++,
                  ),
                  AppBackstageAction(
                    key: const ValueKey('close_action'),
                    label: 'تسجيل الخروج',
                    icon: Icons.logout_rounded,
                    isDestructive: true,
                    onPressed: () => closeActionCount++,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('open_backstage_button')));
        await tester.pumpAndSettle();

        final railRect = tester.getRect(
          find.byKey(const ValueKey('app_backstage_rail')),
        );
        final paneRect = tester.getRect(
          find.byKey(const ValueKey('app_backstage_content_pane')),
        );
        // In Arabic RTL, the rail sits on the RIGHT edge of the viewport
        expect(railRect.left, greaterThanOrEqualTo(paneRect.right - 0.1));

        // Action with closeBeforeAction: false keeps Backstage open
        await tester.tap(find.byKey(const ValueKey('stay_open_action')));
        await tester.pumpAndSettle();
        expect(stayOpenActionCount, 1);
        expect(
          find.byKey(const ValueKey('app_backstage_view')),
          findsOneWidget,
        );

        // Action with closeBeforeAction: true closes Backstage then executes
        await tester.tap(find.byKey(const ValueKey('close_action')));
        await tester.pumpAndSettle();
        expect(closeActionCount, 1);
        expect(find.byKey(const ValueKey('app_backstage_view')), findsNothing);
      },
    );

    testWidgets(
      'adapts cleanly at 360px compact mobile width and in High Contrast / Dark themes without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        for (final mode in [BkThemeMode.dark, BkThemeMode.highContrast]) {
          await tester.pumpWidget(
            _wrapApp(
              locale: const Locale('ar'),
              themeMode: mode,
              home: AppBackstageView(
                key: ValueKey('backstage_${mode.name}'),
                entries: [
                  AppBackstageTab(
                    key: const ValueKey('compact_tab_1'),
                    id: 't1',
                    label: 'الحساب الشخصي',
                    icon: Icons.person_outline,
                    contentBuilder: (_) => const Center(child: Text('تبويب 1')),
                  ),
                  AppBackstageTab(
                    key: const ValueKey('compact_tab_2'),
                    id: 't2',
                    label: 'الإعدادات والمظهر',
                    icon: Icons.tune_rounded,
                    contentBuilder: (_) => const Center(child: Text('تبويب 2')),
                  ),
                ],
                footerEntries: [
                  AppBackstageAction(
                    key: const ValueKey('compact_sign_out'),
                    label: 'تسجيل الخروج',
                    icon: Icons.logout_rounded,
                    isDestructive: true,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey('app_backstage_compact_header')),
            findsOneWidget,
          );
          expect(find.text('تبويب 1'), findsOneWidget);

          final tab2 = find.byKey(const ValueKey('compact_tab_2'));
          await tester.ensureVisible(tab2);
          await tester.pumpAndSettle();
          await tester.tap(tab2);
          await tester.pumpAndSettle();
          expect(find.text('تبويب 2'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
