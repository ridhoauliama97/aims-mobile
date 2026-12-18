import 'package:aims_mobile/app/app_shell.dart';
import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/models/audit_home.dart';
import 'package:aims_mobile/data/models/home_work.dart';
import 'package:aims_mobile/data/models/mobile_module.dart';
import 'package:aims_mobile/features/home/home_providers.dart';
import 'package:aims_mobile/features/home/home_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  Future<int Function()> pumpShell(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var loads = 0;
    var completed = true;
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(shell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
                GoRoute(
                  path: '/audits',
                  builder: (context, _) => Scaffold(
                    appBar: AppBar(title: const Text('Audits')),
                    body: Center(
                      child: FilledButton(
                        key: const Key('finish-audit'),
                        onPressed: () => completed = false,
                        child: const Text('Selesai'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/reports',
                  builder: (_, _) => const Text('laporan'),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (_, _) => const Text('profil'),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(
            () => FakeSessionController(
              session: SessionAuthenticated(profile: systemAdminProfileFixture),
            ),
          ),
          notificationApiProvider.overrideWithValue(FakeNotificationApi()),
          homeDashboardProvider.overrideWith((ref) async {
            loads += 1;
            return [
              homeSnapshotFixture(
                module: MobileModule.audit,
                tasks: [
                  homeTaskFixture(
                    module: MobileModule.audit,
                    status: completed ? 'completed' : 'closed',
                  ),
                ],
              ),
            ];
          }),
          homeWorkProvider.overrideWith((ref) async => const HomeWork()),
          auditHomeProvider.overrideWith((ref) async => AuditHome.empty),
          auditPlanDraftStoreProvider.overrideWithValue(null),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return () => loads;
  }

  testWidgets('badge refreshes after returning from module via back', (
    tester,
  ) async {
    final loads = await pumpShell(tester);
    expect(loads(), 1);
    expect(
      find.byKey(const ValueKey('module-badge-Audit Internal')),
      findsOneWidget,
    );
    await tester.tap(find.text('Audit Internal').last);
    await tester.pumpAndSettle();
    expect(find.text('Audits'), findsOneWidget);
    await tester.tap(find.byKey(const Key('finish-audit')));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(loads(), 2);
    expect(
      find.byKey(const ValueKey('module-badge-Audit Internal')),
      findsNothing,
    );
  });

  testWidgets('badge refreshes after returning via bottom nav Beranda', (
    tester,
  ) async {
    final loads = await pumpShell(tester);
    await tester.tap(find.text('Audit Internal').last);
    await tester.pumpAndSettle();
    expect(find.text('Audits'), findsOneWidget);
    await tester.tap(find.byKey(const Key('finish-audit')));
    await tester.pump();
    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();

    expect(loads(), 2);
    expect(
      find.byKey(const ValueKey('module-badge-Audit Internal')),
      findsNothing,
    );
  });
}
