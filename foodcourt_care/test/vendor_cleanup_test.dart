import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/core/router/app_router.dart';
import 'package:foodcourt_care/features/navigation/presentation/pages/vendor_shell.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('Vendor inventory and promotion routes are not registered', () {
    final paths = <String>[];

    void collectRoutes(List<RouteBase> routes) {
      for (final route in routes) {
        if (route is GoRoute) paths.add(route.path);
        collectRoutes(route.routes);
      }
    }

    collectRoutes(appRouter.configuration.routes);

    expect(paths, contains('/vendor/ingredients'));
    expect(paths, contains(r'/vendor/:id(\d+)'));
    expect(paths, isNot(contains('/vendor/:id')));
    expect(paths, isNot(contains('/vendor/inventory')));
    expect(paths, isNot(contains('/vendor/promotions')));
  });

  testWidgets(
    'Vendor navigation keeps Ingredient Master without legacy destinations',
    (tester) async {
      tester.view.physicalSize = const Size(700, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = GoRouter(
        initialLocation: '/vendor/ingredients',
        routes: [
          ShellRoute(
            builder: (context, state, child) => VendorShell(child: child),
            routes: [
              GoRoute(
                path: '/vendor/ingredients',
                builder: (context, state) => const Scaffold(
                  body: Center(child: Text('Ingredient Master')),
                ),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)),
      );
      await tester.pumpAndSettle();

      expect(find.text('วัตถุดิบ'), findsOneWidget);
      expect(find.textContaining('สต็อก'), findsNothing);
      expect(find.textContaining('คลัง'), findsNothing);
      expect(find.textContaining('โปรโมชัน'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
