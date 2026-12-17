import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/audit_execution.dart';
import '../../data/outbox/outbox_operation.dart';
import '../../data/outbox/outbox_queue.dart';
import '../../data/outbox/sync_engine.dart';
import '../audits/checklist_controller.dart';
import '../audits/item_controller.dart';
import '../five_s/five_s_assessment_controller.dart';
import '../five_s/widgets/five_s_evidence_strip.dart';
import '../p3/p3_assessment_controller.dart';
import '../p3/widgets/p3_evidence_strip.dart';
import '../capa/capa_detail_controller.dart';
import '../capa/widgets/capa_evidence_strip.dart';
import '../capa/widgets/finding_evidence_strip.dart';
import '../session/session_controller.dart';

class SyncState {
  const SyncState({
    this.syncing = false,
    this.pending = 0,
    this.pendingItemIds = const {},
    this.pendingRespondItemIds = const {},
    this.pendingFindingItemIds = const {},
    this.pendingP3ItemIds = const {},
    this.pendingCapaIds = const {},
    this.lastStatus = SyncStatus.idle,
    this.failure,
  });

  final bool syncing;
  final int pending;
  final Set<String> pendingItemIds;
  final Set<String> pendingRespondItemIds;
  final Set<String> pendingFindingItemIds;
  final Set<String> pendingP3ItemIds;
  final Set<String> pendingCapaIds;
  final SyncStatus lastStatus;
  final AppFailure? failure;

