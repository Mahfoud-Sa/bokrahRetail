import 'package:bokrah_retailer/app/features/items/presentation/widgets/item_editor_section_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const labels = ['Basic', 'Classification'];
  const icons = [Icons.info_outline, Icons.category_outlined];

  testWidgets('wide workspace renders a section navigation rail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 900,
            child: ItemEditorSectionNavigation(
              selectedIndex: 0,
              labels: labels,
              icons: icons,
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('item_editor_section_navigation')),
      findsOneWidget,
    );
    expect(find.text('Basic'), findsOneWidget);
  });

  testWidgets('narrow workspace uses a dropdown and reports selection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    int? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 480,
            child: ItemEditorSectionNavigation(
              selectedIndex: 0,
              labels: labels,
              icons: icons,
              compact: true,
              onSelected: (index) => selected = index,
            ),
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('item_editor_section_dropdown')),
      findsOneWidget,
    );
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classification').last);
    await tester.pumpAndSettle();
    expect(selected, 1);
  });
}
