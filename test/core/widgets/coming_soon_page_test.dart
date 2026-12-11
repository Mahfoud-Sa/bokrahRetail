import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/core/widgets/pages/coming_soon_page.dart';

Widget _routerApp({
  required String initialLocation,
  required Widget Function(BuildContext, GoRouterState) builder,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: initialLocation,
        builder: (context, state) => Scaffold(body: builder(context, state)),
      ),
    ],
  );
  return MaterialApp.router(
    theme: RetailTheme.light(arabic: false),
    routerConfig: router,
  );
}

void main() {
  group('ComingSoonView back-to-home button visibility', () {
    testWidgets('hides Back to Dashboard button on /home for dashboard view', (
      tester,
    ) async {
      await tester.pumpWidget(
        _routerApp(
          initialLocation: '/home',
          builder: (_, _) => ComingSoonView.dashboard(onBack: () {}),
        ),
      );
      await tester.pump();

      expect(find.text('Back to Dashboard'), findsNothing);
    });

    testWidgets(
      'hides Back to Dashboard button on /home when onBack is null and cannot pop',
      (tester) async {
        await tester.pumpWidget(
          _routerApp(
            initialLocation: '/home',
            builder: (_, _) => const ComingSoonView.invoices(),
          ),
        );
        await tester.pump();

        expect(find.text('Back to Dashboard'), findsNothing);
      },
    );

    testWidgets(
      'shows Back to Dashboard button on /home for other feature tabs with onBack',
      (tester) async {
        var tapped = false;
        await tester.pumpWidget(
          _routerApp(
            initialLocation: '/home',
            builder: (_, _) =>
                ComingSoonView.invoices(onBack: () => tapped = true),
          ),
        );
        await tester.pump();

        expect(find.text('Back to Dashboard'), findsOneWidget);
        await tester.ensureVisible(find.text('Back to Dashboard'));
        await tester.pump();
        await tester.tap(find.text('Back to Dashboard'));
        await tester.pump();
        expect(tapped, isTrue);
      },
    );

    testWidgets(
      'shows Back to Dashboard button when visiting /dashboard standalone route',
      (tester) async {
        await tester.pumpWidget(
          _routerApp(
            initialLocation: '/dashboard',
            builder: (_, _) => const ComingSoonView.dashboard(),
          ),
        );
        await tester.pump();

        expect(find.text('Back to Dashboard'), findsOneWidget);
      },
    );
  });
}
