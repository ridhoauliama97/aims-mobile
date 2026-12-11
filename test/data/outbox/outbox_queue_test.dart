import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/outbox/outbox_operation.dart';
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

  test('coalesces repeated 5S item edits into one operation', () async {
    await queue.enqueueFiveSItem('ae1', 'i1', {'remarks': 'A'});
    await queue.enqueueFiveSItem('ae1', 'i1', {'score': 3});
    expect(queue.pendingCount, 1);
    expect(queue.operations.single.payload, {'remarks': 'A', 'score': 3});
  });

  test('a later edit resets a failed 5S operation', () async {
    await queue.enqueueFiveSItem('ae1', 'i1', {'score': 9});
    await queue.markFailed(queue.operations.single.id, 'too high');
    await queue.enqueueFiveSItem('ae1', 'i1', {'score': 3});
    final op = queue.operations.single;
    expect(op.failed, isFalse);
    expect(op.lastError, isNull);
    expect(op.payload['score'], 3);
  });

  test('evidence carries the module and role', () async {
    await queue.enqueueEvidence(
      'ae1',
      'i1',
      mediaPath: '/tmp/p.jpg',
      fileName: 'p.jpg',
      contentType: 'image/jpeg',
      idempotencyKey: 'k1',
      module: OutboxModule.fiveS,
      evidenceRole: 'after',
    );
    expect(queue.operations.single.module, OutboxModule.fiveS);
    expect(queue.operations.single.evidenceRole, 'after');
  });

  test('discarding a 5S item leaves audit operations intact', () async {
    await queue.enqueueRespond('e1', 'i1', 'comply', null);
    await queue.enqueueFiveSItem('ae1', 'i1', {'score': 3});
    final fiveS = queue.operations.firstWhere(
      (op) => op.kind == OutboxKind.fiveSItem,
    );
    await queue.discard(fiveS.id);
    expect(queue.operations.single.kind, OutboxKind.respond);
  });
}
