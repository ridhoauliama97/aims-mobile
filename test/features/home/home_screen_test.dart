import 'package:aims_mobile/features/home/home_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

void main() {
  testWidgets('shows four modules and opens 5S', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/audits', builder: (_, _) => const Text('audits')),
        GoRoute(path: '/five-s', builder: (_, _) => const Text('five-s')),
        GoRoute(path: '/profile', builder: (_, _) => const Text('profile')),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(FakeSessionController.new),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Audit Internal'), findsOneWidget);
    expect(find.text('5S'), findsOneWidget);
    expect(find.text('P3'), findsOneWidget);
    expect(find.text('CAPA'), findsOneWidget);

    await tester.tap(find.text('5S'));
    await tester.pumpAndSettle();
    expect(find.text('five-s'), findsOneWidget);
  });

  testWidgets('hub does not overflow at 3x text size', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(960, 2700);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/profile', builder: (_, _) => const Text('profile')),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(FakeSessionController.new),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
