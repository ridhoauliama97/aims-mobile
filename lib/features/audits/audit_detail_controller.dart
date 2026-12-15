import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/audit_plan.dart';
import '../../data/models/audit_plan_draft.dart';
import '../../data/models/checklist_template.dart';
import 'audit_list_controller.dart';

class AuditDetailState {
  const AuditDetailState({
    required this.plan,
    this.starting = false,
    this.startError,
    this.refreshError,
    this.submitting = false,
    this.submitError,
    this.transitioning = false,
    this.transitionError,
  });

  final AuditPlanDetail plan;
  final bool starting;
  final AppFailure? startError;
  final AppFailure? refreshError;
  final bool submitting;
  final AppFailure? submitError;
  final bool transitioning;
  final AppFailure? transitionError;

  bool get canStart =>
      plan.execution == null && plan.actions.any((action) => action.actionCode == 'start');

  bool get canSchedule =>
      plan.actions.any((action) => action.actionCode == 'schedule');

  bool get canReschedule =>
      plan.actions.any((action) => action.actionCode == 'reschedule');

  bool get canCancel =>
      plan.actions.any((action) => action.actionCode == 'cancel');

  bool get canSubmit =>
      plan.execution != null && plan.actions.any((action) => action.actionCode == 'submit');

  bool get canBeginVerification =>
      plan.actions.any((action) => action.actionCode == 'begin_verification');

  bool get canVerify =>
      plan.actions.any((action) => action.actionCode == 'verify');

  bool get canReject =>
      plan.actions.any((action) => action.actionCode == 'reject');

  bool get canClose =>
      plan.actions.any((action) => action.actionCode == 'close');

  AuditDetailState copyWith({
    AuditPlanDetail? plan,
    bool? starting,
    AppFailure? startError,
    AppFailure? refreshError,
    bool clearStartError = false,
    bool clearRefreshError = false,
    bool? submitting,
    AppFailure? submitError,
    bool clearSubmitError = false,
    bool? transitioning,
    AppFailure? transitionError,
    bool clearTransitionError = false,
  }) {
    return AuditDetailState(
      plan: plan ?? this.plan,
      starting: starting ?? this.starting,
      startError: clearStartError ? null : (startError ?? this.startError),
      refreshError: clearRefreshError ? null : (refreshError ?? this.refreshError),
      submitting: submitting ?? this.submitting,
      submitError: clearSubmitError ? null : (submitError ?? this.submitError),
      transitioning: transitioning ?? this.transitioning,
      transitionError: clearTransitionError
          ? null
          : (transitionError ?? this.transitionError),
    );
  }
}

class AuditDetailController extends AsyncNotifier<AuditDetailState> {
  AuditDetailController(this.planId);

  final String planId;

  @override
  Future<AuditDetailState> build() async {
    final repository = ref.watch(auditPlanRepositoryProvider);
    if (repository == null) {
      throw StateError('Pengguna belum masuk.');
    }
    final cached = await repository.cachedDetail(planId);
    if (cached != null) {
      return AuditDetailState(plan: cached);
    }
    return AuditDetailState(plan: await repository.detail(planId));
  }

