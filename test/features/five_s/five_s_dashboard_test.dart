import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/api/module_dashboard_api.dart';
import 'package:aims_mobile/data/models/five_s_schedule.dart';
import 'package:aims_mobile/data/models/module_dashboard.dart';
import 'package:aims_mobile/features/five_s/five_s_dashboard_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

Widget _app({
  required Future<FiveSDashboard> Function() dashboard,
  List<String> permissions = const ['five_s_dashboard:read'],
  List<int>? requestedYears,
}) {
  return ProviderScope(
    overrides: [
      currentUserProfileProvider.overrideWithValue(
        profileWith(permissions: permissions),
      ),
      fiveSDashboardProvider.overrideWith((ref, year) {
        requestedYears?.add(year);
        return dashboard();
      }),
      fiveSAreasProvider.overrideWith(
        (ref) async => const [
          FiveSArea(id: 'a1', areaCode: 'AREA-A', areaName: 'Produksi A'),
        ],
      ),
    ],
    child: const MaterialApp(home: FiveSDashboardScreen()),
  );
}

FiveSDashboard _fixture() => FiveSDashboard(
  periodStart: '2026-01-01',
  periodEnd: '2026-12-31',
  schedulesByStatus: const {'scheduled': 2, 'in_progress': 1},
  completedAssessments: 3,
  averageTotalScore: 4.2,
  averageDomainScores: const {
    'SORT': 4.0,
    'SET_IN_ORDER': null,
    'SHINE': 3.5,
    'STANDARDIZE': 4.0,
    'SUSTAIN': 3.0,
  },
  gapFindings: const GapFindingsSummary(total: 2, open: 1, closed: 1),
  ranking: const [
    FiveSDashboardRanking(
      fiveSAreaId: 'a1',
      organizationUnitId: null,
      rankNo: 1,
      score: 4.2,
      calculatedAt: null,
    ),
  ],
  upcomingSchedules: [
    FiveSDashboardSchedule(
      id: 's1',
      title: 'Patroli Pagi',
      fiveSAreaId: 'a1',
      scheduledStart: DateTime(2026, 12, 17),
      status: 'scheduled',
      isOverdue: true,
    ),
  ],
);

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('renders 5S dashboard metrics, domains, ranking, schedules', (
    tester,
  ) async {
    _useTallView(tester);
    await tester.pumpWidget(_app(dashboard: () async => _fixture()));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard 5S'), findsOneWidget);
    expect(find.text('Periode 2026-01-01 – 2026-12-31'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4.2'), findsNWidgets(2));
    expect(find.text('Sort'), findsOneWidget);
    expect(find.text('Set in Order'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Terjadwal'), findsOneWidget);
    expect(find.text('Berjalan'), findsOneWidget);
    expect(find.text('Tren vs tahun lalu'), findsOneWidget);
    expect(find.text('AREA-A — Produksi A'), findsOneWidget);
    expect(find.text('Patroli Pagi'), findsOneWidget);
    expect(find.textContaining('Terlambat'), findsOneWidget);
  });

  testWidgets('shows empty ranking and schedule hints', (tester) async {
    _useTallView(tester);
    await tester.pumpWidget(
      _app(
        dashboard: () async => FiveSDashboard(
          periodStart: '2026-01-01',
          periodEnd: '2026-12-31',
          schedulesByStatus: const {},
          completedAssessments: 0,
          averageTotalScore: null,
          averageDomainScores: const {},
          gapFindings: const GapFindingsSummary(total: 0, open: 0, closed: 0),
          ranking: const [],
          upcomingSchedules: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada jadwal pada periode ini.'), findsOneWidget);
    expect(
      find.text('Belum ada ranking yang dihitung untuk periode ini.'),
      findsOneWidget,
    );
    expect(find.text('Tidak ada jadwal aktif.'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(6));
  });

  testWidgets('shows error state and retry', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _app(
        dashboard: () async {
          calls += 1;
          throw const AppFailure(message: 'Tidak berwenang melihat dashboard.');
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Tidak berwenang melihat dashboard.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(calls, greaterThanOrEqualTo(2));
  });

  testWidgets('denies access without dashboard permission', (tester) async {
    await tester.pumpWidget(
      _app(
        dashboard: () async => _fixture(),
        permissions: const [],
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Akun Anda belum memiliki akses dashboard 5S.'),
      findsOneWidget,
    );
  });

  testWidgets('changes year filter and requests that year from provider', (
    tester,
  ) async {
    _useTallView(tester);
    final years = <int>[];
    await tester.pumpWidget(
      _app(dashboard: () async => _fixture(), requestedYears: years),
    );
    await tester.pumpAndSettle();

    final currentYear = DateTime.now().year;
    expect(years, contains(currentYear));
    await tester.tap(find.byKey(const Key('five-s-dashboard-year')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${currentYear - 1}').last);
    await tester.pumpAndSettle();
    expect(years, contains(currentYear - 1));
  });

  testWidgets('calculates ranking for the selected year', (tester) async {
    _useTallView(tester);
    final api = _RankingDashboardApi(_fixture());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              permissions: const [
                'five_s_dashboard:read',
                'five_s_rankings:create',
              ],
            ),
          ),
          moduleDashboardApiProvider.overrideWithValue(api),
          fiveSAreasProvider.overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(home: FiveSDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('five-s-calculate-ranking')));
    await tester.pumpAndSettle();

    final year = DateTime.now().year;
    expect(api.rankingCalls, [('$year-01-01', '$year-12-31')]);
    expect(find.text('Ranking dihitung untuk 2 area.'), findsOneWidget);
  });
}

class _RankingDashboardApi implements ModuleDashboardApi {
  _RankingDashboardApi(this.fixture);

  final FiveSDashboard fixture;
  final List<(String, String)> rankingCalls = [];

  @override
  Future<FiveSDashboard> fiveSDashboard({
    String? periodStart,
    String? periodEnd,
  }) async => fixture;

  @override
  Future<P3Dashboard> p3Dashboard({
    String? periodStart,
    String? periodEnd,
  }) async => throw UnimplementedError();

  @override
  Future<int> calculateFiveSRanking({
    required String periodStart,
    required String periodEnd,
  }) async {
    rankingCalls.add((periodStart, periodEnd));
    return 2;
  }
}
