import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/media/media_storage.dart';
import 'package:aims_mobile/data/outbox/outbox_operation.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/outbox/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  late Directory dir;
  late OutboxQueue queue;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-finding-evidence-sync');
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('uploads finding evidence and deletes the local file', () async {
    final evidence = FakeFindingEvidenceApi();
    final engine = SyncEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: AuditCache(LocalStore(dir)),
      mediaStorage: MediaStorage(dir),
      findingEvidenceApi: evidence,
    );
    final photo = File('${dir.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
    await queue.enqueueEvidence(
      'f1',
      'f1',
      mediaPath: photo.path,
      fileName: 'p.jpg',
      contentType: 'image/jpeg',
      idempotencyKey: 'k1',
      module: OutboxModule.finding,
      evidenceRole: 'evidence',
    );

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(outcome.changedFindingIds, contains('f1'));
    expect(evidence.uploadCalls, 1);
    expect(evidence.keys, ['k1']);
    expect(evidence.roles, ['evidence']);
    expect(queue.operations, isEmpty);
    expect(File(photo.path).existsSync(), isFalse);
  });
}
