import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/models/audit_home.dart';
import 'package:aims_mobile/data/models/home_dashboard.dart';
import 'package:aims_mobile/data/models/home_work.dart';
import 'package:aims_mobile/data/models/mobile_module.dart';
import 'package:aims_mobile/data/models/user_profile.dart';
import 'package:aims_mobile/features/audits/audit_plan_draft_store.dart';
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

class _MemoryDraftStore extends AuditPlanDraftStore {
  _MemoryDraftStore([this.value]) : super(LocalStore(Directory('.')));

  AuditPlanDraftSnapshot? value;

  @override
  Future<AuditPlanDraftSnapshot?> load() async => value;

  @override
  Future<void> save(AuditPlanDraftSnapshot snapshot) async {
    value = snapshot;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

AuditPlanDraftSnapshot draftSnapshotFixture({
  String title = 'Draft audit',
  int step = 2,
}) => AuditPlanDraftSnapshot(
  step: step,
  title: title,
  objective: '',
  auditType: 'internal',
  riskBasis: '',
  processImportance: '',
  previousResults: '',
  scopeBasis: '',
  changesAffectingQms: '',
  auditCriteria: '',
  location: '',
  findingTitle: '',
  findingDescription: '',
  programme: null,
  unit: null,
  lead: null,
  isoVersionId: null,
  plannedStart: DateTime(2026, 12, 16),
  plannedEnd: DateTime(2026, 12, 20),
  scheduleStart: DateTime(2026, 12, 16, 8),
  scheduleEnd: DateTime(2026, 12, 16, 12),
  findingDueDate: null,
  auditors: const [],
  scopes: const [],
);

AuditHomeItem auditItemFixture({
  required String id,
  required String code,
  AuditHomeBucket bucket = AuditHomeBucket.todo,
  String status = 'scheduled',
  bool overdue = false,
  bool slaRisk = false,
  bool? exception,
  String nextAction = 'Submit',
  DateTime? dueDate,
  String title = 'Audit',
}) => AuditHomeItem(
  id: id,
  code: code,
  title: title,
  status: status,
  dueDate: dueDate,
  overdue: overdue,
  slaRisk: slaRisk,
  exception: exception ?? overdue,
  nextAction: nextAction,
  bucket: bucket,
  href: '/audit/plans/$id',
);

AuditHome auditHomeFixture({
  int? todo,
  int? waiting,
  int? overdue,
  int? slaRisk,
  int? exceptions,
  List<AuditHomeItem> items = const [],
  AuditHomeProgress progress = const AuditHomeProgress(
    target: 0,
    actual: 0,
    percent: 0,
  ),
}) => AuditHome(
  summary: AuditHomeSummary(
    todo: todo ?? items.where((item) => item.bucket == AuditHomeBucket.todo).length,
    waiting: waiting ?? items.where((item) => item.bucket == AuditHomeBucket.waiting).length,
    overdue: overdue ?? items.where((item) => item.overdue).length,
    slaRisk: slaRisk ?? items.where((item) => item.slaRisk).length,
    exceptions: exceptions ?? items.where((item) => item.exception).length,
    total: items.length,
  ),
  items: items,
  progress: progress,
);

Future<void> pumpHome(
  WidgetTester tester, {
  SessionState? session,
  List<HomeModuleSnapshot> snapshots = const [],
  AuditHome? auditHome,
  Future<AuditHome> Function()? loadAuditHome,
  Object? auditHomeError,
  AuditPlanDraftStore? draftStore,
  Object? error,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/audits', builder: (_, _) => const Text('audits')),
      GoRoute(path: '/audits/new', builder: (_, _) => const Text('wizard')),
      GoRoute(
        path: '/audits/:id',
        builder: (_, _) => Scaffold(
          appBar: AppBar(title: const Text('detail')),
          body: const SizedBox(),
        ),
      ),
      GoRoute(path: '/five-s', builder: (_, _) => const Text('five-s')),
      GoRoute(path: '/p3', builder: (_, _) => const Text('p3')),
      GoRoute(path: '/capa', builder: (_, _) => const Text('capa')),
      GoRoute(path: '/capa/:id', builder: (_, _) => const Text('capa detail')),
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
        homeWorkProvider.overrideWith((ref) async => const HomeWork()),
        auditHomeProvider.overrideWith((ref) async {
          if (auditHomeError != null) {
            throw auditHomeError;
          }
          if (loadAuditHome != null) {
            return loadAuditHome();
          }
          return auditHome ?? AuditHome.empty;
        }),
        auditPlanDraftStoreProvider.overrideWith((ref) => draftStore),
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
  permissions: const ['audit_plans:read', 'audit_plans:create'],
  scopeKind: 'all',
);

final auditorProfile = UserProfile(
  id: 'member-1',
  username: 'member',
  fullname: 'Auditor',
  email: null,
  phone: null,
  division: null,
  company: null,
  avatarUrl: null,
  signatureUrl: null,
  roles: const ['AUDITOR'],
  permissions: const ['audit_plans:read'],
  scopeKind: 'all',
);

void main() {
  testWidgets('admin with permissions sees administrator shortcut card', (
    tester,
  ) async {
    await pumpHome(
      tester,
      session: SessionAuthenticated(
        profile: profileWith(
          roles: const ['SYSTEM_ADMIN'],
          permissions: const [
            'users:read',
            'organization_units:read',
            'findings:cancel',
            'reports:read',
          ],
        ),
      ),
    );

    expect(find.byKey(const Key('admin-shortcut-card')), findsOneWidget);
    expect(find.text('Mode Administrator'), findsOneWidget);
    expect(find.byKey(const Key('admin-open-entry')), findsOneWidget);
    expect(find.byKey(const Key('admin-shortcut-units')), findsOneWidget);
  });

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

  testWidgets('manager sees audit summary, filters and create action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: auditManagerProfile),
      auditHome: auditHomeFixture(
        todo: 2,
        waiting: 1,
        overdue: 1,
        slaRisk: 1,
        exceptions: 1,
        progress: const AuditHomeProgress(
          target: 4,
          actual: 2,
          percent: 50,
        ),
        items: [
          auditItemFixture(
            id: 'a1',
            code: 'AP-4',
            bucket: AuditHomeBucket.todo,
            status: 'scheduled',
            slaRisk: true,
          ),
          auditItemFixture(
            id: 'a2',
            code: 'AP-3',
            bucket: AuditHomeBucket.waiting,
            status: 'submitted',
            nextAction: 'Selesaikan',
          ),
          auditItemFixture(
            id: 'a3',
            code: 'AP-2',
            bucket: AuditHomeBucket.todo,
            status: 'in_progress',
            overdue: true,
            nextAction: 'Lanjutkan checklist',
          ),
        ],
      ),
    );
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('LANGKAH BERIKUTNYA'), findsOneWidget);
    expect(find.text('AP-2'), findsWidgets);
    expect(find.text('Tugas Saya'), findsOneWidget);
    expect(find.text('SLA Risk'), findsOneWidget);
    expect(find.text('Pengecualian'), findsOneWidget);
    expect(find.text('Target vs Aktual'), findsOneWidget);
    expect(find.text('2 dari 4 audit selesai'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('audit-tile-todo')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('audit-tile-waiting')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('audit-tile-sla')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(find.text('Rencana baru'), findsOneWidget);
    expect(find.text('AP-4'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('audit-tile-overdue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('audit-item-a3')), findsOneWidget);
    expect(find.byKey(const ValueKey('audit-item-a1')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('audit-tile-waiting')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('audit-item-a2')), findsOneWidget);
    expect(find.byKey(const ValueKey('audit-item-a3')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('audit-tile-sla')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('audit-item-a1')), findsOneWidget);
    expect(find.byKey(const ValueKey('audit-item-a2')), findsNothing);
  });

  testWidgets('auditor has no create FAB and can open all audits', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: auditorProfile),
      auditHome: auditHomeFixture(
        todo: 1,
        items: [auditItemFixture(id: 'a1', code: 'AP-1', status: 'scheduled')],
      ),
    );
    expect(find.text('Rencana baru'), findsNothing);
    expect(find.byKey(const ValueKey('audit-item-a1')), findsOneWidget);
    expect(find.text('AP-1'), findsWidgets);
    await tester.tap(find.text('Lihat semua audit'));
    await tester.pumpAndSettle();
    expect(find.text('audits'), findsOneWidget);
  });

  testWidgets('shows empty audit state', (tester) async {
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: auditorProfile),
    );

    expect(
      find.text('Belum ada audit yang perlu ditindaklanjuti.'),
      findsOneWidget,
    );
  });

