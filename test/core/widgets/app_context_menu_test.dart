import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap({
  required Widget child,
  ThemeData? theme,
  TextDirection textDirection = TextDirection.ltr,
}) {
  return MaterialApp(
    theme:
        theme ?? RetailTheme.light(arabic: textDirection == TextDirection.rtl),
    home: Directionality(
      textDirection: textDirection,
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

Future<void> _secondaryClick(WidgetTester tester, Finder finder) async {
  final center = tester.getCenter(finder);
  final gesture = await tester.startGesture(
    center,
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryMouseButton,
  );
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  group('AppContextMenu', () {
    testWidgets('opens on secondary click and invokes selected item callback', (
      tester,
    ) async {
      var opened = false;
      var closed = false;
      var edited = false;

      await tester.pumpWidget(
        _wrap(
          child: AppContextMenu(
            onOpen: () => opened = true,
            onClose: () => closed = true,
            items: [
              AppContextMenuItem(
                key: const ValueKey('ctx_edit'),
                label: 'Edit Item',
                icon: Icons.edit_outlined,
                shortcutLabel: 'F2',
                onSelected: () => edited = true,
              ),
              AppContextMenuItem(
                key: const ValueKey('ctx_delete'),
                label: 'Delete Item',
                icon: Icons.delete_outline,
                isDestructive: true,
                onSelected: () {},
              ),
            ],
            child: const SizedBox(
              key: ValueKey('ctx_target'),
              width: 220,
              height: 80,
              child: ColoredBox(color: Colors.blue),
            ),
          ),
        ),
      );

      expect(find.text('Edit Item'), findsNothing);

      await _secondaryClick(tester, find.byKey(const ValueKey('ctx_target')));

      expect(opened, isTrue);
      expect(find.text('Edit Item'), findsOneWidget);
      expect(find.text('Delete Item'), findsOneWidget);
      expect(find.text('F2'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('ctx_edit')));
      await tester.pumpAndSettle();

      expect(edited, isTrue);
      expect(closed, isTrue);
      expect(find.text('Edit Item'), findsNothing);
    });

    testWidgets('preserves primary click handling on child widgets', (
      tester,
    ) async {
      var primaryTapped = false;

      await tester.pumpWidget(
        _wrap(
          child: AppContextMenu(
            items: [AppContextMenuItem(label: 'Inspect', onSelected: () {})],
            child: ElevatedButton(
              key: const ValueKey('primary_btn'),
              onPressed: () => primaryTapped = true,
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('primary_btn')));
      await tester.pumpAndSettle();

      expect(primaryTapped, isTrue);
      expect(find.text('Inspect'), findsNothing);
    });

    testWidgets('supports optional long-press trigger', (tester) async {
      await tester.pumpWidget(
        _wrap(
          child: AppContextMenu(
            key: const ValueKey('ctx_long_press_on'),
            enableLongPress: true,
            items: [AppContextMenuItem(label: 'Duplicate', onSelected: () {})],
            child: const SizedBox(
              key: ValueKey('long_press_target'),
              width: 180,
              height: 60,
              child: ColoredBox(color: Colors.transparent),
            ),
          ),
        ),
      );

      await tester.longPress(find.byKey(const ValueKey('long_press_target')));
      await tester.pumpAndSettle();
      expect(find.text('Duplicate'), findsOneWidget);

      // Re-mount a fresh AppContextMenu with long press disabled
      await tester.pumpWidget(
        _wrap(
          child: AppContextMenu(
            key: const ValueKey('ctx_long_press_off'),
            enableLongPress: false,
            items: [AppContextMenuItem(label: 'Duplicate', onSelected: () {})],
            child: const SizedBox(
              key: ValueKey('long_press_disabled_target'),
              width: 180,
              height: 60,
              child: ColoredBox(color: Colors.transparent),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.longPress(
        find.byKey(const ValueKey('long_press_disabled_target')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Duplicate'), findsNothing);
    });

    testWidgets('supports external MenuController open and close', (
      tester,
    ) async {
      final controller = MenuController();

      await tester.pumpWidget(
        _wrap(
          child: AppContextMenu(
            controller: controller,
            items: [
              AppContextMenuItem(label: 'Refresh Row', onSelected: () {}),
            ],
            child: const SizedBox(
              width: 180,
              height: 48,
              child: ColoredBox(color: Colors.transparent),
            ),
          ),
        ),
      );

      controller.open();
      await tester.pumpAndSettle();
      expect(find.text('Refresh Row'), findsOneWidget);

      controller.close();
      await tester.pumpAndSettle();
      expect(find.text('Refresh Row'), findsNothing);
    });

    testWidgets('opens via Shift+F10 and contextMenu key when focused', (
      tester,
    ) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);

      await tester.pumpWidget(
        _wrap(
          child: AppContextMenu(
            items: [AppContextMenuItem(label: 'Copy SKU', onSelected: () {})],
            child: Focus(
              focusNode: focusNode,
              autofocus: true,
              child: const SizedBox(width: 160, height: 48),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();

      expect(find.text('Copy SKU'), findsOneWidget);

      // Dismiss with Escape
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Copy SKU'), findsNothing);

      // Re-focus and trigger via Windows context menu key
      focusNode.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
      await tester.pumpAndSettle();

      expect(find.text('Copy SKU'), findsOneWidget);
    });

    testWidgets(
      'ignores disabled items and sanitizes redundant or edge dividers',
      (tester) async {
        var disabledTapped = false;

        await tester.pumpWidget(
          _wrap(
            child: AppContextMenu(
              items: [
                const AppContextMenuDivider(key: ValueKey('leading_div')),
                const AppContextMenuHeader(label: 'Inventory'),
                AppContextMenuItem(
                  key: const ValueKey('disabled_item'),
                  label: 'Archive',
                  enabled: false,
                  onSelected: () => disabledTapped = true,
                ),
                const AppContextMenuDivider(key: ValueKey('mid_div_1')),
                const AppContextMenuDivider(key: ValueKey('mid_div_2')),
                AppContextMenuItem(
                  key: const ValueKey('active_item'),
                  label: 'Print Label',
                  onSelected: () {},
                ),
                const AppContextMenuDivider(key: ValueKey('trailing_div')),
              ],
              child: const SizedBox(
                key: ValueKey('sanitize_target'),
                width: 200,
                height: 60,
              ),
            ),
          ),
        );

        await _secondaryClick(
          tester,
          find.byKey(const ValueKey('sanitize_target')),
        );

        expect(find.text('Inventory'), findsOneWidget);
        expect(find.byKey(const ValueKey('leading_div')), findsNothing);
        expect(find.byKey(const ValueKey('trailing_div')), findsNothing);
        expect(find.byKey(const ValueKey('mid_div_1')), findsOneWidget);
        expect(find.byKey(const ValueKey('mid_div_2')), findsNothing);

        await tester.tap(find.byKey(const ValueKey('disabled_item')));
        await tester.pumpAndSettle();

        expect(disabledTapped, isFalse);
      },
    );

    testWidgets('does not open when disabled or given no actionable entries', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          child: const AppContextMenu(
            items: [AppContextMenuDivider()],
            child: SizedBox(
              key: ValueKey('empty_target'),
              width: 160,
              height: 48,
            ),
          ),
        ),
      );

      await _secondaryClick(tester, find.byKey(const ValueKey('empty_target')));
      expect(find.byType(MenuAnchor), findsNothing);
    });

    testWidgets(
      'supports nested submenus and renders empty submenus as disabled',
      (tester) async {
        var exportedCsv = false;

        await tester.pumpWidget(
          _wrap(
            child: AppContextMenu(
              items: [
                AppContextMenuSubmenu(
                  key: const ValueKey('submenu_export'),
                  label: 'Export',
                  icon: Icons.download_outlined,
                  children: [
                    AppContextMenuItem(
                      key: const ValueKey('export_csv'),
                      label: 'Export CSV',
                      onSelected: () => exportedCsv = true,
                    ),
                  ],
                ),
                const AppContextMenuSubmenu(
                  key: ValueKey('submenu_empty'),
                  label: 'More Tools',
                  children: [AppContextMenuDivider()],
                ),
              ],
              child: const SizedBox(
                key: ValueKey('submenu_target'),
                width: 200,
                height: 60,
              ),
            ),
          ),
        );

        await _secondaryClick(
          tester,
          find.byKey(const ValueKey('submenu_target')),
        );

        expect(find.byKey(const ValueKey('submenu_export')), findsOneWidget);
        expect(find.byKey(const ValueKey('submenu_empty')), findsOneWidget);

        // Empty submenu renders as a disabled MenuItemButton
        final emptyButton = tester.widget<MenuItemButton>(
          find.byKey(const ValueKey('submenu_empty')),
        );
        expect(emptyButton.onPressed, isNull);

        // Open nested submenu and invoke child item
        await tester.tap(find.byKey(const ValueKey('submenu_export')));
        await tester.pumpAndSettle();
        expect(find.text('Export CSV'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('export_csv')));
        await tester.pumpAndSettle();

        expect(exportedCsv, isTrue);
      },
    );

    testWidgets(
      'renders destructive styling, selected checkmark, custom header, and LTR shortcut badge in Arabic RTL dark & high-contrast themes',
      (tester) async {
        for (final theme in [
          RetailTheme.light(arabic: true),
          RetailTheme.dark(arabic: true),
          BkTheme.highContrast(arabic: true),
        ]) {
          await tester.pumpWidget(
            _wrap(
              theme: theme,
              textDirection: TextDirection.rtl,
              child: AppContextMenu(
                header: const Padding(
                  padding: EdgeInsets.all(BkSpace.sm),
                  child: Text('صنف تجريبي'),
                ),
                items: [
                  AppContextMenuItem(
                    key: const ValueKey('ar_selected'),
                    label: 'تعيين كافتراضي',
                    isSelected: true,
                    shortcutLabel: 'Ctrl+D',
                    onSelected: () {},
                  ),
                  const AppContextMenuDivider(),
                  AppContextMenuItem(
                    key: const ValueKey('ar_delete'),
                    label: 'حذف الصنف',
                    icon: Icons.delete_outline,
                    isDestructive: true,
                    onSelected: () {},
                  ),
                ],
                child: const SizedBox(
                  key: ValueKey('rtl_target'),
                  width: 220,
                  height: 64,
                ),
              ),
            ),
          );

          await _secondaryClick(
            tester,
            find.byKey(const ValueKey('rtl_target')),
          );

          expect(tester.takeException(), isNull);
          expect(find.text('صنف تجريبي'), findsOneWidget);
          expect(find.text('تعيين كافتراضي'), findsOneWidget);
          expect(find.byIcon(Icons.check_rounded), findsOneWidget);
          expect(find.text('Ctrl+D'), findsOneWidget);

          // Shortcut badge forces LTR directionality even inside Arabic RTL
          final shortcutDirection = tester.widget<Directionality>(
            find
                .ancestor(
                  of: find.text('Ctrl+D'),
                  matching: find.byType(Directionality),
                )
                .first,
          );
          expect(shortcutDirection.textDirection, TextDirection.ltr);

          // Destructive item uses theme danger token
          final deleteText = tester.widget<Text>(find.text('حذف الصنف'));
          final expectedDanger = theme
              .extension<BkThemeTokens>()!
              .colors['danger'];
          expect(deleteText.style?.color, expectedDanger);

          // Dismiss before next theme iteration
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
      },
    );
  });

  group('AppContextMenuButton', () {
    testWidgets('opens menu on tap and invokes action callback', (
      tester,
    ) async {
      var duplicated = false;

      await tester.pumpWidget(
        _wrap(
          child: AppContextMenuButton(
            key: const ValueKey('overflow_btn'),
            tooltip: 'Actions',
            items: [
              AppContextMenuItem(
                key: const ValueKey('overflow_dup'),
                label: 'Duplicate',
                icon: Icons.copy_outlined,
                onSelected: () => duplicated = true,
              ),
            ],
          ),
        ),
      );

      expect(find.byType(Tooltip), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('overflow_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Duplicate'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('overflow_dup')));
      await tester.pumpAndSettle();

      expect(duplicated, isTrue);
    });

    testWidgets('does not open when disabled', (tester) async {
      await tester.pumpWidget(
        _wrap(
          child: AppContextMenuButton(
            key: const ValueKey('disabled_overflow_btn'),
            enabled: false,
            items: [AppContextMenuItem(label: 'Edit', onSelected: () {})],
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('disabled_overflow_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Edit'), findsNothing);
    });
  });
}
