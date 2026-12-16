import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/app/providers.dart';
import 'package:aims_mobile/app/router.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/models/audit_home.dart';
import 'package:aims_mobile/data/models/home_dashboard.dart';
import 'package:aims_mobile/data/models/home_work.dart';
import 'package:aims_mobile/features/audits/audit_list_controller.dart';
import 'package:aims_mobile/features/five_s/five_s_list_controller.dart';
import 'package:aims_mobile/features/home/home_providers.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';
import '../support/fixtures.dart';

class _MutableSessionController extends SessionController {
  _MutableSessionController(this.start);

  final SessionState start;

  @override
  SessionState build() => start;

  void authenticate() => state = SessionAuthenticated(profile: profileFixture);
}

class _FakeAuditListController extends AuditListController {
  @override
  Future<AuditListState> build() async =>
      const AuditListState(plans: [], total: 0, page: 1);

  @override
  Future<void> refresh({bool silent = false}) async {}

  @override
  Future<void> loadMore() async {}
}

class _FakeFiveSListController extends FiveSListController {
  @override
  Future<FiveSListState> build() async =>
      const FiveSListState(schedules: [], total: 0, page: 1);

  @override
  Future<void> refresh({bool silent = false}) async {}

  @override
  Future<void> loadMore() async {}
}

ProviderContainer _container({
  SessionState? session,
  List<HomeModuleSnapshot> snapshots = const [],
  Object? homeError,
}) {
  return ProviderContainer(
    overrides: [
      sessionControllerProvider.overrideWith(
        () => FakeSessionController(session: session),
      ),
      auditListControllerProvider.overrideWith(_FakeAuditListController.new),
      fiveSListControllerProvider.overrideWith(_FakeFiveSListController.new),
      fiveSAreasProvider.overrideWith((ref) async => const []),
      syncControllerProvider.overrideWith(FakeSyncController.new),
      homeDashboardProvider.overrideWith((ref) async {
        if (homeError != null) {
          throw homeError;
        }
        return snapshots;
      }),
      homeWorkProvider.overrideWith((ref) async => const HomeWork()),
      auditHomeProvider.overrideWith((ref) async => AuditHome.empty),
      auditPlanDraftProvider.overrideWith((ref) async => null),
    ],
  );
}

Future<void> _pump(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: container.read(routerProvider)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an audit-only user lands on Beranda Audit Home', (
    tester,
  ) async {
    final container = _container();
    addTearDown(container.dispose);

    await _pump(tester, container);

    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Beranda')),
      findsOneWidget,
    );
    expect(
      find.text('Belum ada audit yang perlu ditindaklanjuti.'),
      findsOneWidget,
    );
    expect(find.text('Status pekerjaan'), findsNothing);
    expect(find.text('Audit Saya'), findsNothing);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });

  testWidgets('a multi-module admin opens the full audit list', (
    tester,
  ) async {
    final container = _container(
      session: SessionAuthenticated(profile: systemAdminProfileFixture),
      homeError: const AppFailure(message: 'Server sibuk.'),
    );
    addTearDown(container.dispose);

    await _pump(tester, container);
    container.read(routerProvider).go('/audits');
    await tester.pumpAndSettle();

    expect(find.text('Semua Audit'), findsOneWidget);
    expect(find.text('Server sibuk.'), findsNothing);
  });

  testWidgets('single-module audit user opens Beranda as Audit Home', (
    tester,
  ) async {
    final container = _container();
    addTearDown(container.dispose);
    await _pump(tester, container);
    container.read(routerProvider).go('/home');
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Beranda')),
      findsOneWidget,
    );
    expect(
      find.text('Belum ada audit yang perlu ditindaklanjuti.'),
      findsOneWidget,
    );
    expect(find.text('Audit Saya'), findsNothing);
  });

  testWidgets('single-module 5S user lands on Beranda with the 5S module', (
    tester,
  ) async {
    final profile = profileWith(
      roles: const ['FIVE_S_COORDINATOR'],
      permissions: const ['five_s_schedules:read'],
    );
    final container = _container(
      session: SessionAuthenticated(profile: profile),
    );
    addTearDown(container.dispose);
    await _pump(tester, container);
    container.read(routerProvider).go('/home');
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Beranda')),
      findsOneWidget,
    );
    expect(find.text('5S'), findsWidgets);
    expect(find.text('Audit Internal'), findsNothing);
  });

  testWidgets('a single-module audit user lands on Beranda right after login', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final session = _MutableSessionController(const SessionUnauthenticated());
    final container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWith(() => session),
        auditListControllerProvider.overrideWith(_FakeAuditListController.new),
        fiveSListControllerProvider.overrideWith(_FakeFiveSListController.new),
        fiveSAreasProvider.overrideWith((ref) async => const []),
        syncControllerProvider.overrideWith(FakeSyncController.new),
        homeDashboardProvider.overrideWith((ref) async => const []),
        homeWorkProvider.overrideWith((ref) async => const HomeWork()),
        auditHomeProvider.overrideWith((ref) async => AuditHome.empty),
        auditPlanDraftProvider.overrideWith((ref) async => null),
        brandingProvider.overrideWith((ref) async => brandingFixture),
        brandingLogoProvider.overrideWith((ref) async => null),
      ],
    );
    addTearDown(container.dispose);

    await _pump(tester, container);
    session.authenticate();
    await tester.pumpAndSettle();

    expect(
      find.text('Belum ada audit yang perlu ditindaklanjuti.'),
      findsOneWidget,
    );
    expect(find.text('Audit Saya'), findsNothing);
  });
}
