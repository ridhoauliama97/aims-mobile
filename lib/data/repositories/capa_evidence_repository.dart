import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../core/http/app_failure.dart';
import '../api/capa_api.dart';
import '../media/media_storage.dart';
import '../models/attachment.dart';
import '../outbox/outbox_operation.dart';
import '../outbox/outbox_queue.dart';

class CapaEvidenceRepository {
  CapaEvidenceRepository({
    required this.api,
    required this.queue,
    required this.media,
  });

  final CapaEvidenceApi api;
  final OutboxQueue queue;
  final MediaStorage media;

  Future<void> pickAndQueue(String capaId, String role, File source) async {
    final saved = await media.save(source, itemId: capaId, prefix: 'capa');
    await queue.enqueueEvidence(
      capaId,
      capaId,
      mediaPath: saved.path,
      fileName: p.basename(saved.path),
      contentType: 'image/jpeg',
      idempotencyKey: const Uuid().v4(),
      module: OutboxModule.capa,
      evidenceRole: role,
    );
  }

  Future<List<Attachment>> list(String capaId) =>
      mapDioFailure(() => api.list(capaId));

  Future<Uint8List> download(String attachmentId) =>
      mapDioFailure(() => api.download(attachmentId));
}
