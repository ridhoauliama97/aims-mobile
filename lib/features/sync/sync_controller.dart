import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/outbox/outbox_queue.dart';
import '../../data/outbox/sync_engine.dart';
import '../audits/checklist_controller.dart';
import '../session/session_controller.dart';

class SyncState {
  const SyncState({
    this.syncing = false,
    this.pending = 0,
    this.pendingItemIds = const {},
    this.lastStatus = SyncStatus.idle,
    this.failure,
  });

  final bool syncing;
  final int pending;
  final Set<String> pendingItemIds;
  final SyncStatus lastStatus;
  final AppFailure? failure;

  SyncState copyWith({
    bool? syncing,
    int? pending,
    Set<String>? pendingItemIds,
    SyncStatus? lastStatus,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return SyncState(
      syncing: syncing ?? this.syncing,
      pending: pending ?? this.pending,
      pendingItemIds: pendingItemIds ?? this.pendingItemIds,
      lastStatus: lastStatus ?? this.lastStatus,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class SyncController extends Notifier<SyncState> {
  bool _disposed = false;

  @override
  SyncState build() {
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
      subscription.cancel();
    });
    return const SyncState();
  }

  Future<void> syncNow() async {
    if (_disposed || state.syncing || ref.read(currentUserIdProvider) == null) {
      return;
    }
    final engine = ref.read(syncEngineProvider);
    final queue = ref.read(outboxQueueProvider);
    if (engine == null || queue == null) {
      return;
    }
    state = state.copyWith(syncing: true, clearFailure: true);
    final outcome = await engine.flush();
    if (_disposed) {
      return;
    }
    await queue.ensureLoaded();
    if (_disposed) {
      return;
    }
    state = SyncState(
      syncing: false,
      pending: queue.pendingCount,
      pendingItemIds: _itemIds(queue),
      lastStatus: outcome.status,
      failure: outcome.failure,
    );
    for (final executionId in outcome.changedExecutionIds) {
      ref.invalidate(checklistControllerProvider(executionId));
    }
    if (outcome.status == SyncStatus.unauthorized) {
      ref.read(sessionControllerProvider.notifier).forceLogout();
    }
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
      pendingItemIds: _itemIds(queue),
    );
  }

  Set<String> _itemIds(OutboxQueue queue) =>
      queue.operations.map((operation) => operation.entityId).toSet();
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
