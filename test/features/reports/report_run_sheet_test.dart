import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/models/report_center.dart';
import 'package:aims_mobile/features/reports/report_run_controller.dart';
import 'package:aims_mobile/features/reports/widgets/report_run_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

class _FakeReportRunController extends ReportRunController {
  _FakeReportRunController(super.type);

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
    state = const ReportRunState(filePath: '/tmp/report.pdf');
  }
}

Future<_FakeReportRunController> _pumpLauncher(
  WidgetTester tester, {
  required ReportCatalogItem report,
  Map<String, String> units = const {},
}) async {
  final controller = _FakeReportRunController(report.type);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reportRunControllerProvider.overrideWith2((_) => controller),
        organizationUnitsProvider.overrideWith((ref) async => units),
        auditProgramsProvider.overrideWith(
          (ref) async => const <String, String>{},
        ),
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
}
