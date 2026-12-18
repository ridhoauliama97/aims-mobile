import 'dart:async';

import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/models/app_release.dart';
import 'package:aims_mobile/features/update/update_controller.dart';
import 'package:aims_mobile/features/update/update_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

const _release20 = AppReleaseInfo(
  versionName: '1.0.0',
  buildNumber: 20,
  downloadUrl: 'https://example.test/aims-mobile.apk',
  notes: 'Perbaikan badge dan login.',
  releaseUrl: 'https://example.test/release',
  sizeBytes: 100,
);

void main() {
  test('parses build number and asset from latest release json', () {
    final info = AppReleaseInfo.tryParse({
      'tag_name': 'v1.0.0-build.20',
      'name': 'AIMS Mobile 1.0.0 (Build 20)',
      'body': 'Catatan rilis',
      'html_url': 'https://example.test/release',
      'assets': [
        {
          'name': 'aims-mobile.apk',
          'browser_download_url': 'https://example.test/aims-mobile.apk',
          'size': 1234,
        },
      ],
    });

    expect(info, isNotNull);
    expect(info!.versionName, '1.0.0');
    expect(info.buildNumber, 20);
    expect(info.downloadUrl, 'https://example.test/aims-mobile.apk');
    expect(info.sizeBytes, 1234);
    expect(info.notes, 'Catatan rilis');
    expect(info.releaseUrl, 'https://example.test/release');
    expect(AppReleaseInfo.tryParse({'tag_name': 'v1.0.0'}), isNull);
  });

  ProviderContainer containerWith(FakeUpdateService service) {
    return ProviderContainer(
      overrides: [updateServiceProvider.overrideWithValue(service)],
    );
  }

  test('checkForUpdate reports available and up to date', () async {
    final service = FakeUpdateService()..latest = _release20;
    final container = containerWith(service);
    addTearDown(container.dispose);

    await container.read(updateControllerProvider.notifier).checkForUpdate();
    expect(
      container.read(updateControllerProvider).status,
      UpdateStatus.available,
    );
    expect(container.read(updateControllerProvider).release?.buildNumber, 20);

    service.current = const AppVersionInfo(
      versionName: '1.0.0',
      buildNumber: 20,
    );
    await container.read(updateControllerProvider.notifier).checkForUpdate();
    expect(
      container.read(updateControllerProvider).status,
      UpdateStatus.upToDate,
    );
  });

  test('silent check failure stays idle, manual check shows error', () async {
    final service = FakeUpdateService()
      ..latestError = const AppFailure(message: 'GitHub tidak terjangkau.');
    final container = containerWith(service);
    addTearDown(container.dispose);

    await container
        .read(updateControllerProvider.notifier)
        .checkForUpdate(silent: true);
    expect(container.read(updateControllerProvider).status, UpdateStatus.idle);

    await container.read(updateControllerProvider.notifier).checkForUpdate();
    expect(container.read(updateControllerProvider).status, UpdateStatus.error);
    expect(
      container.read(updateControllerProvider).error,
      'GitHub tidak terjangkau.',
    );
  });

  test(
    'updateNow downloads with progress and opens the installer once',
    () async {
      final gate = Completer<void>();
      final service = FakeUpdateService()
        ..latest = _release20
        ..downloadPath = 'updates/aims-mobile.apk'
        ..onDownload = (release, path, onProgress) async {
          onProgress?.call(50, 100);
          await gate.future;
          onProgress?.call(100, 100);
        };
      final container = containerWith(service);
      addTearDown(container.dispose);
      final controller = container.read(updateControllerProvider.notifier);

      await controller.checkForUpdate();
      final updating = controller.updateNow();
      await Future<void>.delayed(Duration.zero);

      final downloading = container.read(updateControllerProvider);
      expect(downloading.status, UpdateStatus.downloading);
      expect(downloading.progress, 0.5);
      expect(service.downloadCalls, 1);

      gate.complete();
      await updating;

      final ready = container.read(updateControllerProvider);
      expect(ready.status, UpdateStatus.readyToInstall);
      expect(service.openedPaths, ['updates/aims-mobile.apk']);

      await controller.updateNow();
      expect(service.downloadCalls, 1);
      expect(service.openedPaths, [
        'updates/aims-mobile.apk',
        'updates/aims-mobile.apk',
      ]);
    },
  );

  test('needs install permission before downloading', () async {
    final service = FakeUpdateService()
      ..latest = _release20
      ..canInstall = false;
    final container = containerWith(service);
    addTearDown(container.dispose);
    final controller = container.read(updateControllerProvider.notifier);

    await controller.checkForUpdate();
    await controller.updateNow();
    expect(
      container.read(updateControllerProvider).status,
      UpdateStatus.needsPermission,
    );
    expect(service.downloadCalls, 0);

    await controller.openInstallSettings();
    expect(service.installSettingsCalls, 1);

    service.canInstall = true;
    await controller.updateNow();
    expect(
      container.read(updateControllerProvider).status,
      UpdateStatus.readyToInstall,
    );
    expect(service.downloadCalls, 1);
  });

  test('download failure shows the error and keeps the release', () async {
    final service = FakeUpdateService()
      ..latest = _release20
      ..downloadError = const AppFailure(message: 'Unduhan terputus.');
    final container = containerWith(service);
    addTearDown(container.dispose);
    final controller = container.read(updateControllerProvider.notifier);

    await controller.checkForUpdate();
    await controller.updateNow();
    final state = container.read(updateControllerProvider);
    expect(state.status, UpdateStatus.error);
    expect(state.error, 'Unduhan terputus.');
    expect(state.release?.buildNumber, 20);
  });
}
