import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/capa_cache.dart';
import 'package:aims_mobile/data/models/attachment.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/capa_repository.dart';
import 'package:aims_mobile/features/capa/capa_detail_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late CapaCache cache;
  late OutboxQueue queue;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-capa-transition');
    cache = CapaCache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
  });

  tearDown(() async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {
      // The async cache writer can recreate a file during Windows cleanup.
    }
  });

  ProviderContainer makeContainer(
    FakeCapaApi api, {
    FakeCapaEvidenceApi? evidenceApi,
  }) {
    final container = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(
          CapaRepository(
            api,
            cache,
            evidenceApi: evidenceApi ?? FakeCapaEvidenceApi(),
          ),
        ),
        outboxQueueProvider.overrideWithValue(queue),
        syncControllerProvider.overrideWith(FakeSyncController.new),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('analyze merges the new status and refreshes the detail', () async {
    await cache.saveDetail(capaDetailFixture());
    final api = FakeCapaApi()
      ..transitionResult = capaSummaryFixture(status: 'root_cause_analysis')
      ..detailResult = capaDetailFixture(status: 'root_cause_analysis');
    final container = makeContainer(api);
    await container.read(capaDetailControllerProvider('c1').future);

    final ok = await container
        .read(capaDetailControllerProvider('c1').notifier)
        .transition('analyze');

    expect(ok, isTrue);
    expect(api.transitionCalls, 1);
    expect(
      container
          .read(capaDetailControllerProvider('c1'))
          .value!
          .detail
          .status,
      'root_cause_analysis',
    );
  });

  test('a transition server error is displayed', () async {
    await cache.saveDetail(capaDetailFixture());
    final api = FakeCapaApi()
      ..detailResult = capaDetailFixture()
      ..transitionError = const AppFailure(message: 'Tidak berhak', statusCode: 403);
    final container = makeContainer(api);
    await container.read(capaDetailControllerProvider('c1').future);

    final ok = await container
        .read(capaDetailControllerProvider('c1').notifier)
        .transition('analyze');

    expect(ok, isFalse);
    expect(
      container
          .read(capaDetailControllerProvider('c1'))
          .value!
          .actionError!
          .message,
      'Tidak berhak',
    );
  });

  test('a transition with a failed refetch keeps the new status', () async {
    await cache.saveDetail(capaDetailFixture(status: 'implementation'));
    final api = FakeCapaApi()
      ..transitionResult = capaSummaryFixture(
        status: 'submitted_for_verification',
      )
      ..detailError = const AppFailure(message: 'offline');
    final evidence = FakeCapaEvidenceApi()
      ..listResult = const [
        Attachment(
          attachmentId: 'a1',
          fileName: 'p.jpg',
          contentType: 'image/jpeg',
          sizeBytes: 1,
          createdAt: '2026-12-12',
        ),
      ];
    final container = makeContainer(api, evidenceApi: evidence);
    await container.read(capaDetailControllerProvider('c1').future);

    final ok = await container
        .read(capaDetailControllerProvider('c1').notifier)
        .transition('submit');

    final state = container.read(capaDetailControllerProvider('c1')).value!;
    expect(ok, isTrue);
    expect(state.detail.status, 'submitted_for_verification');
    expect(
      state.actionRefreshError!.message,
      'Perubahan tersimpan. Muat ulang detail.',
    );
  });

  test('recordEffectiveness sends the review and refreshes detail', () async {
    await cache.saveDetail(capaDetailFixture(status: 'verification'));
    final api = FakeCapaApi()
      ..detailResult = capaDetailFixture(status: 'verification');
    final container = makeContainer(api);
    await container.read(capaDetailControllerProvider('c1').future);

    final ok = await container
        .read(capaDetailControllerProvider('c1').notifier)
        .recordEffectiveness(isEffective: true, comment: 'Tidak terulang');

    expect(ok, isTrue);
    expect(api.effectivenessCalls, 1);
    expect(api.lastIsEffective, isTrue);
    expect(api.lastEffectivenessComment, 'Tidak terulang');
  });

  test('recordEffectiveness keeps the review when the refetch fails', () async {
    await cache.saveDetail(capaDetailFixture(status: 'verification'));
    final api = FakeCapaApi()
      ..detailResult = capaDetailFixture(status: 'verification');
    final container = makeContainer(api);
    await container.read(capaDetailControllerProvider('c1').future);
    api.detailError = const AppFailure(message: 'offline');

    final ok = await container
        .read(capaDetailControllerProvider('c1').notifier)
        .recordEffectiveness(isEffective: true, comment: 'Tidak terulang');

    final state = container.read(capaDetailControllerProvider('c1')).value!;
    expect(ok, isTrue);
    expect(state.detail.effectivenessReviews, hasLength(1));
    expect(state.detail.effectivenessReviews.single.isEffective, isTrue);
    expect(
      state.actionRefreshError!.message,
      'Perubahan tersimpan. Muat ulang detail.',
    );
  });

  test('reject transition forwards the comment', () async {
    await cache.saveDetail(capaDetailFixture(status: 'verification'));
    final api = FakeCapaApi()
      ..transitionResult = capaSummaryFixture(status: 'rejected')
      ..detailResult = capaDetailFixture(status: 'rejected');
    final container = makeContainer(api);
    await container.read(capaDetailControllerProvider('c1').future);

    final ok = await container
        .read(capaDetailControllerProvider('c1').notifier)
        .transition('reject', comment: 'Perbaiki bukti');

    expect(ok, isTrue);
    expect(api.lastTransition, 'reject');
    expect(api.lastComment, 'Perbaiki bukti');
  });

  test('hasEvidence uses the server list', () async {
    await cache.saveDetail(capaDetailFixture());
    final evidence = FakeCapaEvidenceApi()
      ..listResult = const [
        Attachment(
          attachmentId: 'a1',
          fileName: 'p.jpg',
          contentType: 'image/jpeg',
          sizeBytes: 1,
          createdAt: '2026-12-12',
        ),
      ];
    final container = makeContainer(FakeCapaApi(), evidenceApi: evidence);
    await container.read(capaDetailControllerProvider('c1').future);

    expect(
      await container.read(capaDetailControllerProvider('c1').notifier).hasEvidence(),
      isTrue,
    );
  });
}
