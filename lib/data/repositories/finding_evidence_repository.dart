import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../core/http/app_failure.dart';
import '../api/finding_api.dart';
import '../media/media_storage.dart';
import '../models/attachment.dart';
import '../outbox/outbox_operation.dart';
import '../outbox/outbox_queue.dart';

class FindingEvidenceRepository {
  FindingEvidenceRepository({
    required this.api,
    required this.queue,
    required this.media,
  });

  final FindingEvidenceApi api;
  final OutboxQueue queue;
  final MediaStorage media;

  Future<void> pickAndQueue(String findingId, File source) async {
    final saved = await media.save(source, itemId: findingId, prefix: 'finding');
    await queue.enqueueEvidence(
      findingId,
      findingId,
      mediaPath: saved.path,
      fileName: p.basename(saved.path),
      contentType: 'image/jpeg',
      idempotencyKey: const Uuid().v4(),
      module: OutboxModule.finding,
      evidenceRole: 'evidence',
    );
  }

  Future<List<Attachment>> list(String findingId) =>
      mapDioFailure(() => api.list(findingId));

  Future<Uint8List> download(String attachmentId) =>
      mapDioFailure(() => api.download(attachmentId));
}
