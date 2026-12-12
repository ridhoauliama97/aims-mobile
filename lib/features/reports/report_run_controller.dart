import 'dart:io';
import 'dart:typed_data';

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
    Future<bool> Function(String path)? openFile,
    Future<Directory> Function()? temporaryDirectory,
  }) : openFile = openFile ?? _openFile,
       temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  final Duration pollInterval;
  final Duration timeout;
  final Future<bool> Function(String path) openFile;
  final Future<Directory> Function() temporaryDirectory;
}

Future<bool> _openFile(String path) async {
  final result = await OpenFilex.open(path);
  return result.type == ResultType.done;
}

final reportRunConfigProvider = Provider<ReportRunConfig>(
  (ref) => ReportRunConfig(),
);

bool shouldResetReportRun(ReportRunState state) => !state.running;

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
      if (!ref.mounted) {
        return;
      }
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
        if (!ref.mounted) {
          return;
        }
        job = await repository.job(endpointId, job.id);
        if (!ref.mounted) {
          return;
        }
        attempts += 1;
        state = ReportRunState(
          running: true,
          progress: job.progress == null ? null : job.progress! / 100,
          job: job,
        );
      }

      final bytes = await repository.download(endpointId, job.id);
      if (!ref.mounted) {
        return;
      }
      if (!_isValidPdf(bytes, job.sizeBytes)) {
        throw const AppFailure(message: 'File laporan tidak valid.');
      }
      final temporary = await config.temporaryDirectory();
      if (!ref.mounted) {
        return;
      }
      final directory = Directory('${temporary.path}/reports');
      await directory.create(recursive: true);
      final path =
          '${directory.path}/${job.fileName ?? '$reportType-${job.id}.pdf'}';
      await File(path).writeAsBytes(bytes, flush: true);
      if (!ref.mounted) {
        return;
      }
      state = ReportRunState(filePath: path, job: job);
      final opened = await config.openFile(path);
      if (!ref.mounted) {
        return;
      }
      state = opened
          ? ReportRunState(filePath: path, job: job)
          : ReportRunState(
              filePath: path,
              error: 'PDF tersimpan di $path',
              job: job,
            );
    } on AppFailure catch (failure) {
      if (ref.mounted) {
        state = ReportRunState(error: failure.message);
      }
    } catch (_) {
      if (ref.mounted) {
        state = const ReportRunState(error: 'Laporan gagal dibuat.');
      }
    }
  }

  bool _isValidPdf(Uint8List bytes, int? expectedSize) {
    if (bytes.isEmpty || bytes.length < 5) {
      return false;
    }
    if (bytes[0] != 0x25 ||
        bytes[1] != 0x50 ||
        bytes[2] != 0x44 ||
        bytes[3] != 0x46 ||
        bytes[4] != 0x2D) {
      return false;
    }
    return expectedSize == null || bytes.length == expectedSize;
  }
}

final reportRunControllerProvider =
    NotifierProvider.family<ReportRunController, ReportRunState, String>(
      ReportRunController.new,
    );
