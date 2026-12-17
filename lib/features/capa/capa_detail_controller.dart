import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/capa_detail.dart';
import '../../data/outbox/outbox_operation.dart';
import '../../data/outbox/outbox_queue.dart';
import '../session/session_controller.dart';
import '../sync/sync_controller.dart';
import 'capa_list_controller.dart';

class CapaDetailState {
  const CapaDetailState({
    required this.detail,
    this.refreshError,
    this.actionError,
    this.actionRefreshError,
    this.transitioning = false,
    this.actionUnknown = false,
  });

  final CapaDetail detail;
  final AppFailure? refreshError;
  final AppFailure? actionError;
  final AppFailure? actionRefreshError;
  final bool transitioning;
  final bool actionUnknown;

  CapaDetailState copyWith({
    CapaDetail? detail,
    AppFailure? refreshError,
    AppFailure? actionError,
    AppFailure? actionRefreshError,
    bool clearRefreshError = false,
    bool clearActionError = false,
    bool clearActionRefreshError = false,
    bool? transitioning,
    bool? actionUnknown,
  }) {
    return CapaDetailState(
      detail: detail ?? this.detail,
      refreshError: clearRefreshError
          ? null
          : (refreshError ?? this.refreshError),
      actionError: clearActionError ? null : (actionError ?? this.actionError),
      actionRefreshError: clearActionRefreshError
          ? null
          : (actionRefreshError ?? this.actionRefreshError),
      transitioning: transitioning ?? this.transitioning,
      actionUnknown: actionUnknown ?? this.actionUnknown,
    );
  }
}

bool capaCanUpdate(SessionState session) =>
    session is SessionAuthenticated &&
    session.profile.permissions.contains('corrective_actions:update');

class CapaDetailController extends AsyncNotifier<CapaDetailState> {
  CapaDetailController(this.capaId);

  final String capaId;

  @override
  Future<CapaDetailState> build() async {
    final repository = ref.watch(capaRepositoryProvider);
    if (repository == null) {
      throw StateError('Pengguna belum masuk.');
    }
    final cached = await repository.cachedDetail(capaId);
    if (cached != null) {
      return CapaDetailState(detail: cached);
    }
    return CapaDetailState(
      detail: await repository.refreshDetail(capaId),
    );
  }

