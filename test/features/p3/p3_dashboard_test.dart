import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/models/module_dashboard.dart';
import 'package:aims_mobile/features/p3/p3_dashboard_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

Widget _app({
  required Future<P3Dashboard> Function() dashboard,
  List<String> permissions = const ['p3_dashboard:read'],
}) {
  return ProviderScope(
    overrides: [
      currentUserProfileProvider.overrideWithValue(
        profileWith(permissions: permissions),
      ),
      p3DashboardProvider.overrideWith((ref, year) => dashboard()),
      p3EmployeesProvider.overrideWith(
        (ref) async => const {'e1': 'Budi', 'e2': 'Sari'},
      ),
    ],
    child: const MaterialApp(home: P3DashboardScreen()),
  );
}

P3Dashboard _fixture() => P3Dashboard(
  periodStart: '2026-01-01',
  periodEnd: '2026-12-31',
  schedulesByStatus: const {'submitted': 1, 'completed': 2},
  completedAssessments: 2,
  averageTotalScore: 3.5,
  averageDomainScores: const {
    'PENGAJARAN': 3.0,
    'PENGAWASAN': null,
    'PENGONTROLAN': 4.0,
  },
  leaders: const [],
  topLeaders: const [
    P3LeaderScore(
      leaderEmployeeId: 'e1',
      assessments: null,
      averageTotalScore: 4.5,
    ),
  ],
  leaderMonitoring: const P3LeaderMonitoring(
    requiredCount: 2,
    submittedCount: 1,
    notSubmittedCount: 1,
    leaders: [
      P3MonitoredLeader(
        leaderEmployeeId: 'e1',
        submitted: true,
        averageTotalScore: 4.5,
      ),
      P3MonitoredLeader(
        leaderEmployeeId: 'e2',
        submitted: false,
        averageTotalScore: null,
      ),
    ],
  ),
  hrdReview: const P3HrdReview(pending: 1, reviewed: 1),
  gapFindings: const GapFindingsSummary(total: 2, open: 1, closed: 1),
  problems: const P3ProblemSummary(registered: 2, findingRaised: 1),
  coaching: const P3CoachingSummary(
    records: 3,
    openFollowups: 1,
    doneFollowups: 2,
  ),
);

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('renders P3 dashboard metrics, leaders, and summaries', (
    tester,
  ) async {
    _useTallView(tester);
    await tester.pumpWidget(_app(dashboard: () async => _fixture()));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard P3'), findsOneWidget);
    expect(find.text('Periode 2026-01-01 – 2026-12-31'), findsOneWidget);
    expect(find.text('Tren vs tahun lalu'), findsOneWidget);
    expect(find.text('3.5'), findsOneWidget);
    expect(find.text('Pengajaran'), findsOneWidget);
    expect(find.text('Pengawasan'), findsOneWidget);
    expect(find.text('Pengontrolan'), findsOneWidget);
    expect(find.text('Budi'), findsNWidgets(2));
    expect(find.text('Sari'), findsOneWidget);
    expect(find.text('Sudah submit'), findsNWidgets(2));
    expect(find.text('Belum submit'), findsNWidgets(2));
    expect(find.text('—'), findsNWidgets(2));
    expect(find.text('Menunggu verifikasi'), findsOneWidget);
    expect(find.text('Selesai'), findsNWidgets(2));
    expect(find.text('Registrasi masalah'), findsOneWidget);
    expect(find.text('Catatan coaching'), findsOneWidget);
    expect(find.text('Follow-up selesai'), findsOneWidget);
  });

  testWidgets('shows friendly empty states and error retry', (tester) async {
    _useTallView(tester);
    await tester.pumpWidget(
      _app(
        dashboard: () async => P3Dashboard(
          periodStart: '2026-01-01',
          periodEnd: '2026-12-31',
          schedulesByStatus: const {},
          completedAssessments: 0,
          averageTotalScore: null,
          averageDomainScores: const {},
          leaders: const [],
          topLeaders: const [],
          leaderMonitoring: const P3LeaderMonitoring(
            requiredCount: 0,
            submittedCount: 0,
            notSubmittedCount: 0,
            leaders: [],
          ),
          hrdReview: const P3HrdReview(pending: 0, reviewed: 0),
          gapFindings: const GapFindingsSummary(total: 0, open: 0, closed: 0),
          problems: const P3ProblemSummary(registered: 0, findingRaised: 0),
          coaching: const P3CoachingSummary(
            records: 0,
            openFollowups: 0,
            doneFollowups: 0,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada jadwal pada periode ini.'), findsOneWidget);
    expect(find.text('Belum ada data pemimpin.'), findsOneWidget);
    expect(find.text('Belum ada peringkat pemimpin.'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(4));
  });

  testWidgets('shows error state and retry', (tester) async {
    _useTallView(tester);
    await tester.pumpWidget(
      _app(
        dashboard: () async =>
            throw const AppFailure(message: 'Tidak berwenang melihat dashboard.'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tidak berwenang melihat dashboard.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('denies access without dashboard permission', (tester) async {
    await tester.pumpWidget(
      _app(dashboard: () async => _fixture(), permissions: const []),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Akun Anda belum memiliki akses dashboard P3.'),
      findsOneWidget,
    );
  });
}