  testWidgets('draft card discards the saved draft', (tester) async {
    final store = _MemoryDraftStore(draftSnapshotFixture());
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: auditorProfile),
      draftStore: store,
    );

    expect(find.byKey(const ValueKey('audit-draft-card')), findsOneWidget);
    expect(find.text('Draft Rencana Audit'), findsOneWidget);
    await tester.tap(find.text('Buang'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('audit-draft-card')), findsNothing);
    expect(await store.load(), isNull);
  });

  testWidgets('draft card resumes the wizard', (tester) async {
    final store = _MemoryDraftStore(draftSnapshotFixture(title: 'Draft QC'));
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: auditorProfile),
      draftStore: store,
    );

    expect(find.textContaining('Draft QC'), findsOneWidget);
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();
    expect(find.text('wizard'), findsOneWidget);
  });

  testWidgets('returning from audit detail refreshes home work', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var loads = 0;
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: auditorProfile),
      loadAuditHome: () async {
        loads += 1;
        return auditHomeFixture(
          items: [auditItemFixture(id: 'a1', code: 'AP-1')],
        );
      },
    );
    expect(loads, 1);

    await tester.tap(find.byKey(const ValueKey('audit-item-a1')));
    await tester.pumpAndSettle();
    expect(find.text('detail'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(loads, 2);
  });

  testWidgets('draft card stays visible when the audit API fails', (
    tester,
  ) async {
    final store = _MemoryDraftStore(draftSnapshotFixture());
    await pumpHome(
      tester,
      session: SessionAuthenticated(profile: auditorProfile),
      draftStore: store,
      auditHomeError: const AppFailure(message: 'Server sibuk.'),
    );

    expect(find.byKey(const ValueKey('audit-draft-card')), findsOneWidget);
    expect(find.text('Tidak dapat memuat pekerjaan audit.'), findsOneWidget);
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
