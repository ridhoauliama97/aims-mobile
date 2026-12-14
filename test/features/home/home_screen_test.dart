import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/models/home_dashboard.dart';
import 'package:aims_mobile/data/models/mobile_module.dart';
import 'package:aims_mobile/data/models/user_profile.dart';
import 'package:aims_mobile/features/home/home_providers.dart';
import 'package:aims_mobile/features/home/home_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/tutorial_host.dart';
import '../../support/fixtures.dart';

Future<void> pumpHome(
  WidgetTester tester, {
  SessionState? session,
  List<HomeModuleSnapshot> snapshots = const [],
  Object? error,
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
        homeDashboardProvider.overrideWith((ref) async {
          if (error != null) {
            throw error;
          }
          return snapshots;
        }),
      ],
      child: TutorialHost(child: MaterialApp.router(routerConfig: router)),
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

final auditAndFiveSProfile = UserProfile(
  id: 'union-1',
  username: 'union',
  fullname: 'Auditor 5S',
  email: null,
  phone: null,
  division: null,
  company: null,
  avatarUrl: null,
  signatureUrl: null,
  roles: const ['AUDITOR', 'FIVE_S_COORDINATOR'],
  permissions: const ['audit_plans:read', 'five_s_schedules:read'],
  scopeKind: 'division',
);

final auditManagerProfile = UserProfile(
  id: 'manager-1',
  username: 'manager',
  fullname: 'Audit Manager',
  email: null,
  phone: null,
  division: null,
  company: null,
  avatarUrl: null,
  signatureUrl: null,
  roles: const ['AUDIT_MANAGER'],
  permissions: const ['audit_plans:read'],
  scopeKind: 'all',
);

void main() {
  testWidgets('admin sees the header and four modules, and opens 5S', (
    tester,
  ) async {
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: systemAdminProfileFixture),
      snapshots: [
        homeSnapshotFixture(
          module: MobileModule.audit,
          tasks: [homeTaskFixture(module: MobileModule.audit)],
        ),
      ],
    );

    expect(find.text('Status pekerjaan'), findsOneWidget);
    expect(find.text('Pilih modul kerja lapangan'), findsOneWidget);
    expect(find.text('Audit Internal'), findsWidgets);
    expect(find.text('5S'), findsOneWidget);
    expect(find.text('P3'), findsOneWidget);
    expect(find.text('CAPA'), findsOneWidget);

    await tester.tap(find.text('5S'));
    await tester.pumpAndSettle();
    expect(find.text('five-s'), findsOneWidget);
  });

  testWidgets('a role union sees only its two modules', (tester) async {
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: auditAndFiveSProfile),
    );

    expect(find.text('Audit Internal'), findsOneWidget);
    expect(find.text('5S'), findsOneWidget);
    expect(find.text('P3'), findsNothing);
    expect(find.text('CAPA'), findsNothing);
  });

  testWidgets('no module shows the empty state without the header', (
    tester,
  ) async {
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: noModuleProfile),
      error: const AppFailure(message: 'should not run'),
    );

    expect(find.text('Tidak ada modul untuk peran Anda.'), findsOneWidget);
    expect(find.text('Status pekerjaan'), findsNothing);
    expect(find.text('should not run'), findsNothing);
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
      snapshots: [
        homeSnapshotFixture(
          module: MobileModule.audit,
          tasks: [homeTaskFixture(module: MobileModule.audit)],
        ),
      ],
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('manager sees the pending verification badge', (tester) async {
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: auditManagerProfile),
      snapshots: [
        homeSnapshotFixture(
          module: MobileModule.audit,
          tasks: [
            homeTaskFixture(module: MobileModule.audit, status: 'submitted'),
            homeTaskFixture(
              module: MobileModule.audit,
              id: 't2',
              code: 'T-2',
              status: 'completed',
            ),
          ],
        ),
      ],
    );

    final badge = find.byKey(const ValueKey('module-badge-Audit Internal'));
    expect(badge, findsOneWidget);
    expect(
      find.descendant(of: badge, matching: find.text('1')),
      findsOneWidget,
    );
  });

  testWidgets('an auditor does not see the manager badge', (tester) async {
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: auditAndFiveSProfile),
      snapshots: [
        homeSnapshotFixture(
          module: MobileModule.audit,
          tasks: [
            homeTaskFixture(module: MobileModule.audit, status: 'submitted'),
          ],
        ),
      ],
    );

    expect(
      find.byKey(const ValueKey('module-badge-Audit Internal')),
      findsNothing,
    );
  });
}