  SyncState copyWith({
    bool? syncing,
    int? pending,
    Set<String>? pendingItemIds,
    Set<String>? pendingRespondItemIds,
    Set<String>? pendingFindingItemIds,
    Set<String>? pendingP3ItemIds,
    Set<String>? pendingCapaIds,
    SyncStatus? lastStatus,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return SyncState(
      syncing: syncing ?? this.syncing,
      pending: pending ?? this.pending,
      pendingItemIds: pendingItemIds ?? this.pendingItemIds,
      pendingRespondItemIds: pendingRespondItemIds ?? this.pendingRespondItemIds,
      pendingFindingItemIds: pendingFindingItemIds ?? this.pendingFindingItemIds,
      pendingP3ItemIds: pendingP3ItemIds ?? this.pendingP3ItemIds,
      pendingCapaIds: pendingCapaIds ?? this.pendingCapaIds,
      lastStatus: lastStatus ?? this.lastStatus,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class SyncController extends Notifier<SyncState> {
  bool _disposed = false;
  Timer? _retryTimer;

  @override
  SyncState build() {
    // Riverpod reuses the notifier across rebuilds, so re-arm the flag that
    // ref.onDispose set for the previous build.
    _disposed = false;
    final queue = ref.watch(outboxQueueProvider);
    final monitor = ref.watch(connectivityMonitorProvider);
    unawaited(_load(queue));
    final subscription = monitor.onOnline.listen((online) {
      if (online) {
        unawaited(syncNow());
      }
    });
    ref.onDispose(() {
      _disposed = true;
      _retryTimer?.cancel();
      subscription.cancel();
    });
    return const SyncState();
  }

  Future<SyncOutcome?> syncNow() async {
    if (_disposed || state.syncing) {
      return null;
    }
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      return null;
    }
    final engine = ref.read(syncEngineProvider);
    final queue = ref.read(outboxQueueProvider);
    if (engine == null || queue == null) {
      return null;
    }
    await queue.ensureLoaded();
    if (_disposed) {
      return null;
    }
    final fiveSEvidenceItems = queue.operations
        .where(
          (operation) =>
              operation.module == OutboxModule.fiveS &&
              operation.kind == OutboxKind.evidence,
        )
        .map((operation) => operation.entityId)
        .toSet();
    final p3EvidenceItems = queue.operations
        .where(
          (operation) =>
              operation.module == OutboxModule.p3 &&
              operation.kind == OutboxKind.evidence,
        )
        .map((operation) => operation.entityId)
        .toSet();
    final capaEvidenceIds = queue.operations
        .where(
          (operation) =>
              operation.module == OutboxModule.capa &&
              operation.kind == OutboxKind.evidence,
        )
        .map((operation) => operation.entityId)
        .toSet();
    final findingEvidenceIds = queue.operations
        .where(
          (operation) =>
              operation.module == OutboxModule.finding &&
              operation.kind == OutboxKind.evidence,
        )
        .map((operation) => operation.entityId)
        .toSet();

    state = state.copyWith(
      syncing: true,
      pending: queue.pendingCount,
      pendingItemIds: _itemIds(queue, null),
      pendingRespondItemIds: _itemIds(queue, OutboxKind.respond),
      pendingFindingItemIds: _itemIds(queue, OutboxKind.finding),
      pendingP3ItemIds: _itemIds(queue, OutboxKind.p3Item),
      pendingCapaIds: _itemIds(queue, OutboxKind.capaField),
      clearFailure: true,
    );

    SyncOutcome? outcome;
    try {
      outcome = await engine.flush(
        shouldContinue: () =>
            !_disposed && ref.read(currentUserIdProvider) == userId,
      );
    } catch (error, stackTrace) {
      debugPrint('Sync failed: $error\n$stackTrace');
      outcome = const SyncOutcome(
        status: SyncStatus.failed,
        failure: AppFailure(message: 'Sinkronisasi gagal. Coba lagi.'),
      );
    } finally {
      if (!_disposed) {
        await queue.ensureLoaded();
        state = SyncState(
          syncing: false,
          pending: queue.pendingCount,
          pendingItemIds: _itemIds(queue, null),
          pendingRespondItemIds: _itemIds(queue, OutboxKind.respond),
          pendingFindingItemIds: _itemIds(queue, OutboxKind.finding),
      pendingP3ItemIds: _itemIds(queue, OutboxKind.p3Item),
      pendingCapaIds: _itemIds(queue, OutboxKind.capaField),
          lastStatus: outcome?.status ?? SyncStatus.failed,
          failure: outcome?.failure,
        );
      }
    }

    if (_disposed) {
      return outcome;
    }
    for (final executionId in outcome.changedExecutionIds) {
      ref.invalidate(checklistControllerProvider(executionId));
    }
    for (final assessmentId in outcome.changedFiveSAssessmentIds) {
      ref.invalidate(fiveSAssessmentControllerProvider(assessmentId));
    }
    for (final assessmentId in outcome.changedP3AssessmentIds) {
      ref.invalidate(p3AssessmentControllerProvider(assessmentId));
    }
    for (final capaId in outcome.changedCapaIds) {
      ref.invalidate(capaDetailControllerProvider(capaId));
    }
    // Only the item whose photo just uploaded needs a fresh evidence list.
    for (final itemId in fiveSEvidenceItems) {
      final stillPending = queue.operations.any(
        (operation) =>
            operation.module == OutboxModule.fiveS &&
            operation.kind == OutboxKind.evidence &&
            operation.entityId == itemId,
      );
      if (!stillPending) {
        ref.invalidate(fiveSEvidenceListProvider(itemId));
      }
    }
    for (final itemId in p3EvidenceItems) {
      final stillPending = queue.operations.any(
        (operation) =>
            operation.module == OutboxModule.p3 &&
            operation.kind == OutboxKind.evidence &&
            operation.entityId == itemId,
      );
      if (!stillPending) {
        ref.invalidate(p3EvidenceListProvider(itemId));
      }
    }
    for (final capaId in capaEvidenceIds) {
      final stillPending = queue.operations.any(
        (operation) =>
            operation.module == OutboxModule.capa &&
            operation.kind == OutboxKind.evidence &&
            operation.entityId == capaId,
      );
      if (!stillPending) {
        ref.invalidate(capaEvidenceListProvider(capaId));
      }
    }
    for (final findingId in findingEvidenceIds) {
      final stillPending = queue.operations.any(
        (operation) =>
            operation.module == OutboxModule.finding &&
            operation.kind == OutboxKind.evidence &&
            operation.entityId == findingId,
      );
      if (!stillPending) {
        ref.invalidate(findingEvidenceListProvider(findingId));
      }
    }
    if (outcome.status == SyncStatus.unauthorized) {
      ref.read(sessionControllerProvider.notifier).forceLogout();
    }
    if (outcome.status == SyncStatus.done && queue.pendingCount > 0) {
      unawaited(syncNow());
    }
    if (outcome.status == SyncStatus.transient) {
      _scheduleRetry(const Duration(seconds: 5));
    } else if (outcome.status == SyncStatus.offline) {
      _scheduleRetry(const Duration(seconds: 20));
    }
    return outcome;
  }

  Future<void> retry(OutboxOperation operation) async {
    final queue = ref.read(outboxQueueProvider);
    if (queue == null) {
      return;
    }
    await queue.retry(operation.id);
    await syncNow();
  }

  Future<void> retryItem(String executionId, String itemId) async {
    final queue = ref.read(outboxQueueProvider);
    if (queue == null) {
      return;
    }
    final failed = queue.operations
        .where(
          (operation) =>
              operation.executionId == executionId &&
              operation.entityId == itemId &&
              operation.failed,
        )
        .toList(growable: false);
    for (final operation in failed) {
      await queue.retry(operation.id);
    }
    await syncNow();
  }

  Future<void> discard(OutboxOperation operation) async {
    final queue = ref.read(outboxQueueProvider);
    if (queue == null) {
      return;
    }
    final cache = ref.read(auditCacheProvider);
    final media = ref.read(mediaStorageProvider);
    if (operation.module == OutboxModule.fiveS) {
      if (operation.kind == OutboxKind.evidence && operation.mediaPath != null) {
        await media?.delete(operation.mediaPath!);
      }
      await queue.discard(operation.id);
      final repository = ref.read(fiveSRepositoryProvider);
      var refetchFailed = false;
      if (repository != null) {
        try {
          await repository.refreshAssessment(operation.executionId);
        } catch (_) {
          // Keep the cache when the refetch fails; the next refresh restores it.
          refetchFailed = true;
        }
      }
      ref.invalidate(fiveSAssessmentControllerProvider(operation.executionId));
      await syncNow();
      if (refetchFailed) {
        state = state.copyWith(
          failure: const AppFailure(
            message: 'Perubahan dibuang, tetapi data 5S gagal dimuat ulang.',
          ),
        );
      }
      return;
    }
    if (operation.module == OutboxModule.p3) {
      if (operation.kind == OutboxKind.evidence && operation.mediaPath != null) {
        await media?.delete(operation.mediaPath!);
      }
      await queue.discard(operation.id);
      var refetchFailed = false;
      final repository = ref.read(p3RepositoryProvider);
      if (repository != null) {
        try {
          await repository.refreshAssessment(operation.executionId);
        } catch (_) {
          refetchFailed = true;
        }
      }
      ref.invalidate(p3AssessmentControllerProvider(operation.executionId));
      await syncNow();
      if (refetchFailed) {
        state = state.copyWith(
          failure: const AppFailure(
            message: 'Perubahan dibuang, tetapi data P3 gagal dimuat ulang.',
          ),
        );
      }
      return;
    }
    if (operation.module == OutboxModule.finding) {
      if (operation.kind == OutboxKind.evidence && operation.mediaPath != null) {
        await media?.delete(operation.mediaPath!);
      }
      await queue.discard(operation.id);
      ref.invalidate(findingEvidenceListProvider(operation.entityId));
      await syncNow();
      return;
    }
    if (operation.module == OutboxModule.capa) {
      if (operation.kind == OutboxKind.evidence && operation.mediaPath != null) {
        await media?.delete(operation.mediaPath!);
      }
      await queue.discard(operation.id);
      var refetchFailed = false;
      final repository = ref.read(capaRepositoryProvider);
      if (repository != null) {
        try {
          await repository.refreshDetail(operation.executionId);
        } catch (_) {
          refetchFailed = true;
        }
      }
      ref.invalidate(capaDetailControllerProvider(operation.executionId));
      await syncNow();
      if (refetchFailed) {
        state = state.copyWith(
          failure: const AppFailure(
            message: 'Perubahan dibuang, tetapi data CAPA gagal dimuat ulang.',
          ),
        );
      }
      return;
    }
    if (operation.kind == OutboxKind.respond) {
      final dependents = queue.operations
          .where(
            (item) =>
                item.executionId == operation.executionId &&
                item.entityId == operation.entityId,
          )
          .toList(growable: false);
      for (final dependent in dependents) {
        if (dependent.kind == OutboxKind.evidence && dependent.mediaPath != null) {
          await media?.delete(dependent.mediaPath!);
        }
      }
      if (cache != null) {
        final execution = await cache.loadExecution(operation.executionId);
        if (execution != null) {
          final previous = operation.payload['previous_response'];
          final restored = previous is Map
              ? execution.withResponse(
                  operation.entityId,
                  AuditResponse.fromJson(Map<String, dynamic>.from(previous)),
                )
              : execution.withoutResponse(operation.entityId);
          await cache.saveExecution(restored);
        }
      }
      ref.invalidate(checklistControllerProvider(operation.executionId));
      ref.invalidate(
        itemControllerProvider((
          executionId: operation.executionId,
          itemId: operation.entityId,
        )),
      );
    } else if (operation.kind == OutboxKind.evidence &&
        operation.mediaPath != null) {
      await media?.delete(operation.mediaPath!);
    }
    await queue.discard(operation.id);
    await syncNow();
  }

  Future<void> _load(OutboxQueue? queue) async {
    if (queue == null) {
      return;
    }
    await queue.ensureLoaded();
    if (_disposed) {
      return;
    }
    state = state.copyWith(
      pending: queue.pendingCount,
      pendingItemIds: _itemIds(queue, null),
      pendingRespondItemIds: _itemIds(queue, OutboxKind.respond),
      pendingFindingItemIds: _itemIds(queue, OutboxKind.finding),
      pendingP3ItemIds: _itemIds(queue, OutboxKind.p3Item),
      pendingCapaIds: _itemIds(queue, OutboxKind.capaField),
    );
  }

  void _scheduleRetry(Duration delay) {
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      if (!_disposed) {
        unawaited(syncNow());
      }
    });
  }

  Set<String> _itemIds(OutboxQueue queue, OutboxKind? kind) => queue.operations
      .where((operation) => kind == null || operation.kind == kind)
      .map((operation) => operation.entityId)
      .toSet();
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
