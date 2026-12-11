import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/media/media_storage.dart';
import 'package:aims_mobile/data/models/attachment.dart';
import 'package:aims_mobile/data/outbox/outbox_operation.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/capa_evidence_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/fakes.dart';

class _CopyingMediaStorage extends MediaStorage {
  _CopyingMediaStorage(super.root);

  @override
  Future<File> save(
    File source, {
    required String itemId,
    String prefix = 'audit',
  }) async {
    final target = File(
      p.join(root.path, 'media', '$prefix-$itemId-0.jpg'),
    )..createSync(recursive: true);
    await source.copy(target.path);
    return target;
  }
}

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-capa-evidence');
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('queues evidence with the CAPA module and role', () async {
    final queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    final repository = CapaEvidenceRepository(
      api: FakeCapaEvidenceApi(),
      queue: queue,
      media: _CopyingMediaStorage(dir),
    );
    final source = File('${dir.path}/source.jpg')
      ..writeAsBytesSync([1, 2, 3]);

    await repository.pickAndQueue('c1', 'before', source);

    final op = queue.operations.single;
    expect(op.module, OutboxModule.capa);
    expect(op.kind, OutboxKind.evidence);
    expect(op.evidenceRole, 'before');
    expect(op.idempotencyKey, isNotEmpty);
    expect(p.basename(op.mediaPath!), startsWith('capa-c1-'));
  });

  test('lists and downloads through the CAPA evidence API', () async {
    final api = FakeCapaEvidenceApi()
      ..listResult = const [
        Attachment(
          attachmentId: 'at1',
          fileName: 'p.jpg',
          contentType: 'image/jpeg',
          sizeBytes: 3,
          createdAt: '2026-12-12',
        ),
      ];
    final repository = CapaEvidenceRepository(
      api: api,
      queue: OutboxQueue(OutboxStore(LocalStore(dir))),
      media: MediaStorage(dir),
    );

    expect((await repository.list('c1')).single.attachmentId, 'at1');
    await repository.download('at1');
    expect(api.downloadCalls, 1);
  });
}
