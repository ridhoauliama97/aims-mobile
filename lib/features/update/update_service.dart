import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/http/app_failure.dart';
import '../../data/models/app_release.dart';

class AppVersionInfo {
  const AppVersionInfo({required this.versionName, required this.buildNumber});

  final String versionName;
  final int buildNumber;
}

abstract interface class UpdateService {
  Future<AppVersionInfo> currentVersion();

  Future<AppReleaseInfo?> latestRelease();

  Future<bool> canInstallPackages();

  Future<void> openInstallSettings();

  Future<String> prepareDownloadPath(AppReleaseInfo release);

  Future<void> downloadUpdate(
    AppReleaseInfo release,
    String path, {
    void Function(int received, int total)? onProgress,
  });

  Future<void> openInstaller(String path);
}

class HttpUpdateService implements UpdateService {
  HttpUpdateService({Dio? apiDio, Dio? downloadDio})
    : _apiDio =
          apiDio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://api.github.com',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
              headers: const {
                'User-Agent': 'AIMS-Mobile',
                'Accept': 'application/vnd.github+json',
              },
            ),
          ),
      _downloadDio =
          downloadDio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(minutes: 5),
              headers: const {'User-Agent': 'AIMS-Mobile'},
            ),
          );

  static const _releasePath =
      '/repos/ridhoauliama97/aims-mobile-releases/releases/latest';
  static const _channel = MethodChannel('aims/update');

  final Dio _apiDio;
  final Dio _downloadDio;

  @override
  Future<AppVersionInfo> currentVersion() async {
    final info = await PackageInfo.fromPlatform();
    return AppVersionInfo(
      versionName: info.version,
      buildNumber: int.tryParse(info.buildNumber) ?? 0,
    );
  }

  @override
  Future<AppReleaseInfo?> latestRelease() async {
    try {
      final response = await _apiDio.get<Map<String, dynamic>>(_releasePath);
      final data = response.data;
      return data == null ? null : AppReleaseInfo.tryParse(data);
    } on DioException catch (error) {
      throw AppFailure.fromDio(error);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const AppFailure(message: 'Gagal memeriksa pembaruan.');
    }
  }

  @override
  Future<bool> canInstallPackages() async {
    try {
      return await _channel.invokeMethod<bool>('canInstallPackages') ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }

  @override
  Future<void> openInstallSettings() async {
    try {
      await _channel.invokeMethod<void>('openInstallSettings');
    } on MissingPluginException {
      // Older builds without the channel cannot open the settings screen.
    }
  }

  @override
  Future<String> prepareDownloadPath(AppReleaseInfo release) async {
    final temp = await getTemporaryDirectory();
    final folder = Directory(p.join(temp.path, 'updates'));
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    return p.join(
      folder.path,
      'aims-mobile-${release.versionName}+${release.buildNumber}.apk',
    );
  }

  @override
  Future<void> downloadUpdate(
    AppReleaseInfo release,
    String path, {
    void Function(int received, int total)? onProgress,
  }) async {
    try {
      final existing = File(path);
      if (await existing.exists()) {
        await existing.delete();
      }
      await _downloadDio.download(
        release.downloadUrl,
        path,
        onReceiveProgress: onProgress,
      );
      final expected = release.sizeBytes;
      if (expected != null && expected > 0) {
        final actual = await File(path).length();
        if (actual != expected) {
          await File(path).delete();
          throw const AppFailure(
            message: 'Ukuran file pembaruan tidak sesuai. Coba lagi.',
          );
        }
      }
    } on DioException catch (error) {
      throw AppFailure.fromDio(error);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const AppFailure(message: 'Gagal mengunduh pembaruan.');
    }
  }

  @override
  Future<void> openInstaller(String path) async {
    final result = await OpenFilex.open(
      path,
      type: 'application/vnd.android.package-archive',
    );
    if (result.type != ResultType.done) {
      throw AppFailure(
        message: result.message.isEmpty
            ? 'Tidak dapat membuka penginstal.'
            : result.message,
      );
    }
  }
}

final updateServiceProvider = Provider<UpdateService>(
  (ref) => HttpUpdateService(),
);
