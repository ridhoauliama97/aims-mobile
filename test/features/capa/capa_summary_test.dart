import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/models/capa_dashboard.dart';
import 'package:aims_mobile/data/models/capa_summary.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/features/capa/capa_summary_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _app({
  required Future<CapaDashboardData> Function() summary,
  Future<List<Finding>> Function()? findings,
}) {
  return ProviderScope(
    overrides: [
      capaSummaryProvider.overrideWith((ref) => summary()),
      capaFindingsProvider.overrideWith(
        (ref) => findings?.call() ?? Future.value(const <Finding>[]),
      ),
    ],
    child: const MaterialApp(home: CapaSummaryScreen()),
  );
}

CapaSummary _capa(
  String id, {
  required String status,
  String? source,
  DateTime? plannedStart,
  DateTime? dueDate,
}) => CapaSummary(
  id: id,
  actionNo: 'CAPA-$id',
  findingId: 'f1',
  title: 'Tindakan $id',
  description: null,
  status: status,
  actionType: 'Corrective',
  plannedStart: plannedStart,
  dueDate: dueDate,
  completedAt: null,
  effectivenessReviewRequired: false,
  sourceModule: source,
);

void main() {
  testWidgets('renders CAPA summary metrics, aging, overdue and waiting', (
    tester,
  ) async {
    _useTallView(tester);
    final data = CapaDashboardData.fromCapas(
      [
        _capa(
          '1',
          status: 'implementation',
          source: 'audit',
          plannedStart: DateTime(2020, 1, 1),
          dueDate: DateTime(2020, 1, 10),
        ),
        _capa(
          '2',
          status: 'submitted_for_verification',
          source: '5s',
          plannedStart: DateTime(2020, 1, 1),
          dueDate: DateTime(2030, 1, 10),
        ),
      ],
      now: DateTime(2026, 12, 17),
    );
    await tester.pumpWidget(
      _app(
        summary: () async => data,
        findings: () async => const [
          Finding(
            id: 'f1',
            findingNo: 'FND-1',
            status: 'open',
            title: 'Temuan uji',
            dueDate: null,
            sourceModule: 'manual',
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan NCR & CAPA'), findsOneWidget);
    expect(find.text('Total CAPA'), findsOneWidget);
    expect(find.text('Umur CAPA terbuka'), findsOneWidget);
    expect(find.text('Sumber temuan'), findsOneWidget);
    expect(find.text('Audit'), findsOneWidget);
    expect(find.text('5S'), findsOneWidget);
    expect(find.text('CAPA terlambat'), findsOneWidget);
    expect(find.text('Menunggu verifikasi'), findsWidgets);
    expect(find.textContaining('CAPA-1'), findsOneWidget);
    expect(find.textContaining('CAPA-2'), findsOneWidget);
    expect(find.text('NCR / register temuan'), findsOneWidget);
    expect(find.textContaining('FND-1'), findsOneWidget);
  });

  testWidgets('shows error and retry', (tester) async {
    _useTallView(tester);
    await tester.pumpWidget(
      _app(
        summary: () async =>
            throw const AppFailure(message: 'Gagal memuat CAPA.'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat CAPA.'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat CAPA.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
