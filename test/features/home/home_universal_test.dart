import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/app/theme.dart';
import 'package:aims_mobile/core/storage/user_storage.dart';
import 'package:aims_mobile/data/models/audit_home.dart';
import 'package:aims_mobile/data/models/home_work.dart';
import 'package:aims_mobile/features/home/home_personal.dart';
import 'package:aims_mobile/features/home/home_providers.dart';
import 'package:aims_mobile/features/home/widgets/home_universal.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

const _work = HomeWork(
  summary: HomeWorkSummary(
    myTasks: 2,
    overdue: 1,
    slaRisk: 1,
    myApprovals: 1,
    exceptions: 1,
  ),
  tasks: [
    HomeWorkTask(
      type: 'corrective_action',
      id: 'c1',
      code: 'CAPA-2026-0001',
      title: 'Perbaiki log shift',
      status: 'implementation',
      module: 'CAPA',
      overdue: true,
      slaRisk: false,
      nextAction: 'Lengkapi bukti',
    ),
  ],
  approvals: HomeApprovals(
    total: 1,
    items: [
      HomeApprovalItem(
        type: 'finding',
        id: 'f1',
        code: 'FND-2026-0001',
        title: 'Temuan audit',
        href: '/findings/f1',
        requesterName: 'Auditor',
      ),
    ],
  ),
  exceptions: HomeExceptions(
    total: 1,
    categories: [
      HomeExceptionCategory(
        key: 'overdue_capa',
        label: 'CAPA terlambat',
        count: 1,
        items: [
          HomeExceptionItem(
            id: 'c1',
            code: 'CAPA-2026-0001',
            title: 'Perbaiki log shift',
            href: '/corrective-actions/c1',
          ),
        ],
      ),
    ],
  ),
  targets: [
    HomeTargetActual(
      id: 'k1',
      kpiCode: 'KPI-01',
      kpiName: 'Ketepatan waktu',
      target: 100,
      actual: 90,
      achievement: 90,
      rag: 'amber',
    ),
  ],
  audit: AuditHome(
    summary: AuditHomeSummary(todo: 1, waiting: 0, overdue: 0, total: 1),
    items: [],
    progress: AuditHomeProgress(target: 4, actual: 2, percent: 50),
  ),
);

void main() {
  test('personal home data persists per user', () async {
    final dir = Directory.systemTemp.createTempSync('aims-home-personal');
    addTearDown(() => dir.deleteSync(recursive: true));
    final container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWith(
          () => FakeSessionController(
            session: SessionAuthenticated(profile: profileWith(id: 'u1')),
          ),
        ),
        userStorageProvider.overrideWithValue(UserStorage(dir)),
      ],
    );
    addTearDown(container.dispose);

    await container.read(homePersonalProvider.future);
    final notifier = container.read(homePersonalProvider.notifier);
    await notifier.recordRecent('AP-1', '/audits/a1');
    await notifier.recordRecent('AP-1 baru', '/audits/a1');
    await notifier.togglePin('AP-1 baru', '/audits/a1');
    await notifier.addNote('Tindak lanjuti besok');

    final json = await UserStorage(
      dir,
    ).forUser('u1').readJson('home/personal.json');
    expect(json?['recent'], hasLength(1));
    expect((json?['pinned'] as List).single['route'], '/audits/a1');
    expect(json?['notes'], ['Tindak lanjuti besok']);
  });

  testWidgets('shows PRD home components and saves quick capture', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(
            () => FakeSessionController(
              session: SessionAuthenticated(
                profile: profileWith(
                  roles: const ['AUDIT_MANAGER'],
                  permissions: const ['audit_plans:read'],
                ),
              ),
            ),
          ),
          homeWorkProvider.overrideWith((ref) async => _work),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: HomeUniversalSections(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Persetujuan Saya'), findsOneWidget);
    expect(find.text('Target vs Aktual'), findsOneWidget);
    expect(find.text('Kasus Saya'), findsOneWidget);
    expect(find.text('Terbaru & Disematkan'), findsOneWidget);
    expect(find.text('Quick Capture'), findsOneWidget);
    expect(find.text('Bantuan & Manual'), findsOneWidget);
    expect(find.textContaining('FND-2026-0001'), findsOneWidget);
    expect(find.textContaining('CAPA-2026-0001'), findsOneWidget);
    expect(find.textContaining('2 dari 4 audit selesai'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('home-quick-capture-input')),
      'Cek line 2',
    );
    await tester.ensureVisible(
      find.byKey(const Key('home-quick-capture-add')),
    );
    await tester.tap(find.byKey(const Key('home-quick-capture-add')));
    await tester.pumpAndSettle();
    expect(find.text('Cek line 2'), findsOneWidget);

    await tester.ensureVisible(find.text('Buka Bantuan'));
    await tester.tap(find.text('Buka Bantuan'));
    await tester.pumpAndSettle();
    expect(find.text('Internal Audit User Manual'), findsOneWidget);
  });
}
