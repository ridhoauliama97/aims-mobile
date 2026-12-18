import 'dart:async';
import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/app/theme.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/models/notification.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/outbox/sync_engine.dart';
import 'package:aims_mobile/features/profile/profile_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:aims_mobile/features/update/update_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class StubSyncController extends SyncController {
  StubSyncController(this._initial, this._handler);

  final SyncState _initial;
  final Future<SyncOutcome?> Function(StubSyncController controller)? _handler;
  int syncCalls = 0;

  @override
  SyncState build() => _initial;

  @override
  Future<SyncOutcome?> syncNow() async {
    syncCalls += 1;
    final handler = _handler;
    return handler == null ? null : handler(this);
  }
}

Future<StubSyncController> pumpProfile(
  WidgetTester tester, {
  required SyncState state,
  Future<SyncOutcome?> Function(StubSyncController controller)? onSync,
  OutboxQueue? queue,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final controller = StubSyncController(state, onSync);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionControllerProvider.overrideWith(
          () => FakeSessionController(
            session: SessionAuthenticated(profile: profileFixture),
          ),
        ),
        avatarProvider.overrideWith((ref) async => null),
        appVersionProvider.overrideWith((ref) async => '1.0.0 (1)'),
        notificationSummaryProvider.overrideWith(
          (ref) async =>
              const NotificationSummaryData(unreadCount: 0, items: []),
        ),
        syncControllerProvider.overrideWith(() => controller),
        updateServiceProvider.overrideWithValue(FakeUpdateService()),
        if (queue != null) outboxQueueProvider.overrideWithValue(queue),
      ],
      child: MaterialApp(theme: AppTheme.light(), home: const ProfileScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  late Directory dir;
  late OutboxQueue queue;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-profile-sync');
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    await queue.enqueueRespond('e1', 'i1', 'comply', null);
    await queue.markFailed(queue.operations.single.id, 'Item sudah dikunci');
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  testWidgets('sync button explains when there are no pending changes', (
    tester,
  ) async {
    final controller = await pumpProfile(tester, state: const SyncState());

    await tester.tap(find.byKey(const Key('profile-sync-now')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(controller.syncCalls, 0);
    expect(
      find.text('Tidak ada perubahan tertunda untuk disinkronkan.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('profile-sync-detail')), findsNothing);
  });

  testWidgets('sync button shows progress and completion feedback', (
    tester,
  ) async {
    final completer = Completer<SyncOutcome>();
    final controller = await pumpProfile(
      tester,
      state: const SyncState(pending: 1),
      onSync: (controller) async {
        controller.state = const SyncState(syncing: true, pending: 1);
        final outcome = await completer.future;
        controller.state = const SyncState(
          pending: 0,
          lastStatus: SyncStatus.done,
        );
        return outcome;
      },
    );

    await tester.tap(find.byKey(const Key('profile-sync-now')));
    await tester.pump();

    expect(controller.syncCalls, 1);
    expect(find.text('Menyinkronkan...'), findsOneWidget);
    expect(find.text('Menyinkronkan 1 perubahan...'), findsOneWidget);
    expect(find.byKey(const Key('profile-sync-progress')), findsOneWidget);

    completer.complete(const SyncOutcome(status: SyncStatus.done));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Sinkronisasi selesai.'), findsOneWidget);
    expect(find.text('0 perubahan tertunda'), findsOneWidget);
    expect(find.text('Sinkron sekarang'), findsOneWidget);
    expect(find.byKey(const Key('profile-sync-progress')), findsNothing);
    expect(find.text('Menyinkronkan 1 perubahan...'), findsNothing);
  });

  testWidgets('failed sync shows the error and opens the retry queue', (
    tester,
  ) async {
    const failure = AppFailure(message: 'Item sudah dikunci');

    final controller = await pumpProfile(
      tester,
      state: const SyncState(pending: 1),
      queue: queue,
      onSync: (controller) async {
        controller.state = const SyncState(
          pending: 1,
          lastStatus: SyncStatus.failed,
          failure: failure,
        );
        return const SyncOutcome(status: SyncStatus.failed, failure: failure);
      },
    );

    await tester.tap(find.byKey(const Key('profile-sync-now')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(controller.syncCalls, 1);
    expect(find.text('Sinkronisasi gagal: Item sudah dikunci'), findsOneWidget);
    expect(find.text('Gagal: Item sudah dikunci'), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-sync-detail')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('1 perubahan tertunda'), findsNWidgets(2));
    expect(find.text('Jawaban item'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Buang'), findsOneWidget);
  });
}