  Future<void> refresh() async {
    final repository = ref.read(capaRepositoryProvider);
    if (repository == null) {
      return;
    }
    final queue = ref.read(outboxQueueProvider);
    await queue?.ensureLoaded();
    if (state.value != null && capaPendingCount(queue, capaId) > 0) {
      return;
    }
    try {
      final detail = await repository.refreshDetail(capaId);
      state = AsyncData(CapaDetailState(detail: detail));
    } on AppFailure catch (failure) {
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(refreshError: failure));
      }
    } catch (_) {
      // Keep the cached detail when a local write fails.
    }
  }

  Future<void> saveField(CapaFieldUpdate update) async {
    final current = state.value;
    final repository = ref.read(capaRepositoryProvider);
    final queue = ref.read(outboxQueueProvider);
    if (current == null || repository == null || queue == null) {
      return;
    }
    state = AsyncData(
      current.copyWith(
        detail: update.applyTo(current.detail),
        clearActionError: true,
      ),
    );
    try {
      await queue.enqueueCapaField(capaId, update.toJson());
      await repository.updateLocalFields(capaId, update);
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          actionError: const AppFailure(
            message: 'Gagal menyimpan perubahan lokal.',
          ),
        ),
      );
      return;
    }
    unawaited(ref.read(syncControllerProvider.notifier).syncNow());
  }

  Future<bool> addRootCause(
    String description, {
    String? method,
    bool isPrimary = false,
  }) async {
    final repository = ref.read(capaRepositoryProvider);
    final current = state.value;
    if (repository == null || current == null) {
      return false;
    }
    if (pendingCount() > 0) {
      state = AsyncData(
        current.copyWith(
          actionError: const AppFailure(
            message: 'Sinkronkan dulu sebelum melanjutkan.',
          ),
        ),
      );
      return false;
    }
    try {
      await repository.addRootCause(capaId, {
        'cause_description': description,
        'method': method,
        'is_primary': isPrimary,
      });
      await refresh();
      return true;
    } on AppFailure catch (failure) {
      state = AsyncData(current.copyWith(actionError: failure));
      return false;
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          actionError: const AppFailure(
            message: 'Gagal menambah akar masalah.',
          ),
        ),
      );
      return false;
    }
  }

  Future<bool> updateRootCause(
    String rootCauseId,
    String description, {
    String? method,
    bool isPrimary = false,
  }) async {
    final repository = ref.read(capaRepositoryProvider);
    final current = state.value;
    if (repository == null || current == null) {
      return false;
    }
    if (pendingCount() > 0) {
      state = AsyncData(
        current.copyWith(
          actionError: const AppFailure(
            message: 'Sinkronkan dulu sebelum melanjutkan.',
          ),
        ),
      );
      return false;
    }
    try {
      await repository.updateRootCause(capaId, rootCauseId, {
        'cause_description': description,
        'method': method,
        'is_primary': isPrimary,
      });
      await refresh();
      return true;
    } on AppFailure catch (failure) {
      state = AsyncData(current.copyWith(actionError: failure));
      return false;
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          actionError: const AppFailure(
            message: 'Gagal mengubah akar masalah.',
          ),
        ),
      );
      return false;
    }
  }

  Future<bool> deleteRootCause(String rootCauseId) async {
    final repository = ref.read(capaRepositoryProvider);
    final current = state.value;
    if (repository == null || current == null) {
      return false;
    }
    if (pendingCount() > 0) {
      state = AsyncData(
        current.copyWith(
          actionError: const AppFailure(
            message: 'Sinkronkan dulu sebelum melanjutkan.',
          ),
        ),
      );
      return false;
    }
    try {
      await repository.deleteRootCause(capaId, rootCauseId);
      await refresh();
      return true;
    } on AppFailure catch (failure) {
      state = AsyncData(current.copyWith(actionError: failure));
      return false;
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          actionError: const AppFailure(
            message: 'Gagal menghapus akar masalah.',
          ),
        ),
      );
      return false;
    }
  }

  Future<bool> changeDueDate(DateTime dueDate, String reason) async {
    final repository = ref.read(capaRepositoryProvider);
    final current = state.value;
    if (repository == null || current == null) {
      return false;
    }
    if (pendingCount() > 0) {
      state = AsyncData(
        current.copyWith(
          actionError: const AppFailure(
            message: 'Sinkronkan dulu sebelum melanjutkan.',
          ),
        ),
      );
      return false;
    }
    try {
      await repository.changeDueDate(capaId, dueDate, reason);
      await refresh();
      return true;
    } on AppFailure catch (failure) {
      state = AsyncData(current.copyWith(actionError: failure));
      return false;
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          actionError: const AppFailure(
            message: 'Gagal mengubah jatuh tempo.',
          ),
        ),
      );
      return false;
    }
  }

  Future<bool?> hasEvidence() async {
    final queue = ref.read(outboxQueueProvider);
    final pending = queue?.operations.any(
      (operation) =>
          operation.module == OutboxModule.capa &&
          operation.kind == OutboxKind.evidence &&
          operation.executionId == capaId,
    );
    if (pending == true) {
      return true;
    }
    final repository = ref.read(capaRepositoryProvider);
    if (repository == null) {
      return false;
    }
    try {
      final list = await repository.evidenceList(capaId);
      return list.isNotEmpty;
    } on AppFailure catch (failure) {
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(actionError: failure));
      }
      return null;
    }
  }

  Future<bool> recordEffectiveness({
    required bool isEffective,
    String? comment,
  }) async {
    final current = state.value;
    final repository = ref.read(capaRepositoryProvider);
    if (current == null || repository == null) {
      return false;
    }
    if (pendingCount() > 0) {
      state = AsyncData(
        current.copyWith(
          actionError: const AppFailure(
            message: 'Sinkronkan dulu sebelum melanjutkan.',
          ),
        ),
      );
      return false;
    }
    state = AsyncData(
      current.copyWith(transitioning: true, clearActionError: true),
    );
    try {
      final review = await repository.recordEffectiveness(
        capaId,
        isEffective: isEffective,
        comment: comment,
      );
      final optimistic = current.detail.withEffectivenessReview(review);
      try {
        final fresh = await repository.refreshDetail(capaId);
        state = AsyncData(CapaDetailState(detail: fresh));
      } catch (_) {
        state = AsyncData(
          CapaDetailState(
            detail: optimistic,
            actionRefreshError: const AppFailure(
              message: 'Perubahan tersimpan. Muat ulang detail.',
            ),
          ),
        );
      }
      await _refreshList();
      return true;
    } on AppFailure catch (failure) {
      try {
        final fresh = await repository.refreshDetail(capaId);
        if (fresh.effectivenessReviews.length >
            current.detail.effectivenessReviews.length) {
          state = AsyncData(CapaDetailState(detail: fresh));
          await _refreshList();
          return true;
        }
      } catch (_) {
        state = AsyncData(
          current.copyWith(
            transitioning: false,
            actionError: failure,
            actionUnknown: true,
          ),
        );
        return false;
      }
      state = AsyncData(
        current.copyWith(transitioning: false, actionError: failure),
      );
      return false;
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          transitioning: false,
          actionError: const AppFailure(
            message: 'Gagal menyimpan review efektivitas.',
          ),
        ),
      );
      return false;
    }
  }

  Future<bool> transition(String action, {String? comment}) async {
    final current = state.value;
    final repository = ref.read(capaRepositoryProvider);
    if (current == null || repository == null) {
      return false;
    }
    if (pendingCount() > 0) {
      state = AsyncData(
        current.copyWith(
          actionError: const AppFailure(
            message: 'Sinkronkan dulu sebelum melanjutkan.',
          ),
        ),
      );
      return false;
    }
    final startingStatus = current.detail.status;
    state = AsyncData(
      current.copyWith(
        transitioning: true,
        clearActionError: true,
        clearActionRefreshError: true,
        actionUnknown: false,
      ),
    );
    try {
      final row = await repository.transition(
        capaId,
        action,
        comment: comment,
      );
      final optimistic = current.detail.mergeSummary(row);
      state = AsyncData(CapaDetailState(detail: optimistic));
      try {
        final fresh = await repository.refreshDetail(capaId);
        state = AsyncData(CapaDetailState(detail: fresh));
      } catch (_) {
        state = AsyncData(
          CapaDetailState(
            detail: optimistic,
            actionRefreshError: const AppFailure(
              message: 'Perubahan tersimpan. Muat ulang detail.',
            ),
          ),
        );
      }
      await _refreshList();
      return true;
    } on AppFailure catch (failure) {
      try {
        final fresh = await repository.refreshDetail(capaId);
        if (fresh.status != startingStatus) {
          state = AsyncData(CapaDetailState(detail: fresh));
          await _refreshList();
          return true;
        }
      } catch (_) {
        state = AsyncData(
          current.copyWith(
            transitioning: false,
            actionError: failure,
            actionUnknown: true,
          ),
        );
        return false;
      }
      state = AsyncData(
        current.copyWith(transitioning: false, actionError: failure),
      );
      return false;
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          transitioning: false,
          actionError: const AppFailure(
            message: 'Aksi gagal. Coba lagi.',
          ),
        ),
      );
      return false;
    }
  }

  Future<void> _refreshList() async {
    await ref.read(capaListControllerProvider.notifier).refresh(silent: true);
  }

  int pendingCount() =>
      capaPendingCount(ref.read(outboxQueueProvider), capaId);
}

int capaPendingCount(OutboxQueue? queue, String capaId) {
  return queue?.operations
          .where(
            (operation) =>
                operation.module == OutboxModule.capa &&
                operation.executionId == capaId,
          )
          .length ??
      0;
}

final capaDetailControllerProvider =
    AsyncNotifierProvider.family<
      CapaDetailController,
      CapaDetailState,
      String
    >(CapaDetailController.new);
