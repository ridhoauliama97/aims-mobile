import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/outbox/outbox_operation.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late OutboxQueue queue;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-p3-outbox');
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('enqueues a P3 item with module p3', () async {
    await queue.enqueueP3Item('a1', 'i1', {'score': 4});
    final operation = queue.operations.single;
    expect(operation.module, OutboxModule.p3);
    expect(operation.kind, OutboxKind.p3Item);
    expect(operation.executionId, 'a1');
    expect(operation.entityId, 'i1');
    expect(operation.payload, {'score': 4});
  });

  test('coalesces edits and clears a failed flag', () async {
    await queue.enqueueP3Item('a1', 'i1', {'score': 3});
    await queue.markFailed(queue.operations.single.id, 'boom');
    await queue.enqueueP3Item('a1', 'i1', {'remarks': 'Baru'});

    final operation = queue.operations.single;
    expect(operation.payload, {'score': 3, 'remarks': 'Baru'});
    expect(operation.failed, isFalse);
    expect(operation.lastError, isNull);
  });

  test('round-trips p3Item through JSON', () {
    final operation = OutboxOperation(
      id: 'o1',
      kind: OutboxKind.p3Item,
      module: OutboxModule.p3,
      executionId: 'a1',
      entityId: 'i1',
      payload: {'score': 4},
      createdAt: DateTime.utc(2026, 12, 12),
    );
    final again = OutboxOperation.fromJson(operation.toJson());
    expect(again.module, OutboxModule.p3);
    expect(again.kind, OutboxKind.p3Item);
    expect(again.payload, {'score': 4});
  });
}
