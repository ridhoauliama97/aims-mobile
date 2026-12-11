import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/media/media_storage.dart';
import 'package:aims_mobile/data/outbox/outbox_operation.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/five_s_evidence_repository.dart';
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
    dir = await Directory.systemTemp.createTemp('aims-5s-evidence-repo');
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('saves a 5S photo and queues module/role', () async {
    final media = _CopyingMediaStorage(dir);
    final queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    final repository = FiveSEvidenceRepository(
      api: FakeFiveSEvidenceApi(),
      queue: queue,
      media: media,
    );
    final source = File('${dir.path}/source.jpg')
      ..writeAsBytesSync([1, 2, 3]);

    await repository.pickAndQueue('ae1', 'i1', 'before', source);

    final op = queue.operations.single;
    expect(op.module, OutboxModule.fiveS);
    expect(op.evidenceRole, 'before');
    expect(p.basename(op.mediaPath!), startsWith('five-s-i1-'));
    expect(File(op.mediaPath!).existsSync(), isTrue);
  });
}
