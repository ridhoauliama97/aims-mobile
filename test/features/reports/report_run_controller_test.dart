import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/repositories/report_center_repository.dart';
import 'package:aims_mobile/features/reports/report_run_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

final pdfBytes = Uint8List.fromList(
  utf8.encode('%PDF-1.4\n1 0 obj\n<<>>\nendobj\n%%EOF\n'),
);

ProviderContainer containerFor(
  FakeReportCenterApi api, {
  required Directory dir,
  required List<String> opened,
  Future<bool> Function(String path)? openFile,
  Duration pollInterval = const Duration(milliseconds: 1),
  Duration timeout = const Duration(milliseconds: 100),
}) {
  final container = ProviderContainer(
    overrides: [
      reportCenterRepositoryProvider.overrideWithValue(
        ReportCenterRepository(api),
      ),
      reportRunConfigProvider.overrideWithValue(
        ReportRunConfig(
          pollInterval: pollInterval,
          timeout: timeout,
          openFile:
              openFile ??
              (path) async {
                opened.add(path);
                return true;
              },
          temporaryDirectory: () async => dir,
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('runs, polls, downloads, and opens a valid PDF', () async {
    final dir = await Directory.systemTemp.createTemp('aims-report-run');
    addTearDown(() => dir.delete(recursive: true));
    final opened = <String>[];
    final api = FakeReportCenterApi()
      ..runResult = reportJobFixture(status: 'pending')
      ..downloadResult = pdfBytes
      ..jobResults = [
        reportJobFixture(status: 'processing', progress: 50),
        reportJobFixture(
          status: 'completed',
          fileName: 'out.pdf',
          sizeBytes: pdfBytes.length,
        ),
      ];
    final container = containerFor(api, dir: dir, opened: opened);

    await container
        .read(reportRunControllerProvider('audit-closure').notifier)
        .run('e1', 'audit-closure', {'status': 'completed'});

    final state = container.read(
      reportRunControllerProvider('audit-closure'),
    );
    expect(state.error, isNull);
    expect(opened, hasLength(1));
    expect(File(opened.single).existsSync(), isTrue);
    expect(opened.single, endsWith('out.pdf'));
  });

  test('a failed job sets an error and opens nothing', () async {
    final dir = await Directory.systemTemp.createTemp('aims-report-run-fail');
    addTearDown(() => dir.delete(recursive: true));
    final opened = <String>[];
    final api = FakeReportCenterApi()
      ..runResult = reportJobFixture(status: 'pending')
      ..jobResults = [reportJobFixture(status: 'failed')];
    final container = containerFor(api, dir: dir, opened: opened);

    await container
        .read(reportRunControllerProvider('x').notifier)
        .run('e1', 'x', {});

    final state = container.read(reportRunControllerProvider('x'));
    expect(state.error, isNotNull);
    expect(opened, isEmpty);
  });

  test('a timeout sets an error and opens nothing', () async {
    final dir = await Directory.systemTemp.createTemp('aims-report-run-timeout');
    addTearDown(() => dir.delete(recursive: true));
    final opened = <String>[];
    final api = FakeReportCenterApi()
      ..runResult = reportJobFixture(status: 'processing')
      ..jobResults = [
        for (var i = 0; i < 50; i++)
          reportJobFixture(status: 'processing'),
      ];
    final container = containerFor(
      api,
      dir: dir,
      opened: opened,
      pollInterval: const Duration(milliseconds: 1),
      timeout: const Duration(milliseconds: 5),
    );

    await container
        .read(reportRunControllerProvider('x').notifier)
        .run('e1', 'x', {});

    final state = container.read(reportRunControllerProvider('x'));
    expect(state.error, 'Laporan terlalu lama dibuat.');
    expect(opened, isEmpty);
  });

  test('a non-done open result keeps the saved path', () async {
    final dir = await Directory.systemTemp.createTemp('aims-report-run-open');
    addTearDown(() => dir.delete(recursive: true));
    final api = FakeReportCenterApi()
      ..runResult = reportJobFixture(status: 'pending')
      ..downloadResult = pdfBytes
      ..jobResults = [
        reportJobFixture(
          status: 'completed',
          fileName: 'out.pdf',
          sizeBytes: pdfBytes.length,
        ),
      ];
    final container = containerFor(
      api,
      dir: dir,
      opened: const [],
      openFile: (path) async => false,
    );

    await container
        .read(reportRunControllerProvider('x').notifier)
        .run('e1', 'x', {});

    final state = container.read(reportRunControllerProvider('x'));
    expect(state.filePath, isNotNull);
    expect(state.error, contains(state.filePath!));
    expect(File(state.filePath!).existsSync(), isTrue);
  });

  test('an empty download is rejected', () async {
    final dir = await Directory.systemTemp.createTemp('aims-report-run-empty');
    addTearDown(() => dir.delete(recursive: true));
    final opened = <String>[];
    final api = FakeReportCenterApi()
      ..runResult = reportJobFixture(status: 'pending')
      ..downloadResult = Uint8List(0)
      ..jobResults = [reportJobFixture(status: 'completed')];
    final container = containerFor(api, dir: dir, opened: opened);

    await container
        .read(reportRunControllerProvider('x').notifier)
        .run('e1', 'x', {});

    final state = container.read(reportRunControllerProvider('x'));
    expect(state.error, 'File laporan tidak valid.');
    expect(opened, isEmpty);
  });

  test('a non-PDF download is rejected', () async {
    final dir = await Directory.systemTemp.createTemp('aims-report-run-bytes');
    addTearDown(() => dir.delete(recursive: true));
    final opened = <String>[];
    final api = FakeReportCenterApi()
      ..runResult = reportJobFixture(status: 'pending')
      ..downloadResult = Uint8List.fromList([1, 2, 3])
      ..jobResults = [reportJobFixture(status: 'completed')];
    final container = containerFor(api, dir: dir, opened: opened);

    await container
        .read(reportRunControllerProvider('x').notifier)
        .run('e1', 'x', {});

    final state = container.read(reportRunControllerProvider('x'));
    expect(state.error, 'File laporan tidak valid.');
    expect(opened, isEmpty);
  });

  test('only an idle or finished run is reset on reopen', () {
    expect(shouldResetReportRun(const ReportRunState()), isTrue);
    expect(
      shouldResetReportRun(
        const ReportRunState(filePath: '/tmp/out.pdf'),
      ),
      isTrue,
    );
    expect(
      shouldResetReportRun(const ReportRunState(running: true)),
      isFalse,
    );
  });
}
