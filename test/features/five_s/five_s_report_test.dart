import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/data/models/five_s_report.dart';
import 'package:aims_mobile/data/models/five_s_schedule.dart';
import 'package:aims_mobile/data/models/module_dashboard.dart';
import 'package:aims_mobile/features/five_s/five_s_report_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _app({
  required FiveSDashboard dashboard,
  required List<FiveSScheduleSummary> schedules,
  required List<Finding> findings,
  required List<FiveSRepeatIssue> repeats,
}) {
  return ProviderScope(
    overrides: [
      currentUserProfileProvider.overrideWithValue(
        profileWith(permissions: const ['five_s_dashboard:read']),
      ),
      fiveSDashboardProvider.overrideWith((ref, year) async => dashboard),
      fiveSReportSchedulesProvider.overrideWith((ref) async => schedules),
      fiveSGapFindingsProvider.overrideWith((ref) async => findings),
      fiveSRepeatIssuesProvider.overrideWith((ref) async => repeats),
      fiveSAreasProvider.overrideWith(
        (ref) async => const [
          FiveSArea(id: 'a1', areaCode: 'AREA-A', areaName: 'Produksi A'),
        ],
      ),
    ],
    child: const MaterialApp(home: FiveSReportScreen()),
  );
}

void main() {
  testWidgets('renders 5S report metrics, schedules, findings, repeat issues', (
    tester,
  ) async {
    _tall(tester);
    final dashboard = FiveSDashboard(
      periodStart: '2026-01-01',
      periodEnd: '2026-12-31',
      schedulesByStatus: const {'completed': 1, 'in_progress': 1},
      completedAssessments: 1,
      averageTotalScore: 3.0,
      averageDomainScores: const {'SORT': 3.0, 'SHINE': null},
      gapFindings: const GapFindingsSummary(total: 1, open: 1, closed: 0),
      ranking: const [],
      upcomingSchedules: const [],
    );
    final schedules = [
      FiveSScheduleSummary(
        id: 's1',
        title: 'Patroli Pagi',
        status: 'completed',
        scheduledStart: DateTime(2026, 12, 10),
        fiveSAreaId: 'a1',
        organizationUnitId: null,
        assessorUserId: null,
      ),
    ];
    final findings = [
      Finding(
        id: 'f1',
        findingNo: 'FND-1',
        status: 'open',
        title: 'Area kotor',
        dueDate: DateTime(2020, 1, 1),
        sourceModule: '5s',
      ),
    ];
    final repeats = [
      const FiveSRepeatIssue(
        key: '1.1',
        description: 'Area kotor',
        assessmentCount: 2,
      ),
    ];

    await tester.pumpWidget(
      _app(
        dashboard: dashboard,
        schedules: schedules,
        findings: findings,
        repeats: repeats,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Laporan 5S'), findsOneWidget);
    expect(find.text('Status jadwal & penilaian'), findsOneWidget);
    expect(find.text('Ranking area'), findsOneWidget);
    expect(find.text('Patroli Pagi'), findsOneWidget);
    expect(find.text('Temuan gap & improvement 5S'), findsOneWidget);
    expect(find.textContaining('FND-1'), findsOneWidget);
    expect(find.textContaining('Jatuh tempo 1 Jan 2020'), findsOneWidget);
    expect(find.text('Repeat issue 5S'), findsOneWidget);
    expect(find.textContaining('2 penilaian'), findsOneWidget);
  });

  testWidgets('shows empty states', (tester) async {
    _tall(tester);
    final dashboard = FiveSDashboard(
      periodStart: '2026-01-01',
      periodEnd: '2026-12-31',
      schedulesByStatus: const {},
      completedAssessments: 0,
      averageTotalScore: null,
      averageDomainScores: const {},
      gapFindings: const GapFindingsSummary(total: 0, open: 0, closed: 0),
      ranking: const [],
      upcomingSchedules: const [],
    );
    await tester.pumpWidget(
      _app(
        dashboard: dashboard,
        schedules: const [],
        findings: const [],
        repeats: const [],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada jadwal 5S pada tahun ini.'), findsOneWidget);
    expect(find.text('Tidak ada temuan 5S terbuka.'), findsOneWidget);
    expect(
      find.text(
        'Belum ada kriteria gap yang berulang di minimal 2 penilaian.',
      ),
      findsOneWidget,
    );
  });
}
