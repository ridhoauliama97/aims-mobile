import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../core/http/app_failure.dart';
import '../api/five_s_api.dart';
import '../media/media_storage.dart';
import '../models/attachment.dart';
import '../outbox/outbox_operation.dart';
import '../outbox/outbox_queue.dart';

class FiveSEvidenceRepository {
  FiveSEvidenceRepository({
    required this.api,
    required this.queue,
    required this.media,
  });

  final FiveSEvidenceApi api;
  final OutboxQueue queue;
  final MediaStorage media;

  Future<void> pickAndQueue(
    String assessmentId,
    String itemId,
    String role,
    File source,
  ) async {
    final saved = await media.save(source, itemId: itemId, prefix: 'five-s');
    await queue.enqueueEvidence(
      assessmentId,
      itemId,
      mediaPath: saved.path,
      fileName: p.basename(saved.path),
      contentType: 'image/jpeg',
      idempotencyKey: const Uuid().v4(),
      module: OutboxModule.fiveS,
      evidenceRole: role,
    );
  }

  Future<List<Attachment>> list(String itemId) =>
      mapDioFailure(() => api.list(itemId));

  Future<Uint8List> download(String attachmentId) =>
      mapDioFailure(() => api.download(attachmentId));
}
