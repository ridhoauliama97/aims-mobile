import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/data/models/module_dashboard.dart';
import 'package:aims_mobile/data/models/p3_report.dart';
import 'package:aims_mobile/data/models/p3_schedule.dart';
import 'package:aims_mobile/features/p3/p3_report_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _app({
  required P3Dashboard dashboard,
  required List<P3ScheduleSummary> schedules,
  required List<Finding> findings,
  required List<P3RepeatGap> repeats,
}) {
  return ProviderScope(
    overrides: [
      currentUserProfileProvider.overrideWithValue(
        profileWith(permissions: const ['p3_dashboard:read']),
      ),
      p3DashboardProvider.overrideWith((ref, year) async => dashboard),
      p3ReportSchedulesProvider.overrideWith((ref) async => schedules),
      p3GapFindingsProvider.overrideWith((ref) async => findings),
      p3RepeatGapsProvider.overrideWith((ref) async => repeats),
      p3EmployeesProvider.overrideWith(
        (ref) async => const {'e1': 'Budi'},
      ),
    ],
    child: const MaterialApp(home: P3ReportScreen()),
  );
}

void main() {
  testWidgets('renders P3 report, privacy notice, schedules, findings, repeat', (
    tester,
  ) async {
    _tall(tester);
    final dashboard = P3Dashboard(
      periodStart: '2026-01-01',
      periodEnd: '2026-12-31',
      schedulesByStatus: const {'scheduled': 1, 'completed': 1},
      completedAssessments: 1,
      averageTotalScore: 3.5,
      averageDomainScores: const {'PENGAJARAN': 3.0, 'PENGAWASAN': null},
      leaders: const [],
      topLeaders: const [
        P3LeaderScore(
          leaderEmployeeId: 'e1',
          assessments: null,
          averageTotalScore: 3.5,
        ),
      ],
      leaderMonitoring: const P3LeaderMonitoring(
        requiredCount: 1,
        submittedCount: 1,
        notSubmittedCount: 0,
        leaders: [],
      ),
      hrdReview: const P3HrdReview(pending: 0, reviewed: 1),
      gapFindings: const GapFindingsSummary(total: 1, open: 1, closed: 0),
      problems: const P3ProblemSummary(registered: 1, findingRaised: 0),
      coaching: const P3CoachingSummary(
        records: 2,
        openFollowups: 1,
        doneFollowups: 1,
      ),
    );
    final schedules = [
      P3ScheduleSummary(
        id: 's1',
        title: 'Jadwal Pemimpin',
        status: 'scheduled',
        leaderEmployeeId: 'e1',
        assessorUserId: null,
        scheduledStart: DateTime.now().subtract(const Duration(days: 10)),
        organizationUnitId: null,
        templateVersionId: null,
      ),
    ];
    final findings = [
      Finding(
        id: 'f1',
        findingNo: 'FND-P3',
        status: 'open',
        title: 'Gap P3',
        sourceModule: 'p3',
      ),
    ];
    final repeats = [
      const P3RepeatGap(key: '1.1', description: 'Gap berulang', assessmentCount: 2),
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

    expect(find.text('Laporan P3'), findsOneWidget);
    expect(find.textContaining('Data skor pemimpin bersifat terbatas'), findsOneWidget);
    expect(find.text('Tren vs tahun lalu'), findsNothing);
    expect(find.textContaining('jadwal LSW terlewat'), findsOneWidget);
    expect(find.textContaining('Jadwal Pemimpin'), findsOneWidget);
    expect(find.textContaining('FND-P3'), findsOneWidget);
    expect(find.textContaining('2 penilaian'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
  });

  testWidgets('denies access without P3 dashboard permission', (tester) async {
    _tall(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const []),
          ),
        ],
        child: const MaterialApp(home: P3ReportScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Akun Anda belum memiliki akses laporan P3.'), findsOneWidget);
  });
}
