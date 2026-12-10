import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import '../../core/http/app_failure.dart';
import '../api/audit_api.dart';
import '../cache/audit_cache.dart';
import '../media/media_storage.dart';
import '../models/audit_execution.dart';
import '../models/finding.dart';
import 'outbox_operation.dart';
import 'outbox_queue.dart';

enum SyncStatus { idle, done, offline, unauthorized, transient, failed }

class SyncOutcome {
  const SyncOutcome({
    required this.status,
    this.changedExecutionIds = const {},
    this.operation,
    this.failure,
  });

  final SyncStatus status;
  final Set<String> changedExecutionIds;
  final OutboxOperation? operation;
  final AppFailure? failure;
}

class SyncEngine {
  SyncEngine({
    required this.queue,
    required this.executionApi,
    required this.cache,
    this.evidenceApi,
    this.mediaStorage,
  });

  final OutboxQueue queue;
  final AuditExecutionApi executionApi;
  final AuditCache cache;
  final EvidenceApi? evidenceApi;
  final MediaStorage? mediaStorage;

  Future<SyncOutcome> flush() async {
    await queue.ensureLoaded();
    if (queue.operations.isEmpty) {
      return const SyncOutcome(status: SyncStatus.idle);
    }
    final head = queue.operations.first;
    if (head.failed) {
      return SyncOutcome(
        status: SyncStatus.failed,
        operation: head,
        failure: AppFailure(message: head.lastError ?? 'Sinkronisasi gagal.'),
      );
    }

    final changed = <String>{};
    for (final operation in queue.operations.toList()) {
      try {
        switch (operation.kind) {
          case OutboxKind.respond:
            final response = await executionApi.respond(
              operation.entityId,
              operation.payload['response'] as String,
              operation.payload['remarks'] as String?,
            );
            if (response.findingId != null) {
              final fresh = await executionApi.execution(operation.executionId);
              await cache.saveExecution(fresh);
            } else {
              final execution = await cache.loadExecution(operation.executionId);
              if (execution != null) {
                await cache.saveExecution(execution.withResponse(operation.entityId, response));
              }
            }
            changed.add(operation.executionId);
          case OutboxKind.evidence:
            final api = evidenceApi;
            final media = mediaStorage;
            final path = operation.mediaPath;
            final key = operation.idempotencyKey;
            if (api == null || media == null || path == null || key == null) {
              await queue.markFailed(operation.id, 'Bukti foto tidak dapat diunggah.');
              return SyncOutcome(
                status: SyncStatus.failed,
                operation: operation,
                failure: const AppFailure(message: 'Bukti foto tidak dapat diunggah.'),
                changedExecutionIds: changed,
              );
            }
            final file = await media.file(path);
            if (file == null) {
              await queue.markFailed(operation.id, 'File foto tidak ditemukan.');
              return SyncOutcome(
                status: SyncStatus.failed,
                operation: operation,
                failure: const AppFailure(message: 'File foto tidak ditemukan.'),
                changedExecutionIds: changed,
              );
            }
            await api.upload(
              operation.entityId,
              file,
              idempotencyKey: key,
              fileName: operation.fileName ?? p.basename(path),
              contentType: operation.contentType ?? 'image/jpeg',
            );
            final execution = await cache.loadExecution(operation.executionId);
            if (execution != null) {
              final matches = execution.items.where((item) => item.id == operation.entityId);
              if (matches.isNotEmpty) {
                await cache.saveExecution(
                  execution.withEvidenceCount(operation.entityId, matches.first.evidenceCount + 1),
                );
              }
            }
            await media.delete(path);
            changed.add(operation.executionId);
          case OutboxKind.finding:
            final finding = await executionApi.raiseFinding(
              operation.entityId,
              FindingDraft.fromJson(operation.payload),
            );
            final execution = await cache.loadExecution(operation.executionId);
            if (execution != null) {
              await cache.saveExecution(
                execution.withFinding(
                  operation.entityId,
                  AuditFindingRef(
                    id: finding.id,
                    findingNo: finding.findingNo,
                    status: finding.status,
                    title: finding.title,
                  ),
                ),
              );
            }
            changed.add(operation.executionId);
        }
        await queue.remove(operation.id);
      } on DioException catch (error) {
        final failure = AppFailure.fromDio(error);
        if (failure.isNetwork) {
          return SyncOutcome(
            status: SyncStatus.offline,
            changedExecutionIds: changed,
            failure: failure,
          );
        }
        if (failure.isUnauthorized) {
          return SyncOutcome(
            status: SyncStatus.unauthorized,
            changedExecutionIds: changed,
            failure: failure,
          );
        }
        if (operation.kind == OutboxKind.evidence &&
            failure.statusCode == 409 &&
            failure.message.contains('still being processed')) {
          return SyncOutcome(
            status: SyncStatus.transient,
            changedExecutionIds: changed,
            operation: operation,
            failure: failure,
          );
        }
        if (operation.kind == OutboxKind.finding &&
            failure.statusCode == 409 &&
            failure.message.toLowerCase().contains('already has a finding')) {
          final fresh = await executionApi.execution(operation.executionId);
          final matches = fresh.items.where((item) => item.id == operation.entityId);
          if (matches.isNotEmpty && matches.first.finding != null) {
            await cache.saveExecution(fresh);
            changed.add(operation.executionId);
            await queue.remove(operation.id);
            continue;
          }
        }
        await queue.markFailed(operation.id, failure.message);
        return SyncOutcome(
          status: SyncStatus.failed,
          operation: operation,
          failure: failure,
          changedExecutionIds: changed,
        );
      }
    }
    return SyncOutcome(status: SyncStatus.done, changedExecutionIds: changed);
  }
}
