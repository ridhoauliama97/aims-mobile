import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/audit_plan.dart';
import '../../data/models/checklist_template.dart';

class AuditDetailState {
  const AuditDetailState({
    required this.plan,
    this.starting = false,
    this.startError,
    this.refreshError,
  });

  final AuditPlanDetail plan;
  final bool starting;
  final AppFailure? startError;
  final AppFailure? refreshError;

  bool get canStart =>
      plan.execution == null && plan.actions.any((action) => action.actionCode == 'start');

  AuditDetailState copyWith({
    AuditPlanDetail? plan,
    bool? starting,
    AppFailure? startError,
    AppFailure? refreshError,
    bool clearStartError = false,
    bool clearRefreshError = false,
  }) {
    return AuditDetailState(
      plan: plan ?? this.plan,
      starting: starting ?? this.starting,
      startError: clearStartError ? null : (startError ?? this.startError),
      refreshError: clearRefreshError ? null : (refreshError ?? this.refreshError),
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
      return plan.execution?.id;
    } on AppFailure catch (failure) {
      state = AsyncData(current.copyWith(starting: false, startError: failure));
      return null;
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
