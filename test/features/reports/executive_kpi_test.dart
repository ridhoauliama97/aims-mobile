import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/data/models/audit_summary.dart';
import 'package:aims_mobile/data/models/executive_summary.dart';
import 'package:aims_mobile/features/audits/audit_dashboard_screen.dart';
import 'package:aims_mobile/features/reports/executive_dashboard_screen.dart';
import 'package:aims_mobile/features/reports/kpi_ratio_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

ExecutiveSummary _executive() => const ExecutiveSummary(
  periodStart: '2026-01-01',
  periodEnd: '2026-12-31',
  findings: {'open': 1, 'closed': 1},
  correctiveActions: {'open': 1, 'closed': 3, 'cancelled': 2},
  audits: {'scheduled': 4, 'completed': 2},
  fiveS: {'gap_evaluated': 1},
  kaizen: {},
  p3: {'completed': 1},
  compliance: {},
  documents: {'published': 1},
  trainingAssignments: {},
  certifications: {},
  kpiReviewStatus: {'approved': 35},
  openAlerts: 2,
  risksByStatus: {'open': 1},
  overdueTreatments: 3,
  managementReviews: {'completed': 1},
  overdueActions: 1,
);

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('renders executive dashboard metrics and sections', (
    tester,
  ) async {
    _tall(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const ['reports:read']),
          ),
          executiveSummaryProvider.overrideWith(
            (ref, year) async => _executive(),
          ),
        ],
        child: const MaterialApp(home: ExecutiveDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Eksekutif'), findsOneWidget);
    expect(find.text('Temuan terbuka'), findsOneWidget);
    expect(find.text('CAPA terbuka'), findsOneWidget);
    expect(find.text('Temuan (NCR)'), findsOneWidget);
    expect(find.text('KPI (status review)'), findsOneWidget);
    expect(find.textContaining('Alert terbuka: 2'), findsOneWidget);
    expect(find.byKey(const Key('executive-export-pdf')), findsOneWidget);
  });

  testWidgets('renders KPI ratio with audit completion and executive counts', (
    tester,
  ) async {
    _tall(tester);
    final auditSummary = AuditSummary.fromPlans(
      [
        AuditPlanSummary(
          id: 'p1',
          planNo: 'AP-1',
          title: 'Audit 1',
          status: 'completed',
          plannedStart: null,
          plannedEnd: null,
          organizationUnitId: null,
          leadAuditorUserId: null,
        ),
        AuditPlanSummary(
          id: 'p2',
          planNo: 'AP-2',
          title: 'Audit 2',
          status: 'in_progress',
          plannedStart: null,
          plannedEnd: null,
          organizationUnitId: null,
          leadAuditorUserId: null,
        ),
      ],
      now: DateTime(2026, 12, 17),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              permissions: const ['reports:read', 'audit_plans:read'],
            ),
          ),
          executiveSummaryProvider.overrideWith(
            (ref, year) async => _executive(),
          ),
          auditDashboardProvider.overrideWith((ref) async => auditSummary),
        ],
        child: const MaterialApp(home: KpiRatioScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KPI & Rasio'), findsOneWidget);
    expect(find.text('Penyelesaian audit'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.textContaining('1 selesai/ditutup dari 2 rencana'), findsOneWidget);
    expect(find.text('Hasil KPI'), findsWidgets);
    expect(find.text('35'), findsWidgets);
    expect(find.text('Rasio lintas modul (ringkasan eksekutif)'), findsOneWidget);
  });
}
