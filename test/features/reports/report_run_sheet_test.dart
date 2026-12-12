import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/models/report_center.dart';
import 'package:aims_mobile/features/reports/report_run_controller.dart';
import 'package:aims_mobile/features/reports/widgets/report_run_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

class _FakeReportRunController extends ReportRunController {
  _FakeReportRunController(
    super.type, {
    this.resultState = const ReportRunState(filePath: '/tmp/report.pdf'),
  });

  final ReportRunState resultState;
  int runCalls = 0;
  String? lastEndpointId;
  Map<String, dynamic>? lastParams;

  @override
  ReportRunState build() => const ReportRunState();

  @override
  Future<void> run(
    String endpointId,
    String reportType,
    Map<String, dynamic> params,
  ) async {
    runCalls += 1;
    lastEndpointId = endpointId;
    lastParams = params;
    state = resultState;
  }
}

Future<_FakeReportRunController> _pumpLauncher(
  WidgetTester tester, {
  required ReportCatalogItem report,
  Map<String, String> units = const {},
  Future<Map<String, String>> Function()? unitsLoader,
  Future<Map<String, String>> Function()? programsLoader,
  ReportRunState resultState = const ReportRunState(
    filePath: '/tmp/report.pdf',
  ),
}) async {
  final controller = _FakeReportRunController(
    report.type,
    resultState: resultState,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reportRunControllerProvider.overrideWith2((_) => controller),
        organizationUnitsProvider.overrideWith((ref) async {
          if (unitsLoader != null) {
            return unitsLoader();
          }
          return units;
        }),
        auditProgramsProvider.overrideWith((ref) async {
          if (programsLoader != null) {
            return programsLoader();
          }
          return const <String, String>{};
        }),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showReportRunSheet(
                context,
                endpointId: report.endpointId,
                report: report,
              ),
              child: const Text('Buka laporan'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka laporan'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return controller;
}

void main() {
  testWidgets('defaults status and runs the report', (tester) async {
    final report = reportCatalogItemFixture(
      endpointId: 'e1',
      type: 'mst-11',
      title: 'CAPA Workflow & SLA',
      category: 'Findings, NCR & CAPA',
      params: const [
        ReportParam(
          name: 'status',
          label: null,
          kind: null,
          required: true,
          options: [],
        ),
      ],
    );

    final controller = await _pumpLauncher(tester, report: report);

    expect(find.text('completed'), findsOneWidget);
    await tester.tap(find.text('Jalankan'));
    await tester.pump();

    expect(controller.runCalls, 1);
    expect(controller.lastEndpointId, 'e1');
    expect(controller.lastParams, {'status': 'completed'});
    expect(find.text('PDF berhasil dibuat.'), findsOneWidget);
  });

  testWidgets('a missing organization unit blocks Run', (tester) async {
    final report = reportCatalogItemFixture(
      endpointId: 'e1',
      type: 'audit-closure',
      title: 'Audit Closure',
      params: const [
        ReportParam(
          name: 'organization_unit_id',
          label: null,
          kind: null,
          required: true,
          options: [],
        ),
      ],
    );

    final controller = await _pumpLauncher(
      tester,
      report: report,
      units: const {'u1': 'Internal Audit'},
    );

    await tester.tap(find.text('Jalankan'));
    await tester.pump();
    expect(find.text('Unit organisasi wajib dipilih.'), findsOneWidget);
    expect(controller.runCalls, 0);

    await tester.tap(find.text('Pilih unit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Internal Audit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Jalankan'));
    await tester.pump();

    expect(controller.runCalls, 1);
    expect(controller.lastParams, {'organization_unit_id': 'u1'});
  });

  testWidgets('a failed job message stays visible and Run is available', (
    tester,
  ) async {
    final report = reportCatalogItemFixture(
      endpointId: 'e1',
      type: 'mst-11',
      title: 'CAPA Workflow & SLA',
      params: const [
        ReportParam(
          name: 'status',
          label: null,
          kind: null,
          required: true,
          options: [],
        ),
      ],
    );

    final controller = await _pumpLauncher(
      tester,
      report: report,
      resultState: const ReportRunState(error: 'Laporan gagal dibuat.'),
    );

    await tester.tap(find.text('Jalankan'));
    await tester.pump();

    expect(find.text('Laporan gagal dibuat.'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Jalankan'),
    );
    expect(button.onPressed, isNotNull);
    expect(controller.runCalls, 1);
  });

  testWidgets('a failed unit lookup can be retried', (tester) async {
    final report = reportCatalogItemFixture(
      endpointId: 'e1',
      type: 'audit-closure',
      title: 'Audit Closure',
      params: const [
        ReportParam(
          name: 'organization_unit_id',
          label: null,
          kind: null,
          required: true,
          options: [],
        ),
      ],
    );
    var failing = true;

    await _pumpLauncher(
      tester,
      report: report,
      unitsLoader: () async {
        if (failing) {
          throw const AppFailure(message: 'Server sibuk.');
        }
        return {'u1': 'Internal Audit'};
      },
    );

    await tester.tap(find.text('Pilih unit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Server sibuk.'), findsOneWidget);

    failing = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Internal Audit'), findsOneWidget);
  });

  testWidgets('a forbidden program lookup shows the permission message', (
    tester,
  ) async {
    final report = reportCatalogItemFixture(
      endpointId: 'e1',
      type: 'annual-plan',
      title: 'Annual Audit Plan',
      params: const [
        ReportParam(
          name: 'audit_program_id',
          label: null,
          kind: null,
          required: true,
          options: [],
        ),
      ],
    );

    await _pumpLauncher(
      tester,
      report: report,
      programsLoader: () async =>
          throw const AppFailure(message: 'Forbidden', statusCode: 403),
    );

    expect(find.text('Tidak berhak melihat program audit.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
