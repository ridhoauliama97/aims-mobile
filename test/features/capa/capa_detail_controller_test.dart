import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/capa_cache.dart';
import 'package:aims_mobile/data/models/capa_detail.dart';
import 'package:aims_mobile/data/outbox/outbox_operation.dart';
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
  late ProviderContainer container;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-capa-detail');
    cache = CapaCache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    container = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(CapaRepository(FakeCapaApi(), cache)),
        outboxQueueProvider.overrideWithValue(queue),
        syncControllerProvider.overrideWith(FakeSyncController.new),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await dir.delete(recursive: true);
  });

  test('saveField updates visible state, queues, and caches', () async {
    await cache.saveDetail(capaDetailFixture());
    await container.read(capaDetailControllerProvider('c1').future);

    await container
        .read(capaDetailControllerProvider('c1').notifier)
        .saveField(CapaFieldUpdate.description('Baru'));

    final state = container.read(capaDetailControllerProvider('c1')).value!;
    expect(state.detail.description, 'Baru');
    final op = queue.operations.single;
    expect(op.module, OutboxModule.capa);
    expect(op.payload, {'description': 'Baru'});
    expect((await cache.loadDetail('c1'))!.description, 'Baru');
  });

  test('refresh skips while a CAPA edit is pending', () async {
    await cache.saveDetail(capaDetailFixture());
    await queue.enqueueCapaField('c1', {'description': 'Baru'});
    final api = FakeCapaApi()..detailResult = capaDetailFixture();
    container.dispose();
    container = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
        outboxQueueProvider.overrideWithValue(queue),
        syncControllerProvider.overrideWith(FakeSyncController.new),
      ],
    );
    await container.read(capaDetailControllerProvider('c1').future);

    await container.read(capaDetailControllerProvider('c1').notifier).refresh();

    expect(api.detailCalls, 0);
  });
}