  Future<void> refresh() async {
    final repository = ref.read(auditPlanRepositoryProvider);
    if (repository == null) {
      return;
    }
    try {
      final plan = await repository.detail(planId);
      state = AsyncData(AuditDetailState(plan: plan));
    } on AppFailure catch (failure) {
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(refreshError: failure));
      }
    } catch (_) {
      // Keep the cached plan when a local write fails.
    }
  }

  Future<bool> schedule(AuditScheduleDraft schedule) async {
    final current = state.value;
    final repository = ref.read(auditPlanRepositoryProvider);
    if (current == null || repository == null) {
      return false;
    }
    state = AsyncData(
      current.copyWith(transitioning: true, clearTransitionError: true),
    );
    try {
      await repository.addSchedule(planId, schedule);
      await repository.transitionPlan(planId, 'schedule');
      final plan = await repository.detail(planId);
      state = AsyncData(AuditDetailState(plan: plan));
      await ref.read(auditListControllerProvider.notifier).refresh(silent: true);
      return true;
    } on AppFailure catch (failure) {
      await refresh();
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(transitioning: false, transitionError: failure),
      );
      return false;
    } catch (_) {
      await refresh();
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          transitioning: false,
          transitionError: const AppFailure(
            message: 'Jadwal audit gagal disimpan.',
          ),
        ),
      );
      return false;
    }
  }

  Future<String?> start({
    required String versionId,
    String? auditeeUnitId,
    String? comment,
  }) async {
    final current = state.value;
    final repository = ref.read(auditPlanRepositoryProvider);
    if (current == null || repository == null) {
      return null;
    }
    state = AsyncData(current.copyWith(starting: true, clearStartError: true));
    try {
      final plan = await repository.start(
        planId,
        versionId: versionId,
        auditeeUnitId: auditeeUnitId,
        comment: comment,
      );
      state = AsyncData(AuditDetailState(plan: plan));
      await ref.read(auditListControllerProvider.notifier).refresh(silent: true);
      return plan.execution?.id;
    } on AppFailure catch (failure) {
      state = AsyncData(current.copyWith(starting: false, startError: failure));
      return null;
    }
  }

  Future<bool> submit({String? comment}) async {
    final current = state.value;
    final repository = ref.read(auditPlanRepositoryProvider);
    if (current == null || repository == null) {
      return false;
    }
    state = AsyncData(current.copyWith(submitting: true, clearSubmitError: true));
    try {
      final plan = await repository.submit(planId, comment: comment);
      state = AsyncData(AuditDetailState(plan: plan));
      await ref.read(auditListControllerProvider.notifier).refresh(silent: true);
      return true;
    } on AppFailure catch (failure) {
      state = AsyncData(current.copyWith(submitting: false, submitError: failure));
      return false;
    }
  }

  Future<bool> transition(String action, {String? comment}) async {
    final current = state.value;
    final repository = ref.read(auditPlanRepositoryProvider);
    if (current == null || repository == null) {
      return false;
    }
    state = AsyncData(
      current.copyWith(transitioning: true, clearTransitionError: true),
    );
    try {
      await repository.transitionPlan(planId, action, comment: comment);
      final plan = await repository.detail(planId);
      state = AsyncData(AuditDetailState(plan: plan));
      await ref.read(auditListControllerProvider.notifier).refresh(silent: true);
      return true;
    } on AppFailure catch (failure) {
      await refresh();
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(transitioning: false, transitionError: failure),
      );
      return false;
    } catch (_) {
      await refresh();
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          transitioning: false,
          transitionError: const AppFailure(
            message: 'Tidak dapat memperbarui status audit.',
          ),
        ),
      );
      return false;
    }
  }

  Future<bool> approve() async {
    final status = state.value?.plan.summary.status;
    if (status == 'submitted' && !await transition('begin_verification')) {
      return false;
    }
    return transition('verify');
  }

  Future<bool> reject(String comment) async {
    final status = state.value?.plan.summary.status;
    if (status == 'submitted' && !await transition('begin_verification')) {
      return false;
    }
    return transition('reject', comment: comment);
  }

  void clearSubmitError() {
    final current = state.value;
    if (current?.submitError != null) {
      state = AsyncData(current!.copyWith(clearSubmitError: true));
    }
  }
}

String? autoSelectedVersion(List<ChecklistTemplate> templates) {
  final eligible = templates
      .where((template) => template.currentVersionId != null)
      .toList(growable: false);
  return eligible.length == 1 ? eligible.single.currentVersionId : null;
}

final auditDetailControllerProvider =
    AsyncNotifierProvider.family<AuditDetailController, AuditDetailState, String>(
      AuditDetailController.new,
    );
