import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/app/theme.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/features/sync/sync_banner.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:aims_mobile/features/sync/sync_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class StubSyncController extends SyncController {
  StubSyncController(this._initial);

  final SyncState _initial;

  @override
  SyncState build() => _initial;

  void update(SyncState value) {
    state = value;
  }
}

void main() {
  late Directory dir;
  late OutboxQueue queue;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-sync-loading');
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    await queue.enqueueRespond('e1', 'i1', 'comply', null);
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  testWidgets('sync banner shows an active progress indicator while syncing', (
    tester,
  ) async {
    final controller = StubSyncController(
      const SyncState(syncing: true, pending: 2),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [syncControllerProvider.overrideWith(() => controller)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: SyncBanner()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Menyinkronkan 2 perubahan...'), findsOneWidget);
    expect(find.byKey(const Key('sync-banner-progress')), findsOneWidget);

    controller.update(const SyncState());
    await tester.pump();
    expect(find.text('Menyinkronkan 2 perubahan...'), findsNothing);
    expect(find.byKey(const Key('sync-banner-progress')), findsNothing);
  });

  testWidgets('sync sheet shows a loading bar and progress label', (
    tester,
  ) async {
    final controller = StubSyncController(
      const SyncState(syncing: true, pending: 1),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          syncControllerProvider.overrideWith(() => controller),
          outboxQueueProvider.overrideWithValue(queue),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: SyncSheet()),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('sync-sheet-progress')), findsOneWidget);
    expect(find.text('Menyinkronkan 1 perubahan...'), findsOneWidget);
    expect(find.text('Menyinkronkan...'), findsOneWidget);
    expect(find.text('Sinkron sekarang'), findsNothing);
    expect(find.text('Jawaban item'), findsOneWidget);
  });
}
