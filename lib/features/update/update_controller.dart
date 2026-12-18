import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/http/app_failure.dart';
import '../../data/models/app_release.dart';
import 'update_service.dart';

enum UpdateStatus {
  idle,
  checking,
  upToDate,
  available,
  needsPermission,
  downloading,
  readyToInstall,
  error,
}

class UpdateState {
  const UpdateState({
    this.status = UpdateStatus.idle,
    this.release,
    this.progress,
    this.error,
  });

  final UpdateStatus status;
  final AppReleaseInfo? release;
  final double? progress;
  final String? error;
}

class UpdateController extends Notifier<UpdateState> {
  bool _disposed = false;
  String? _downloadedPath;
  int? _downloadedBuild;

  @override
  UpdateState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return const UpdateState();
  }

  Future<void> checkForUpdate({bool silent = false}) async {
    if (state.status == UpdateStatus.checking ||
        state.status == UpdateStatus.downloading ||
        state.status == UpdateStatus.readyToInstall) {
      return;
    }
    state = UpdateState(status: UpdateStatus.checking, release: state.release);
    try {
      final service = ref.read(updateServiceProvider);
      final current = await service.currentVersion();
      final latest = await service.latestRelease();
      if (_disposed) {
        return;
      }
      if (latest == null || latest.buildNumber <= current.buildNumber) {
        _downloadedPath = null;
        _downloadedBuild = null;
        state = const UpdateState(status: UpdateStatus.upToDate);
        return;
      }
      if (_downloadedBuild != latest.buildNumber) {
        _downloadedPath = null;
        _downloadedBuild = null;
      }
      state = UpdateState(status: UpdateStatus.available, release: latest);
    } on AppFailure catch (failure) {
      if (_disposed) {
        return;
      }
      state = silent
          ? const UpdateState()
          : UpdateState(status: UpdateStatus.error, error: failure.message);
    } catch (_) {
      if (_disposed) {
        return;
      }
      state = silent
          ? const UpdateState()
          : const UpdateState(
              status: UpdateStatus.error,
              error: 'Gagal memeriksa pembaruan.',
            );
    }
  }

  Future<void> updateNow() async {
    final release = state.release;
    if (release == null || state.status == UpdateStatus.downloading) {
      return;
    }
    final service = ref.read(updateServiceProvider);
    try {
      if (!await service.canInstallPackages()) {
        if (!_disposed) {
          state = UpdateState(
            status: UpdateStatus.needsPermission,
            release: release,
          );
        }
        return;
      }
      if (_downloadedPath != null && _downloadedBuild == release.buildNumber) {
        if (!_disposed) {
          state = UpdateState(
            status: UpdateStatus.readyToInstall,
            release: release,
          );
        }
        await service.openInstaller(_downloadedPath!);
        return;
      }
      if (!_disposed) {
        state = UpdateState(
          status: UpdateStatus.downloading,
          release: release,
          progress: 0,
        );
      }
      final path = await service.prepareDownloadPath(release);
      var lastPercent = -1;
      await service.downloadUpdate(
        release,
        path,
        onProgress: (received, total) {
          if (_disposed) {
            return;
          }
          final progress = total > 0 ? received / total : null;
          final percent = progress == null ? -1 : (progress * 100).round();
          if (progress == null || percent != lastPercent) {
            lastPercent = percent;
            state = UpdateState(
              status: UpdateStatus.downloading,
              release: release,
              progress: progress,
            );
          }
        },
      );
      if (_disposed) {
        return;
      }
      _downloadedPath = path;
      _downloadedBuild = release.buildNumber;
      state = UpdateState(
        status: UpdateStatus.readyToInstall,
        release: release,
      );
      await service.openInstaller(path);
    } on AppFailure catch (failure) {
      if (!_disposed) {
        state = UpdateState(
          status: UpdateStatus.error,
          release: release,
          error: failure.message,
        );
      }
    } catch (_) {
      if (!_disposed) {
        state = UpdateState(
          status: UpdateStatus.error,
          release: release,
          error: 'Gagal memperbarui aplikasi.',
        );
      }
    }
  }

  Future<void> openInstallSettings() async {
    try {
      await ref.read(updateServiceProvider).openInstallSettings();
    } catch (_) {
      // Leave the permission prompt visible so the user can try again.
    }
  }
}

final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);
