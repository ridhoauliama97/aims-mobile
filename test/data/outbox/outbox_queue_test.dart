import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late OutboxStore store;
  late OutboxQueue queue;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-outbox');
    store = OutboxStore(LocalStore(dir));
    queue = OutboxQueue(store);
    await queue.ensureLoaded();
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('coalesces repeated responses in the original queue position', () async {
    await queue.enqueueRespond('exec-1', 'item-1', 'non_comply', 'A');
    await queue.enqueueRespond('exec-1', 'item-2', 'comply', null);
    await queue.enqueueRespond('exec-1', 'item-1', 'comply', 'B');

    expect(queue.operations.map((op) => op.entityId), ['item-1', 'item-2']);
    expect(queue.operations.first.payload['response'], 'comply');
    expect(queue.operations.first.payload['remarks'], 'B');
  });

  test('can enqueue and remove after loading from disk', () async {
    await queue.enqueueRespond('exec-1', 'item-1', 'comply', null);

    final reloaded = OutboxQueue(store);
    await reloaded.ensureLoaded();
    await reloaded.enqueueRespond('exec-1', 'item-2', 'comply', null);
    await reloaded.remove(reloaded.operations.first.id);

    expect(reloaded.operations.map((op) => op.entityId), ['item-2']);
  });

  test('persists the queue across instances', () async {
    await queue.enqueueRespond('exec-1', 'item-1', 'comply', 'Catatan');

    final reloaded = OutboxQueue(store);
    await reloaded.ensureLoaded();

    expect(reloaded.pendingCount, 1);
    expect(reloaded.operations.single.payload['remarks'], 'Catatan');
  });

  test('discarding a respond removes its dependent finding and evidence', () async {
    await queue.enqueueRespond('exec-1', 'item-1', 'non_comply', null);
    await queue.enqueueFinding('exec-1', 'item-1', {'description': 'Temuan'});
    await queue.enqueueEvidence(
      'exec-1',
      'item-1',
      mediaPath: '/tmp/photo.jpg',
      fileName: 'photo.jpg',
      contentType: 'image/jpeg',
      idempotencyKey: 'key-1',
    );
    await queue.enqueueRespond('exec-1', 'item-2', 'comply', null);

    final respond = queue.operations.firstWhere(
      (op) => op.entityId == 'item-1' && op.payload['response'] == 'non_comply',
    );
    await queue.discard(respond.id);

    expect(queue.operations.map((op) => op.entityId), ['item-2']);
  });

  test('finds pending operations for one item', () async {
    await queue.enqueueRespond('exec-1', 'item-1', 'comply', null);
    await queue.enqueueRespond('exec-1', 'item-2', 'comply', null);

    expect(queue.pendingForItem('item-1').single.entityId, 'item-1');
    expect(queue.pendingForItem('item-3'), isEmpty);
  });
}
