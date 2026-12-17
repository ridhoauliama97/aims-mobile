import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/data/models/audit_summary.dart';
import 'package:aims_mobile/features/audits/audit_dashboard_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _app({required Future<AuditSummary> Function() summary}) {
  return ProviderScope(
    overrides: [
      currentUserProfileProvider.overrideWithValue(
        profileWith(
          roles: const ['AUDIT_MANAGER'],
          permissions: const ['audit_plans:read'],
        ),
      ),
      auditDashboardProvider.overrideWith((ref) => summary()),
      usersProvider.overrideWith((ref) async => const {'u1': 'Auditor Satu'}),
      organizationUnitsProvider.overrideWith(
        (ref) async => const {'unit-a': 'Produksi A'},
      ),
    ],
    child: const MaterialApp(home: AuditDashboardScreen()),
  );
}

AuditPlanSummary _plan(
  String id, {
  required String status,
  String? lead,
  String? unit,
  DateTime? start,
  DateTime? end,
}) => AuditPlanSummary(
  id: id,
  planNo: 'AP-$id',
  title: 'Audit $id',
  status: status,
  plannedStart: start,
  plannedEnd: end,
  organizationUnitId: unit,
  leadAuditorUserId: lead,
);

void main() {
  testWidgets('renders audit summary metrics, load, coverage, lists', (
    tester,
  ) async {
    _useTallView(tester);
    final summary = AuditSummary.fromPlans(
      [
        _plan(
          '1',
          status: 'in_progress',
          lead: 'u1',
          unit: 'unit-a',
          end: DateTime(2020, 1, 1),
        ),
        _plan(
          '2',
          status: 'scheduled',
          lead: 'u1',
          unit: 'unit-a',
          start: DateTime(2020, 1, 2),
          end: DateTime(2030, 1, 1),
        ),
        _plan('3', status: 'completed'),
      ],
      now: DateTime(2026, 12, 17),
    );
    await tester.pumpWidget(_app(summary: () async => summary));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Audit'), findsOneWidget);
    expect(find.text('Total rencana'), findsOneWidget);
    expect(find.text('33%'), findsOneWidget);
    expect(find.text('Auditor Satu'), findsOneWidget);
    expect(find.text('2 audit aktif'), findsOneWidget);
    expect(find.text('Produksi A'), findsOneWidget);
    expect(find.text('Rencana terlambat'), findsOneWidget);
    expect(find.textContaining('AP-1'), findsOneWidget);
    expect(find.text('Jadwal 30 hari ke depan'), findsOneWidget);
  });

  testWidgets('shows error and retry', (tester) async {
    _useTallView(tester);
    await tester.pumpWidget(
      _app(
        summary: () async =>
            throw const AppFailure(message: 'Tidak dapat memuat audit.'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tidak dapat memuat audit.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
