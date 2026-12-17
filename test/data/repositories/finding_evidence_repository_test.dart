import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/media/media_storage.dart';
import 'package:aims_mobile/data/models/attachment.dart';
import 'package:aims_mobile/data/outbox/outbox_operation.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/finding_evidence_repository.dart';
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
    dir = await Directory.systemTemp.createTemp('aims-finding-evidence');
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('queues finding evidence with the finding module', () async {
    final queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    final repository = FindingEvidenceRepository(
      api: FakeFindingEvidenceApi(),
      queue: queue,
      media: _CopyingMediaStorage(dir),
    );
    final source = File('${dir.path}/source.jpg')
      ..writeAsBytesSync([1, 2, 3]);

    await repository.pickAndQueue('f1', source);

    final op = queue.operations.single;
    expect(op.module, OutboxModule.finding);
    expect(op.kind, OutboxKind.evidence);
    expect(op.evidenceRole, 'evidence');
    expect(op.idempotencyKey, isNotEmpty);
    expect(p.basename(op.mediaPath!), startsWith('finding-f1-'));
  });

  test('lists and downloads through the finding evidence API', () async {
    final api = FakeFindingEvidenceApi()
      ..listResult = const [
        Attachment(
          attachmentId: 'at1',
          fileName: 'p.jpg',
          contentType: 'image/jpeg',
          sizeBytes: 3,
          createdAt: '2026-12-12',
        ),
      ];
    final repository = FindingEvidenceRepository(
      api: api,
      queue: OutboxQueue(OutboxStore(LocalStore(dir))),
      media: MediaStorage(dir),
    );

    expect((await repository.list('f1')).single.attachmentId, 'at1');
    await repository.download('at1');
    expect(api.downloadCalls, 1);
  });
}
