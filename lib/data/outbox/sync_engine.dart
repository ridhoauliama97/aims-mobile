import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import '../../core/http/app_failure.dart';
import '../api/audit_api.dart';
import '../api/capa_api.dart';
import '../api/finding_api.dart';
import '../api/five_s_api.dart';
import '../api/p3_api.dart';
import '../cache/audit_cache.dart';
import '../cache/capa_cache.dart';
import '../cache/five_s_cache.dart';
import '../cache/p3_cache.dart';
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
    this.changedFiveSAssessmentIds = const {},
    this.changedP3AssessmentIds = const {},
    this.changedCapaIds = const {},
    this.changedFindingIds = const {},
    this.operation,
    this.failure,
  });

  final SyncStatus status;
  final Set<String> changedExecutionIds;
  final Set<String> changedFiveSAssessmentIds;
  final Set<String> changedP3AssessmentIds;
  final Set<String> changedCapaIds;
  final Set<String> changedFindingIds;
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
    this.fiveSApi,
    this.fiveSEvidenceApi,
    this.fiveSCache,
    this.p3Api,
    this.p3EvidenceApi,
    this.p3Cache,
    this.capaApi,
    this.capaEvidenceApi,
    this.capaCache,
    this.findingEvidenceApi,
  });

  final OutboxQueue queue;
  final AuditExecutionApi executionApi;
  final AuditCache cache;
  final EvidenceApi? evidenceApi;
  final MediaStorage? mediaStorage;
  final FiveSApi? fiveSApi;
  final FiveSEvidenceApi? fiveSEvidenceApi;
  final FiveSCache? fiveSCache;
  final P3Api? p3Api;
  final P3EvidenceApi? p3EvidenceApi;
  final P3Cache? p3Cache;
  final CapaApi? capaApi;
  final CapaEvidenceApi? capaEvidenceApi;
  final CapaCache? capaCache;
  final FindingEvidenceApi? findingEvidenceApi;

  Future<SyncOutcome> flush({bool Function()? shouldContinue}) async {
    bool alive() => shouldContinue?.call() ?? true;

    await queue.ensureLoaded();
    if (queue.operations.isEmpty) {
      return const SyncOutcome(status: SyncStatus.idle);
    }
    if (!alive()) {
      return const SyncOutcome(status: SyncStatus.idle);
    }
    final audit = await _flushAudit(alive);
    final fiveS = await _flushFiveS(alive);
    final p3 = await _flushP3(alive);
    final capa = await _flushCapa(alive);
    final finding = await _flushFinding(alive);
    return _merge(_merge(_merge(_merge(audit, fiveS), p3), capa), finding);
  }

  Future<SyncOutcome> _flushAudit(bool Function() alive) async {
    final operations = queue.operations
        .where((operation) => operation.module == OutboxModule.audit)
        .toList(growable: false);
    if (operations.isEmpty) {
      return const SyncOutcome(status: SyncStatus.idle);
    }
    final head = operations.first;
    if (head.failed) {
      return SyncOutcome(
        status: SyncStatus.failed,
        operation: head,
        failure: AppFailure(message: head.lastError ?? 'Sinkronisasi gagal.'),
      );
    }

    final changed = <String>{};
    for (final operation in operations) {
      if (!alive()) {
        return SyncOutcome(
          status: SyncStatus.idle,
          changedExecutionIds: changed,
        );
      }
      queue.markInFlight(operation.id);
      try {
        switch (operation.kind) {
          case OutboxKind.respond:
            final response = await executionApi.respond(
              operation.entityId,
              operation.payload['response'] as String,
              operation.payload['remarks'] as String?,
            );
            if (response.findingId != null) {
              try {
                final fresh = await executionApi.execution(operation.executionId);
                if (alive()) {
                  await cache.saveExecution(fresh);
                }
              } catch (_) {
                // The response is saved; the auto-created finding can be
                // refreshed on the next execution fetch.
              }
            } else {
              final execution = await cache.loadExecution(operation.executionId);
              if (execution != null) {
                await cache.saveExecution(
                  execution.withResponse(operation.entityId, response),
                );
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
            if (!alive()) {
              return SyncOutcome(
                status: SyncStatus.idle,
                changedExecutionIds: changed,
              );
            }
            final execution = await cache.loadExecution(operation.executionId);
            if (execution != null) {
              final matches = execution.items.where(
                (item) => item.id == operation.entityId,
              );
              if (matches.isNotEmpty) {
                await cache.saveExecution(
                  execution.withEvidenceCount(
                    operation.entityId,
                    matches.first.evidenceCount + 1,
                  ),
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
            if (!alive()) {
              return SyncOutcome(
                status: SyncStatus.idle,
                changedExecutionIds: changed,
              );
            }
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

          case OutboxKind.fiveSItem:
          case OutboxKind.p3Item:
          case OutboxKind.capaField:
            continue;
        }

        if (!alive()) {
          return SyncOutcome(
            status: SyncStatus.idle,
            changedExecutionIds: changed,
          );
        }
        await queue.remove(operation.id);
      } on AppFailure catch (failure) {
        final outcome = await _handleFailure(
          failure,
          operation,
          changed,
          alive,
        );
        if (outcome != null) {
          return outcome;
        }
      } on DioException catch (error) {
        final outcome = await _handleFailure(
          AppFailure.fromDio(error),
          operation,
          changed,
          alive,
        );
        if (outcome != null) {
          return outcome;
        }
      } finally {
        queue.clearInFlight(operation.id);
      }
    }
    return SyncOutcome(status: SyncStatus.done, changedExecutionIds: changed);
  }

  Future<SyncOutcome> _flushFiveS(bool Function() alive) async {
    final operations = queue.operations
        .where((operation) => operation.module == OutboxModule.fiveS)
        .toList(growable: false);
    if (operations.isEmpty) {
      return const SyncOutcome(status: SyncStatus.idle);
    }
    final head = operations.first;
    if (head.failed) {
      return SyncOutcome(
        status: SyncStatus.failed,
        operation: head,
        failure: AppFailure(message: head.lastError ?? 'Sinkronisasi gagal.'),
      );
    }

    final changed = <String>{};
    for (final operation in operations) {
      if (!alive()) {
        return SyncOutcome(
          status: SyncStatus.idle,
          changedFiveSAssessmentIds: changed,
        );
      }
      queue.markInFlight(operation.id);
      try {
        switch (operation.kind) {
          case OutboxKind.fiveSItem:
            final api = fiveSApi;
            final cache = fiveSCache;
            if (api == null || cache == null) {
              await queue.markFailed(
                operation.id,
                'Sinkronisasi 5S belum tersedia.',
              );
              return SyncOutcome(
                status: SyncStatus.failed,
                operation: operation,
                failure: const AppFailure(
                  message: 'Sinkronisasi 5S belum tersedia.',
                ),
                changedFiveSAssessmentIds: changed,
              );
            }
            final item = await api.updateItem(
              operation.entityId,
              operation.payload,
            );
            if (!alive()) {
              return SyncOutcome(
                status: SyncStatus.idle,
                changedFiveSAssessmentIds: changed,
              );
            }
            final assessment = await cache.loadAssessment(operation.executionId);
            if (assessment != null) {
              // The item PATCH returns a bare DB row without criterion/domain,
              // so merge its scalars into the cached item instead of replacing it.
              final cachedItem = assessment.items.firstWhere(
                (candidate) => candidate.id == item.id,
                orElse: () => item,
              );
              await cache.saveAssessment(
                assessment.withItem(cachedItem.mergePatch(item)),
              );
            }
            changed.add(operation.executionId);

          case OutboxKind.evidence:
            final api = fiveSEvidenceApi;
            final media = mediaStorage;
            final cache = fiveSCache;
            final path = operation.mediaPath;
            final key = operation.idempotencyKey;
            if (api == null ||
                media == null ||
                cache == null ||
                path == null ||
                key == null) {
              await queue.markFailed(
                operation.id,
                'Bukti foto tidak dapat diunggah.',
              );
              return SyncOutcome(
                status: SyncStatus.failed,
                operation: operation,
                failure: const AppFailure(
                  message: 'Bukti foto tidak dapat diunggah.',
                ),
                changedFiveSAssessmentIds: changed,
              );
            }
            final file = await media.file(path);
            if (file == null) {
              await queue.markFailed(
                operation.id,
                'File foto tidak ditemukan.',
              );
              return SyncOutcome(
                status: SyncStatus.failed,
                operation: operation,
                failure: const AppFailure(
                  message: 'File foto tidak ditemukan.',
                ),
                changedFiveSAssessmentIds: changed,
              );
            }
            await api.upload(
              operation.entityId,
              file,
              idempotencyKey: key,
              fileName: operation.fileName ?? p.basename(path),
              contentType: operation.contentType ?? 'image/jpeg',
              role: operation.evidenceRole ?? 'evidence',
            );
            if (!alive()) {
              return SyncOutcome(
                status: SyncStatus.idle,
                changedFiveSAssessmentIds: changed,
              );
            }
            final assessment = await cache.loadAssessment(operation.executionId);
            if (assessment != null) {
              final matches = assessment.items.where(
                (item) => item.id == operation.entityId,
              );
              if (matches.isNotEmpty) {
                await cache.saveAssessment(
                  assessment.withEvidenceCount(
                    operation.entityId,
                    matches.first.evidenceCount + 1,
                  ),
                );
              }
            }
            await media.delete(path);
            changed.add(operation.executionId);

          case OutboxKind.respond:
          case OutboxKind.finding:
          case OutboxKind.p3Item:
          case OutboxKind.capaField:
            await queue.markFailed(
              operation.id,
              'Operasi 5S tidak dikenal.',
            );
            return SyncOutcome(
              status: SyncStatus.failed,
              operation: operation,
              failure: const AppFailure(message: 'Operasi 5S tidak dikenal.'),
              changedFiveSAssessmentIds: changed,
            );
        }

        if (!alive()) {
          return SyncOutcome(
            status: SyncStatus.idle,
            changedFiveSAssessmentIds: changed,
          );
        }
        await queue.remove(operation.id);
      } on AppFailure catch (failure) {
        final outcome = await _handleFailure(
          failure,
          operation,
          changed,
          alive,
        );
        if (outcome != null) {
          return SyncOutcome(
            status: outcome.status,
            changedExecutionIds: outcome.changedExecutionIds,
            changedFiveSAssessmentIds: changed,
            operation: outcome.operation,
            failure: outcome.failure,
          );
        }
      } on DioException catch (error) {
        final outcome = await _handleFailure(
          AppFailure.fromDio(error),
          operation,
          changed,
          alive,
        );
        if (outcome != null) {
          return SyncOutcome(
            status: outcome.status,
            changedExecutionIds: outcome.changedExecutionIds,
            changedFiveSAssessmentIds: changed,
            operation: outcome.operation,
            failure: outcome.failure,
          );
        }
      } finally {
        queue.clearInFlight(operation.id);
      }
    }
    return SyncOutcome(
      status: SyncStatus.done,
      changedFiveSAssessmentIds: changed,
    );
  }

  Future<SyncOutcome> _flushP3(bool Function() alive) async {
    final operations = queue.operations
        .where((operation) => operation.module == OutboxModule.p3)
        .toList(growable: false);
    if (operations.isEmpty) {
      return const SyncOutcome(status: SyncStatus.idle);
    }
    final head = operations.first;
    if (head.failed) {
      return SyncOutcome(
        status: SyncStatus.failed,
        operation: head,
        failure: AppFailure(message: head.lastError ?? 'Sinkronisasi gagal.'),
      );
    }

    final changed = <String>{};
    for (final operation in operations) {
      if (!alive()) {
        return SyncOutcome(
          status: SyncStatus.idle,
          changedP3AssessmentIds: changed,
        );
      }
      queue.markInFlight(operation.id);
      try {
        switch (operation.kind) {
          case OutboxKind.p3Item:
            final api = p3Api;
            final cache = p3Cache;
            if (api == null || cache == null) {
              await queue.markFailed(
                operation.id,
                'Sinkronisasi P3 belum tersedia.',
              );
              return SyncOutcome(
                status: SyncStatus.failed,
                operation: operation,
                failure: const AppFailure(
                  message: 'Sinkronisasi P3 belum tersedia.',
                ),
                changedP3AssessmentIds: changed,
              );
            }
            final item = await api.updateItem(
              operation.entityId,
              operation.payload,
            );
            if (!alive()) {
              return SyncOutcome(
                status: SyncStatus.idle,
                changedP3AssessmentIds: changed,
              );
            }
            final assessment = await cache.loadAssessment(operation.executionId);
            if (assessment != null) {
              // The item PATCH returns a bare DB row without criterion/domain,
              // so merge its scalars into the cached item instead of replacing it.
              final cachedItem = assessment.items.firstWhere(
                (candidate) => candidate.id == item.id,
                orElse: () => item,
              );
              await cache.saveAssessment(
                assessment.withItem(cachedItem.mergePatch(item)),
              );
            }
            changed.add(operation.executionId);

          case OutboxKind.evidence:
            final api = p3EvidenceApi;
            final media = mediaStorage;
            final cache = p3Cache;
            final path = operation.mediaPath;
            final key = operation.idempotencyKey;
            if (api == null ||
                media == null ||
                cache == null ||
                path == null ||
                key == null) {
              await queue.markFailed(
                operation.id,
                'Bukti foto tidak dapat diunggah.',
              );
              return SyncOutcome(
                status: SyncStatus.failed,
                operation: operation,
                failure: const AppFailure(
                  message: 'Bukti foto tidak dapat diunggah.',
                ),
                changedP3AssessmentIds: changed,
              );
            }
            final file = await media.file(path);
            if (file == null) {
              await queue.markFailed(
                operation.id,
                'File foto tidak ditemukan.',
              );
              return SyncOutcome(
                status: SyncStatus.failed,
                operation: operation,
                failure: const AppFailure(
                  message: 'File foto tidak ditemukan.',
                ),
                changedP3AssessmentIds: changed,
              );
            }
            await api.upload(
              operation.entityId,
              file,
              idempotencyKey: key,
              fileName: operation.fileName ?? p.basename(path),
              contentType: operation.contentType ?? 'image/jpeg',
              role: operation.evidenceRole ?? 'evidence',
            );
            if (!alive()) {
              return SyncOutcome(
                status: SyncStatus.idle,
                changedP3AssessmentIds: changed,
              );
            }
            final assessment = await cache.loadAssessment(operation.executionId);
            if (assessment != null) {
              final matches = assessment.items.where(
                (item) => item.id == operation.entityId,
              );
              if (matches.isNotEmpty) {
                await cache.saveAssessment(
                  assessment.withEvidenceCount(
                    operation.entityId,
                    matches.first.evidenceCount + 1,
                  ),
                );
              }
            }
            await media.delete(path);
            changed.add(operation.executionId);

          case OutboxKind.respond:
          case OutboxKind.finding:
          case OutboxKind.fiveSItem:
          case OutboxKind.capaField:
            await queue.markFailed(
              operation.id,
              'Operasi P3 tidak dikenal.',
            );
            return SyncOutcome(
              status: SyncStatus.failed,
              operation: operation,
              failure: const AppFailure(message: 'Operasi P3 tidak dikenal.'),
              changedP3AssessmentIds: changed,
            );
        }

        if (!alive()) {
          return SyncOutcome(
            status: SyncStatus.idle,
            changedP3AssessmentIds: changed,
          );
        }
        await queue.remove(operation.id);
      } on AppFailure catch (failure) {
        final outcome = await _handleFailure(
          failure,
          operation,
          changed,
          alive,
        );
        if (outcome != null) {
          return SyncOutcome(
            status: outcome.status,
            changedExecutionIds: outcome.changedExecutionIds,
            changedP3AssessmentIds: changed,
            operation: outcome.operation,
            failure: outcome.failure,
          );
        }
      } on DioException catch (error) {
        final outcome = await _handleFailure(
          AppFailure.fromDio(error),
          operation,
          changed,
          alive,
        );
        if (outcome != null) {
          return SyncOutcome(
            status: outcome.status,
            changedExecutionIds: outcome.changedExecutionIds,
            changedP3AssessmentIds: changed,
            operation: outcome.operation,
            failure: outcome.failure,
          );
        }
      } finally {
        queue.clearInFlight(operation.id);
      }
    }
    return SyncOutcome(
      status: SyncStatus.done,
      changedP3AssessmentIds: changed,
    );
  }

  Future<SyncOutcome> _flushCapa(bool Function() alive) async {
    final operations = queue.operations
        .where((operation) => operation.module == OutboxModule.capa)
        .toList(growable: false);
    if (operations.isEmpty) {
      return const SyncOutcome(status: SyncStatus.idle);
    }
    final head = operations.first;
    if (head.failed) {
      return SyncOutcome(
        status: SyncStatus.failed,
        operation: head,
        failure: AppFailure(message: head.lastError ?? 'Sinkronisasi gagal.'),
      );
    }

    final changed = <String>{};
    for (final operation in operations) {
      if (!alive()) {
        return SyncOutcome(
          status: SyncStatus.idle,
          changedCapaIds: changed,
        );
      }
      queue.markInFlight(operation.id);
      try {
        switch (operation.kind) {
          case OutboxKind.capaField:
            final api = capaApi;
            final cache = capaCache;
            if (api == null || cache == null) {
              await queue.markFailed(
                operation.id,
                'Sinkronisasi CAPA belum tersedia.',
              );
              return SyncOutcome(
                status: SyncStatus.failed,
                operation: operation,
                failure: const AppFailure(
                  message: 'Sinkronisasi CAPA belum tersedia.',
                ),
                changedCapaIds: changed,
              );
            }
            final row = await api.updateFields(
              operation.entityId,
              operation.payload,
            );
            if (!alive()) {
              return SyncOutcome(
                status: SyncStatus.idle,
                changedCapaIds: changed,
              );
            }
            final detail = await cache.loadDetail(operation.executionId);
            if (detail != null) {
              await cache.saveDetail(detail.mergeSummary(row));
            }
            changed.add(operation.executionId);

          case OutboxKind.evidence:
            final api = capaEvidenceApi;
            final media = mediaStorage;
            final path = operation.mediaPath;
            final key = operation.idempotencyKey;
            if (api == null || media == null || path == null || key == null) {
              await queue.markFailed(
                operation.id,
                'Bukti foto tidak dapat diunggah.',
              );
              return SyncOutcome(
                status: SyncStatus.failed,
                operation: operation,
                failure: const AppFailure(
                  message: 'Bukti foto tidak dapat diunggah.',
                ),
                changedCapaIds: changed,
              );
            }
            final file = await media.file(path);
            if (file == null) {
              await queue.markFailed(
                operation.id,
                'File foto tidak ditemukan.',
              );
              return SyncOutcome(
                status: SyncStatus.failed,
                operation: operation,
                failure: const AppFailure(
                  message: 'File foto tidak ditemukan.',
                ),
                changedCapaIds: changed,
              );
            }
            await api.upload(
              operation.entityId,
              file,
              idempotencyKey: key,
              fileName: operation.fileName ?? p.basename(path),
              contentType: operation.contentType ?? 'image/jpeg',
              role: operation.evidenceRole ?? 'evidence',
            );
            if (!alive()) {
              return SyncOutcome(
                status: SyncStatus.idle,
                changedCapaIds: changed,
              );
            }
            await media.delete(path);

          case OutboxKind.respond:
          case OutboxKind.finding:
          case OutboxKind.fiveSItem:
          case OutboxKind.p3Item:
            await queue.markFailed(
              operation.id,
              'Operasi CAPA tidak dikenal.',
            );
            return SyncOutcome(
              status: SyncStatus.failed,
              operation: operation,
              failure: const AppFailure(message: 'Operasi CAPA tidak dikenal.'),
              changedCapaIds: changed,
            );
        }

        if (!alive()) {
          return SyncOutcome(
            status: SyncStatus.idle,
            changedCapaIds: changed,
          );
        }
        await queue.remove(operation.id);
      } on AppFailure catch (failure) {
        final outcome = await _handleFailure(
          failure,
          operation,
          changed,
          alive,
        );
        if (outcome != null) {
          return SyncOutcome(
            status: outcome.status,
            changedExecutionIds: outcome.changedExecutionIds,
            changedCapaIds: changed,
            operation: outcome.operation,
            failure: outcome.failure,
          );
        }
      } on DioException catch (error) {
        final outcome = await _handleFailure(
          AppFailure.fromDio(error),
          operation,
          changed,
          alive,
        );
        if (outcome != null) {
          return SyncOutcome(
            status: outcome.status,
            changedExecutionIds: outcome.changedExecutionIds,
            changedCapaIds: changed,
            operation: outcome.operation,
            failure: outcome.failure,
          );
        }
      } finally {
        queue.clearInFlight(operation.id);
      }
    }
    return SyncOutcome(
      status: SyncStatus.done,
      changedCapaIds: changed,
    );
  }

  Future<SyncOutcome> _flushFinding(bool Function() alive) async {
    final operations = queue.operations
        .where((operation) => operation.module == OutboxModule.finding)
        .toList(growable: false);
    if (operations.isEmpty) {
      return const SyncOutcome(status: SyncStatus.idle);
    }
    final head = operations.first;
    if (head.failed) {
      return SyncOutcome(
        status: SyncStatus.failed,
        operation: head,
        failure: AppFailure(message: head.lastError ?? 'Sinkronisasi gagal.'),
      );
    }

    final changed = <String>{};
    for (final operation in operations) {
      if (!alive()) {
        return SyncOutcome(
          status: SyncStatus.idle,
          changedFindingIds: changed,
        );
      }
      queue.markInFlight(operation.id);
      try {
        if (operation.kind != OutboxKind.evidence) {
          continue;
        }
        final api = findingEvidenceApi;
        final media = mediaStorage;
        final path = operation.mediaPath;
        final key = operation.idempotencyKey;
        if (api == null || media == null || path == null || key == null) {
          await queue.markFailed(
            operation.id,
            'Bukti foto tidak dapat diunggah.',
          );
          return SyncOutcome(
            status: SyncStatus.failed,
            operation: operation,
            failure: const AppFailure(
              message: 'Bukti foto tidak dapat diunggah.',
            ),
            changedFindingIds: changed,
          );
        }
        final file = await media.file(path);
        if (file == null) {
          await queue.markFailed(operation.id, 'File foto tidak ditemukan.');
          return SyncOutcome(
            status: SyncStatus.failed,
            operation: operation,
            failure: const AppFailure(message: 'File foto tidak ditemukan.'),
            changedFindingIds: changed,
          );
        }
        await api.upload(
          operation.entityId,
          file,
          idempotencyKey: key,
          fileName: operation.fileName ?? p.basename(path),
          contentType: operation.contentType ?? 'image/jpeg',
          role: operation.evidenceRole ?? 'evidence',
        );
        if (!alive()) {
          return SyncOutcome(
            status: SyncStatus.idle,
            changedFindingIds: changed,
          );
        }
        await media.delete(path);
        changed.add(operation.entityId);
        await queue.remove(operation.id);
      } on AppFailure catch (failure) {
        final outcome = await _handleFailure(
          failure,
          operation,
          changed,
          alive,
        );
        if (outcome != null) {
          return SyncOutcome(
            status: outcome.status,
            changedFindingIds: changed,
            operation: outcome.operation,
            failure: outcome.failure,
          );
        }
      } on DioException catch (error) {
        final outcome = await _handleFailure(
          AppFailure.fromDio(error),
          operation,
          changed,
          alive,
        );
        if (outcome != null) {
          return SyncOutcome(
            status: outcome.status,
            changedFindingIds: changed,
            operation: outcome.operation,
            failure: outcome.failure,
          );
        }
      } finally {
        queue.clearInFlight(operation.id);
      }
    }
    return SyncOutcome(status: SyncStatus.done, changedFindingIds: changed);
  }

  SyncOutcome _merge(SyncOutcome first, SyncOutcome second) {
    final changedAudit = {
      ...first.changedExecutionIds,
      ...second.changedExecutionIds,
    };
    final changedFiveS = {
      ...first.changedFiveSAssessmentIds,
      ...second.changedFiveSAssessmentIds,
    };
    final changedP3 = {
      ...first.changedP3AssessmentIds,
      ...second.changedP3AssessmentIds,
    };
    final changedCapa = {
      ...first.changedCapaIds,
      ...second.changedCapaIds,
    };
    final changedFinding = {
      ...first.changedFindingIds,
      ...second.changedFindingIds,
    };
    final source = _severity(first.status) >= _severity(second.status)
        ? first
        : second;
    return SyncOutcome(
      status: source.status,
      changedExecutionIds: changedAudit,
      changedFiveSAssessmentIds: changedFiveS,
      changedP3AssessmentIds: changedP3,
      changedCapaIds: changedCapa,
      changedFindingIds: changedFinding,
      operation: source.operation,
      failure: source.failure,
    );
  }

  int _severity(SyncStatus status) => switch (status) {
    SyncStatus.unauthorized => 6,
    SyncStatus.offline => 5,
    SyncStatus.transient => 4,
    SyncStatus.failed => 3,
    SyncStatus.done => 2,
    SyncStatus.idle => 1,
  };

  Future<SyncOutcome?> _handleFailure(
    AppFailure failure,
    OutboxOperation operation,
    Set<String> changed,
    bool Function() alive,
  ) async {
    if (!alive()) {
      return const SyncOutcome(status: SyncStatus.idle);
    }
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
    if (failure.isTransient) {
      return SyncOutcome(
        status: SyncStatus.transient,
        changedExecutionIds: changed,
        operation: operation,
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
    if (operation.module == OutboxModule.audit &&
        operation.kind == OutboxKind.finding &&
        failure.statusCode == 409 &&
        failure.message.toLowerCase().contains('already has a finding')) {
      try {
        final fresh = await executionApi.execution(operation.executionId);
        final matches = fresh.items.where(
          (item) => item.id == operation.entityId,
        );
        if (matches.isNotEmpty && matches.first.finding != null) {
          if (alive()) {
            await cache.saveExecution(fresh);
            changed.add(operation.executionId);
            await queue.remove(operation.id);
            return null;
          }
          return const SyncOutcome(status: SyncStatus.idle);
        }
      } catch (_) {
        // Fall through to a failed operation below.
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
