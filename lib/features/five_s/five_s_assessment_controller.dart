import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/five_s_assessment.dart';
import '../../data/models/five_s_item.dart';
import '../../data/outbox/outbox_operation.dart';
import '../../data/outbox/outbox_queue.dart';
import '../sync/sync_controller.dart';
import 'five_s_calculate_guard.dart';
import 'five_s_list_controller.dart';
import 'five_s_schedule_controller.dart';

class FiveSAssessmentState {
  const FiveSAssessmentState({
    required this.assessment,
    this.refreshError,
    this.transitionError,
    this.transitioning = false,
  });

  final FiveSAssessment assessment;
  final AppFailure? refreshError;
  final AppFailure? transitionError;
  final bool transitioning;

  FiveSAssessmentState copyWith({
    FiveSAssessment? assessment,
    AppFailure? refreshError,
    AppFailure? transitionError,
    bool clearRefreshError = false,
    bool clearTransitionError = false,
    bool? transitioning,
  }) {
    return FiveSAssessmentState(
      assessment: assessment ?? this.assessment,
      refreshError: clearRefreshError
          ? null
          : (refreshError ?? this.refreshError),
      transitionError: clearTransitionError
          ? null
          : (transitionError ?? this.transitionError),
      transitioning: transitioning ?? this.transitioning,
    );
  }
}

class FiveSAssessmentController extends AsyncNotifier<FiveSAssessmentState> {
  FiveSAssessmentController(this.assessmentId);

  final String assessmentId;

  @override
  Future<FiveSAssessmentState> build() async {
    final repository = ref.watch(fiveSRepositoryProvider);
    if (repository == null) {
      throw StateError('Pengguna belum masuk.');
    }
    final cached = await repository.cachedAssessment(assessmentId);
    if (cached != null) {
      return FiveSAssessmentState(assessment: cached);
    }
    return FiveSAssessmentState(
      assessment: await repository.refreshAssessment(assessmentId),
    );
  }

  Future<void> refresh() async {
    final repository = ref.read(fiveSRepositoryProvider);
    if (repository == null) {
      return;
    }
    final queue = ref.read(outboxQueueProvider);
    await queue?.ensureLoaded();
    // Local edits win until the outbox is clean; a refresh must not hide them.
    if (state.value != null &&
        fiveSPendingCount(queue, assessmentId) > 0) {
      return;
    }
    try {
      final assessment = await repository.refreshAssessment(assessmentId);
      state = AsyncData(FiveSAssessmentState(assessment: assessment));
    } on AppFailure catch (failure) {
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(refreshError: failure));
      }
    } catch (_) {
      // Keep the cached assessment when a local write fails.
    }
  }

  Future<void> saveItem(String itemId, FiveSItemUpdate update) async {
    final current = state.value;
    final repository = ref.read(fiveSRepositoryProvider);
    final queue = ref.read(outboxQueueProvider);
    if (current == null || repository == null || queue == null) {
      return;
    }
    // Update the visible state before persisting so guards see the typed value.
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
        clearTransitionError: true,
      ),
    );
    try {
      await queue.enqueueFiveSItem(assessmentId, itemId, update.toJson());
      await repository.updateLocalItem(assessmentId, itemId, update);
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          transitionError: const AppFailure(
            message: 'Gagal menyimpan perubahan lokal.',
          ),
        ),
      );
      return;
    }
    unawaited(ref.read(syncControllerProvider.notifier).syncNow());
  }

  Future<bool> assess() async {
    final current = state.value;
    final repository = ref.read(fiveSRepositoryProvider);
    final scheduleId = current?.assessment.fiveSScheduleId;
    if (current == null || repository == null || scheduleId == null) {
      return false;
    }
    if (pendingCount() > 0) {
      state = AsyncData(
        current.copyWith(
          transitionError: const AppFailure(
            message: 'Sinkronkan dulu sebelum melanjutkan.',
          ),
        ),
      );
      return false;
    }
    state = AsyncData(
      current.copyWith(transitioning: true, clearTransitionError: true),
    );
    try {
      await repository.assess(scheduleId);
      final fresh = await repository.refreshAssessment(assessmentId);
      state = AsyncData(FiveSAssessmentState(assessment: fresh));
      ref.invalidate(fiveSScheduleControllerProvider(scheduleId));
      ref.invalidate(fiveSListControllerProvider);
      return true;
    } on AppFailure catch (failure) {
      state = AsyncData(
        current.copyWith(transitioning: false, transitionError: failure),
      );
      return false;
    }
  }

  Future<bool> calculate() async {
    final current = state.value;
    final repository = ref.read(fiveSRepositoryProvider);
    final scheduleId = current?.assessment.fiveSScheduleId;
    if (current == null || repository == null || scheduleId == null) {
      return false;
    }
    if (calculateIssues(current.assessment).isNotEmpty) {
      return false;
    }
    if (pendingCount() > 0) {
      state = AsyncData(
        current.copyWith(
          transitionError: const AppFailure(
            message: 'Sinkronkan dulu sebelum melanjutkan.',
          ),
        ),
      );
      return false;
    }
    state = AsyncData(
      current.copyWith(transitioning: true, clearTransitionError: true),
    );
    try {
      await repository.calculate(scheduleId);
      final fresh = await repository.refreshAssessment(assessmentId);
      state = AsyncData(FiveSAssessmentState(assessment: fresh));
      ref.invalidate(fiveSScheduleControllerProvider(scheduleId));
      ref.invalidate(fiveSListControllerProvider);
      return true;
    } on AppFailure catch (failure) {
      state = AsyncData(
        current.copyWith(transitioning: false, transitionError: failure),
      );
      return false;
    }
  }

  List<FiveSCalculateIssue> guardIssues() {
    final assessment = state.value?.assessment;
    return assessment == null ? const [] : calculateIssues(assessment);
  }

  int pendingCount() =>
      fiveSPendingCount(ref.read(outboxQueueProvider), assessmentId);

  bool hasObservationData() {
    final assessment = state.value?.assessment;
    if (assessment == null) {
      return false;
    }
    return assessment.items.any(
      (item) =>
          (item.remarks?.trim().isNotEmpty ?? false) ||
          (item.objectiveEvidenceSummary?.trim().isNotEmpty ?? false) ||
          item.evidenceCount > 0,
    );
  }
}

int fiveSPendingCount(OutboxQueue? queue, String assessmentId) {
  return queue?.operations
          .where(
            (operation) =>
                operation.module == OutboxModule.fiveS &&
                operation.executionId == assessmentId,
          )
          .length ??
      0;
}

final fiveSAssessmentControllerProvider =
    AsyncNotifierProvider.family<
      FiveSAssessmentController,
      FiveSAssessmentState,
      String
    >(FiveSAssessmentController.new);
