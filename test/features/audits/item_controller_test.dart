import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/audit_execution_repository.dart';
import 'package:aims_mobile/features/audits/item_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late AuditCache cache;
  late OutboxQueue queue;
  late ProviderContainer container;

  const key = (executionId: 'e1', itemId: 'i1');

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-item');
    cache = AuditCache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    final repository = AuditExecutionRepository(FakeAuditExecutionApi(), cache);
    container = ProviderContainer(
      overrides: [
        auditExecutionRepositoryProvider.overrideWithValue(repository),
        outboxQueueProvider.overrideWithValue(queue),
        syncControllerProvider.overrideWith(FakeSyncController.new),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await dir.delete(recursive: true);
  });

  test('selecting a response updates the cache and queues it', () async {
    await cache.saveExecution(executionFixture());
    final state = await container.read(itemControllerProvider(key).future);
    expect(state.item.response?.response, 'comply');

    await container.read(itemControllerProvider(key).notifier).selectResponse('non_comply');

    expect(queue.pendingCount, 1);
    expect(queue.operations.single.payload['response'], 'non_comply');
    final cached = await cache.loadExecution('e1');
    expect(cached!.items.first.response?.response, 'non_comply');
    final updated = container.read(itemControllerProvider(key)).value!;
    expect(updated.item.response?.response, 'non_comply');
  });

  test('repeated selections coalesce into one queued respond', () async {
    await cache.saveExecution(executionFixture());
    await container.read(itemControllerProvider(key).future);
    final controller = container.read(itemControllerProvider(key).notifier);

    await controller.selectResponse('comply');
    await controller.selectResponse('non_comply');

    expect(queue.pendingCount, 1);
    expect(queue.operations.single.payload['response'], 'non_comply');
  });

  test('a response with a finding cannot leave non_comply', () async {
    await cache.saveExecution(
      executionFixture(
        finding: const AuditFindingRef(
          id: 'f1',
          findingNo: 'F-1',
          status: 'open',
          title: 'Temuan',
        ),
      ),
    );
    await container.read(itemControllerProvider(key).future);

    await container.read(itemControllerProvider(key).notifier).selectResponse('comply');

    expect(queue.pendingCount, 0);
    final state = container.read(itemControllerProvider(key)).value!;
    expect(state.error?.message, contains('temuan'));
    expect(state.item.response?.response, 'non_comply');
  });

  test('remarks with a response enqueue an updated respond', () async {
    await cache.saveExecution(executionFixture());
    await container.read(itemControllerProvider(key).future);

    await container.read(itemControllerProvider(key).notifier).saveRemarks('Catatan baru');

    expect(queue.pendingCount, 1);
    expect(queue.operations.single.payload['remarks'], 'Catatan baru');
    expect(queue.operations.single.payload['response'], 'comply');
  });

  test('remarks without a response stay local', () async {
    await cache.saveExecution(executionFixture());
    const emptyKey = (executionId: 'e1', itemId: 'i2');
    await container.read(itemControllerProvider(emptyKey).future);

    await container.read(itemControllerProvider(emptyKey).notifier).saveRemarks('Draft');

    expect(queue.pendingCount, 0);
    final state = container.read(itemControllerProvider(emptyKey)).value!;
    expect(state.draftRemarks, 'Draft');
  });

  test('unchanged remarks do not queue a sync operation', () async {
    await cache.saveExecution(executionFixture());
    await container.read(itemControllerProvider(key).future);

    await container.read(itemControllerProvider(key).notifier).saveRemarks('Baik');

    expect(queue.pendingCount, 0);
  });

  test('a remarks edit carries the previous response for discard', () async {
    await cache.saveExecution(executionFixture());
    await container.read(itemControllerProvider(key).future);

    await container.read(itemControllerProvider(key).notifier).saveRemarks('Catatan baru');

    final previous = queue.operations.single.payload['previous_response'] as Map;
    expect(previous['response'], 'comply');
    expect(previous['remarks'], 'Baik');
  });

  test('a completed execution is read-only and queues nothing', () async {
    await cache.saveExecution(executionFixture(status: 'completed'));
    final initial = await container.read(itemControllerProvider(key).future);
    expect(initial.editable, isFalse);

    final controller = container.read(itemControllerProvider(key).notifier);
    await controller.selectResponse('non_comply');
    await controller.saveRemarks('Tidak boleh tersimpan');

    expect(queue.pendingCount, 0);
    final state = container.read(itemControllerProvider(key)).value!;
    expect(state.item.response?.response, 'comply');
    expect(state.item.response?.remarks, 'Baik');
    expect(state.error?.message, contains('Audit sudah selesai'));
  });
}
