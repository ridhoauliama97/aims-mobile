import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../core/http/app_failure.dart';
import '../api/audit_api.dart';
import '../media/media_storage.dart';
import '../models/attachment.dart';
import '../outbox/outbox_queue.dart';

class EvidenceRepository {
  EvidenceRepository({
    required this.api,
    required this.queue,
    required this.media,
  });

  final EvidenceApi api;
  final OutboxQueue queue;
  final MediaStorage media;

  Future<void> pickAndQueue(String executionId, String itemId, File source) async {
    final saved = await media.save(source, itemId: itemId);
    await queue.enqueueEvidence(
      executionId,
      itemId,
      mediaPath: saved.path,
      fileName: p.basename(saved.path),
      contentType: 'image/jpeg',
      idempotencyKey: const Uuid().v4(),
    );
  }

  Future<List<Attachment>> list(String itemId) =>
      mapDioFailure(() => api.list(itemId));

  Future<Uint8List> download(String attachmentId) =>
      mapDioFailure(() => api.download(attachmentId));
}
