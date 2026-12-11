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
    dir = await Directory.systemTemp.createTemp('aims-capa-outbox');
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('enqueues a CAPA field with module capa', () async {
    await queue.enqueueCapaField('c1', {'description': 'Baru'});
    final op = queue.operations.single;
    expect(op.module, OutboxModule.capa);
    expect(op.kind, OutboxKind.capaField);
    expect(op.executionId, 'c1');
    expect(op.entityId, 'c1');
    expect(op.payload, {'description': 'Baru'});
  });

  test('coalesces plan edits and clears a failed flag', () async {
    await queue.enqueueCapaField('c1', {'description': 'A'});
    await queue.markFailed(queue.operations.single.id, 'boom');
    await queue.enqueueCapaField('c1', {'title': 'B'});

    final op = queue.operations.single;
    expect(op.payload, {'description': 'A', 'title': 'B'});
    expect(op.failed, isFalse);
    expect(op.lastError, isNull);
  });
}
