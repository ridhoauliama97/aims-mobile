import 'package:dio/dio.dart';

import '../../core/http/app_failure.dart';
import '../api/audit_api.dart';
import '../cache/audit_cache.dart';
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
  });

  final OutboxQueue queue;
  final AuditExecutionApi executionApi;
  final AuditCache cache;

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
            final execution = await cache.loadExecution(operation.executionId);
            if (execution != null) {
              await cache.saveExecution(execution.withResponse(operation.entityId, response));
            }
            changed.add(operation.executionId);
          case OutboxKind.evidence:
            await queue.markFailed(operation.id, 'Unggah bukti belum didukung di versi ini.');
            return SyncOutcome(
              status: SyncStatus.failed,
              operation: operation,
              failure: const AppFailure(message: 'Unggah bukti belum didukung di versi ini.'),
              changedExecutionIds: changed,
            );
          case OutboxKind.finding:
            await queue.markFailed(operation.id, 'Temuan belum didukung di versi ini.');
            return SyncOutcome(
              status: SyncStatus.failed,
              operation: operation,
              failure: const AppFailure(message: 'Temuan belum didukung di versi ini.'),
              changedExecutionIds: changed,
            );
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
