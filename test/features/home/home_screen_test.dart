import 'package:aims_mobile/data/models/user_profile.dart';
import 'package:aims_mobile/features/home/home_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

Future<void> pumpHome(
  WidgetTester tester, {
  SessionState? session,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/audits', builder: (_, _) => const Text('audits')),
      GoRoute(path: '/five-s', builder: (_, _) => const Text('five-s')),
      GoRoute(path: '/p3', builder: (_, _) => const Text('p3')),
      GoRoute(path: '/capa', builder: (_, _) => const Text('capa')),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionControllerProvider.overrideWith(
          () => FakeSessionController(session: session),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

final noModuleProfile = UserProfile(
  id: 'viewer-1',
  username: 'viewer',
  fullname: 'Report Viewer',
  email: null,
  phone: null,
  division: null,
  company: null,
  avatarUrl: null,
  signatureUrl: null,
  roles: const ['EXECUTIVE_VIEWER'],
  permissions: const ['reports:read'],
  scopeKind: 'all',
);

void main() {
  testWidgets('admin sees four modules and opens 5S', (tester) async {
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: systemAdminProfileFixture),
    );

    expect(find.text('Audit Internal'), findsOneWidget);
    expect(find.text('5S'), findsOneWidget);
    expect(find.text('P3'), findsOneWidget);
    expect(find.text('CAPA'), findsOneWidget);

    await tester.tap(find.text('5S'));
    await tester.pumpAndSettle();
    expect(find.text('five-s'), findsOneWidget);
  });

  testWidgets('an audit-only user sees only Audit', (tester) async {
    await pumpHome(tester);

    expect(find.text('Audit Internal'), findsOneWidget);
    expect(find.text('5S'), findsNothing);
    expect(find.text('P3'), findsNothing);
    expect(find.text('CAPA'), findsNothing);
  });

  testWidgets('no module shows the empty state', (tester) async {
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: noModuleProfile),
    );

    expect(find.text('Tidak ada modul untuk peran Anda.'), findsOneWidget);
  });

  testWidgets('hub does not overflow at 3x text size', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(960, 2700);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: systemAdminProfileFixture),
    );

    expect(tester.takeException(), isNull);
  });
}
