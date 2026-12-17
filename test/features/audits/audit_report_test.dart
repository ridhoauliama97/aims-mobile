import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/data/models/audit_summary.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/data/models/lookup_option.dart';
import 'package:aims_mobile/features/audits/audit_dashboard_screen.dart';
import 'package:aims_mobile/features/audits/audit_report_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('renders audit report, universe coverage, plans, findings', (
    tester,
  ) async {
    _tall(tester);
    final summary = AuditSummary.fromPlans(
      [
        AuditPlanSummary(
          id: 'p1',
          planNo: 'AP-1',
          title: 'Audit Produksi',
          status: 'in_progress',
          plannedStart: DateTime(2026, 12, 1),
          plannedEnd: DateTime(2026, 12, 10),
          organizationUnitId: 'u1',
          leadAuditorUserId: 'user1',
        ),
      ],
      now: DateTime(2026, 12, 17),
    );
    final findings = [
      const Finding(
        id: 'f1',
        findingNo: 'FND-1',
        status: 'open',
        title: 'Temuan audit',
        sourceModule: 'audit',
      ),
      const Finding(
        id: 'f2',
        findingNo: 'FND-2',
        status: 'closed',
        title: 'Temuan lain',
        sourceModule: '5s',
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              roles: const ['AUDIT_MANAGER'],
              permissions: const ['audit_plans:read'],
            ),
          ),
          auditDashboardProvider.overrideWith((ref) async => summary),
          auditFindingsProvider.overrideWith(
            (ref) async =>
                findings.where((f) => f.sourceModule == 'audit').toList(),
          ),
          businessProcessesProvider.overrideWith(
            (ref) async => const [
              LookupOption(
                id: 'bp1',
                label: 'BP-01 — Proses Produksi',
                raw: {},
              ),
            ],
          ),
          organizationUnitsProvider.overrideWith(
            (ref) async => const {'u1': 'Produksi A'},
          ),
        ],
        child: const MaterialApp(home: AuditReportScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Laporan Audit'), findsOneWidget);
    expect(find.text('Cakupan entitas audit (universe)'), findsOneWidget);
    expect(find.text('Produksi A'), findsOneWidget);
    expect(find.text('1 rencana aktif'), findsOneWidget);
    expect(find.text('BP-01 — Proses Produksi'), findsOneWidget);
    expect(find.textContaining('AP-1'), findsOneWidget);
    expect(find.textContaining('FND-1'), findsOneWidget);
    expect(find.textContaining('FND-2'), findsNothing);
    expect(find.text('Temuan audit terbuka'), findsOneWidget);
  });

  testWidgets('denies access without audit plan permission', (tester) async {
    _tall(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const []),
          ),
        ],
        child: const MaterialApp(home: AuditReportScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Akun Anda belum memiliki akses laporan audit.'),
      findsOneWidget,
    );
  });
}
