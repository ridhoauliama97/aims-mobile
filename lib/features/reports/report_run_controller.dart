import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/report_center.dart';

class ReportRunState {
  const ReportRunState({
    this.running = false,
    this.progress,
    this.error,
    this.filePath,
    this.job,
  });

  final bool running;
  final double? progress;
  final String? error;
  final String? filePath;
  final ReportJob? job;
}

class ReportRunConfig {
  ReportRunConfig({
    this.pollInterval = const Duration(seconds: 2),
    this.timeout = const Duration(seconds: 120),
    Future<void> Function(String path)? openFile,
    Future<Directory> Function()? temporaryDirectory,
  }) : openFile = openFile ?? _openFile,
       temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  final Duration pollInterval;
  final Duration timeout;
  final Future<void> Function(String path) openFile;
  final Future<Directory> Function() temporaryDirectory;
}

Future<void> _openFile(String path) async {
  await OpenFilex.open(path);
}

final reportRunConfigProvider = Provider<ReportRunConfig>(
  (ref) => ReportRunConfig(),
);

class ReportRunController extends Notifier<ReportRunState> {
  ReportRunController(this.type);

  final String type;

  @override
  ReportRunState build() => const ReportRunState();

  Future<void> run(
    String endpointId,
    String reportType,
    Map<String, dynamic> params,
  ) async {
    final repository = ref.read(reportCenterRepositoryProvider);
    final config = ref.read(reportRunConfigProvider);
    state = const ReportRunState(running: true);
    try {
      var job = await repository.run(endpointId, reportType, params);
      final maxAttempts =
          config.timeout.inMilliseconds ~/ config.pollInterval.inMilliseconds;
      var attempts = 0;
      while (!job.isDone) {
        if (job.isFailed) {
          throw const AppFailure(message: 'Laporan gagal dibuat.');
        }
        if (attempts >= maxAttempts) {
          throw const AppFailure(message: 'Laporan terlalu lama dibuat.');
        }
        await Future<void>.delayed(config.pollInterval);
        job = await repository.job(endpointId, job.id);
        attempts += 1;
        state = ReportRunState(
          running: true,
          progress: job.progress == null ? null : job.progress! / 100,
          job: job,
        );
      }

      final bytes = await repository.download(endpointId, job.id);
      final temporary = await config.temporaryDirectory();
      final directory = Directory('${temporary.path}/reports');
      await directory.create(recursive: true);
      final path =
          '${directory.path}/${job.fileName ?? '$reportType-${job.id}.pdf'}';
      await File(path).writeAsBytes(bytes, flush: true);
      state = ReportRunState(filePath: path, job: job);
      try {
        await config.openFile(path);
      } catch (_) {
        state = ReportRunState(
          filePath: path,
          error: 'PDF tersimpan di $path',
          job: job,
        );
      }
    } on AppFailure catch (failure) {
      state = ReportRunState(error: failure.message);
    } catch (_) {
      state = const ReportRunState(error: 'Laporan gagal dibuat.');
    }
  }
}

final reportRunControllerProvider =
    NotifierProvider.family<ReportRunController, ReportRunState, String>(
      ReportRunController.new,
    );
