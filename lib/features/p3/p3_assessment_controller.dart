import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/p3_assessment.dart';
import '../../data/models/p3_item.dart';
import '../../data/outbox/outbox_operation.dart';
import '../../data/outbox/outbox_queue.dart';
import '../sync/sync_controller.dart';
import 'p3_list_controller.dart';
import 'p3_schedule_controller.dart';
import 'p3_submit_guard.dart';

class P3AssessmentState {
  const P3AssessmentState({
    required this.assessment,
    this.refreshError,
    this.submitError,
    this.submitRefreshError,
    this.submitting = false,
    this.submitUnknown = false,
  });

  final P3Assessment assessment;
  final AppFailure? refreshError;
  final AppFailure? submitError;
  final AppFailure? submitRefreshError;
  final bool submitting;
  final bool submitUnknown;

  P3AssessmentState copyWith({
    P3Assessment? assessment,
    AppFailure? refreshError,
    AppFailure? submitError,
    AppFailure? submitRefreshError,
    bool clearRefreshError = false,
    bool clearSubmitError = false,
    bool clearSubmitRefreshError = false,
    bool? submitting,
    bool? submitUnknown,
  }) {
    return P3AssessmentState(
      assessment: assessment ?? this.assessment,
      refreshError: clearRefreshError
          ? null
          : (refreshError ?? this.refreshError),
      submitError: clearSubmitError ? null : (submitError ?? this.submitError),
      submitRefreshError: clearSubmitRefreshError
          ? null
          : (submitRefreshError ?? this.submitRefreshError),
      submitting: submitting ?? this.submitting,
      submitUnknown: submitUnknown ?? this.submitUnknown,
    );
  }
}

class P3AssessmentController extends AsyncNotifier<P3AssessmentState> {
  P3AssessmentController(this.assessmentId);

  final String assessmentId;

  @override
  Future<P3AssessmentState> build() async {
    final repository = ref.watch(p3RepositoryProvider);
    if (repository == null) {
      throw StateError('Pengguna belum masuk.');
    }
    final cached = await repository.cachedAssessment(assessmentId);
    if (cached != null) {
      return P3AssessmentState(assessment: cached);
    }
    return P3AssessmentState(
      assessment: await repository.refreshAssessment(assessmentId),
    );
  }

  Future<void> refresh() async {
    final repository = ref.read(p3RepositoryProvider);
    if (repository == null) {
      return;
    }
    final queue = ref.read(outboxQueueProvider);
    await queue?.ensureLoaded();
    // Local edits win until the outbox is clean; a refresh must not hide them.
    if (state.value != null &&
        p3PendingCount(queue, assessmentId) > 0) {
      return;
    }
    try {
      final assessment = await repository.refreshAssessment(assessmentId);
      state = AsyncData(P3AssessmentState(assessment: assessment));
    } on AppFailure catch (failure) {
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(refreshError: failure));
      }
    } catch (_) {
      // Keep the cached assessment when a local write fails.
    }
  }

  Future<void> saveItem(String itemId, P3ItemUpdate update) async {
    final current = state.value;
    final repository = ref.read(p3RepositoryProvider);
    final queue = ref.read(outboxQueueProvider);
    if (current == null || repository == null || queue == null) {
      return;
    }
    final matches = current.assessment.items.where(
      (candidate) => candidate.id == itemId,
    );
    if (matches.isEmpty) {
      return;
    }
    final item = matches.first;
    state = AsyncData(
      current.copyWith(
        assessment: current.assessment.withItem(update.applyTo(item)),
        clearSubmitError: true,
      ),
    );
    try {
      await queue.enqueueP3Item(assessmentId, itemId, update.toJson());
      await repository.updateLocalItem(assessmentId, itemId, update);
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          submitError: const AppFailure(
            message: 'Gagal menyimpan perubahan lokal.',
          ),
        ),
      );
      return;
    }
    unawaited(ref.read(syncControllerProvider.notifier).syncNow());
  }

  int pendingCount() =>
      p3PendingCount(ref.read(outboxQueueProvider), assessmentId);

  List<P3SubmitIssue> guardIssues() {
    final assessment = state.value?.assessment;
    return assessment == null ? const [] : p3SubmitIssues(assessment);
  }

  Future<bool> submit() async {
    final current = state.value;
    final repository = ref.read(p3RepositoryProvider);
    final scheduleId = current?.assessment.scheduleId;
    if (current == null || repository == null || scheduleId == null) {
      return false;
    }
    if (guardIssues().isNotEmpty) {
      return false;
    }
    if (pendingCount() > 0) {
      state = AsyncData(
        current.copyWith(
          submitError: const AppFailure(
            message: 'Sinkronkan dulu sebelum mengirim.',
          ),
        ),
      );
      return false;
    }
    state = AsyncData(
      current.copyWith(
        submitting: true,
        clearSubmitError: true,
        clearSubmitRefreshError: true,
        submitUnknown: false,
      ),
    );
    try {
      await repository.submit(scheduleId);
    } on AppFailure catch (failure) {
      // The request may have reached the server before the connection failed.
      try {
        final fresh = await repository.refreshAssessment(assessmentId);
        if (fresh.status != 'in_progress') {
          state = AsyncData(P3AssessmentState(assessment: fresh));
          await _refreshLists(scheduleId);
          return true;
        }
        state = AsyncData(
          current.copyWith(submitting: false, submitError: failure),
        );
        return false;
      } catch (_) {
        state = AsyncData(
          current.copyWith(
            submitting: false,
            submitError: failure,
            submitUnknown: true,
          ),
        );
        return false;
      }
    }
    final optimistic = current.assessment.withStatus('submitted');
    await repository.cacheAssessment(optimistic);
    state = AsyncData(P3AssessmentState(assessment: optimistic));
    try {
      final fresh = await repository.refreshAssessment(assessmentId);
      state = AsyncData(P3AssessmentState(assessment: fresh));
    } catch (_) {
      state = AsyncData(
        P3AssessmentState(
          assessment: optimistic,
          submitRefreshError: const AppFailure(
            message: 'Penilaian terkirim. Muat ulang untuk melihat skor.',
          ),
        ),
      );
    }
    await _refreshLists(scheduleId);
    return true;
  }

  Future<void> _refreshLists(String scheduleId) async {
    ref.invalidate(p3ScheduleControllerProvider(scheduleId));
    await ref.read(p3ListControllerProvider.notifier).refresh(silent: true);
  }
}

int p3PendingCount(OutboxQueue? queue, String assessmentId) {
  return queue?.operations
          .where(
            (operation) =>
                operation.module == OutboxModule.p3 &&
                operation.executionId == assessmentId,
          )
          .length ??
      0;
}

final p3AssessmentControllerProvider =
    AsyncNotifierProvider.family<
      P3AssessmentController,
      P3AssessmentState,
      String
    >(P3AssessmentController.new);
