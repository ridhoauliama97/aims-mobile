import 'dart:async';

import 'package:aims_mobile/app/theme.dart';
import 'package:aims_mobile/data/models/app_release.dart';
import 'package:aims_mobile/features/update/update_section.dart';
import 'package:aims_mobile/features/update/update_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

const _release20 = AppReleaseInfo(
  versionName: '1.0.0',
  buildNumber: 20,
  downloadUrl: 'https://example.test/aims-mobile.apk',
  notes: 'Perbaikan badge dan login.',
  releaseUrl: 'https://example.test/release',
  sizeBytes: 100,
);

Future<void> pumpSection(WidgetTester tester, FakeUpdateService service) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [updateServiceProvider.overrideWithValue(service)],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: UpdateSection(),
          ),
        ),
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

void main() {
  testWidgets('auto-checks, shows progress, then opens installer', (
    tester,
  ) async {
    final gate = Completer<void>();
    final service = FakeUpdateService()
      ..latest = _release20
      ..downloadPath = 'updates/aims-mobile.apk'
      ..onDownload = (release, path, onProgress) async {
        onProgress?.call(25, 100);
        await gate.future;
        onProgress?.call(100, 100);
      };
    await pumpSection(tester, service);

    expect(find.text('Pembaruan tersedia'), findsOneWidget);
    expect(
      find.textContaining('Versi 1.0.0 (Build 20) tersedia.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('update-now')), findsOneWidget);

    await tester.tap(find.byKey(const Key('update-now')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(service.downloadCalls, 1);
    expect(find.text('Mengunduh pembaruan... 25%'), findsOneWidget);
    expect(find.byKey(const Key('update-progress')), findsOneWidget);

    gate.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Pembaruan siap dipasang'), findsOneWidget);
    expect(find.byKey(const Key('update-install')), findsOneWidget);
    expect(service.openedPaths, ['updates/aims-mobile.apk']);

    await tester.tap(find.byKey(const Key('update-install')));
    await tester.pump();
    expect(service.openedPaths.length, 2);
    expect(service.downloadCalls, 1);
  });

  testWidgets('asks for install permission before downloading', (tester) async {
    final service = FakeUpdateService()
      ..latest = _release20
      ..canInstall = false;
    await pumpSection(tester, service);

    await tester.tap(find.byKey(const Key('update-now')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Izin pemasangan diperlukan'), findsOneWidget);
    expect(find.byKey(const Key('update-open-settings')), findsOneWidget);
    expect(service.downloadCalls, 0);

    await tester.tap(find.byKey(const Key('update-open-settings')));
    await tester.pump();
    expect(service.installSettingsCalls, 1);

    service.canInstall = true;
    await tester.tap(find.byKey(const Key('update-retry')));
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.text('Pembaruan siap dipasang'), findsOneWidget);
    expect(service.downloadCalls, 1);
  });

  testWidgets('shows up to date state', (tester) async {
    final service = FakeUpdateService()..latest = _release20;
    service.current = const AppVersionInfo(
      versionName: '1.0.0',
      buildNumber: 20,
    );
    await pumpSection(tester, service);

    expect(find.text('Aplikasi sudah versi terbaru.'), findsOneWidget);
    expect(find.byKey(const Key('update-check')), findsOneWidget);
    expect(find.byKey(const Key('update-now')), findsNothing);
  });
}
