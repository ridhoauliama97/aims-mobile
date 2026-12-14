import '../../core/http/app_failure.dart';
import '../api/audit_api.dart';
import '../cache/audit_cache.dart';
import '../models/audit_plan.dart';
import '../models/audit_plan_draft.dart';
import '../models/checklist_template.dart';
import '../models/page_result.dart';

class AuditPlanRepository {
  AuditPlanRepository(this._api, this._cache);

  final AuditPlanApi _api;
  final AuditCache _cache;

  Future<PageResult<AuditPlanSummary>?> cachedPlans() => _cache.loadPlans();

  Future<PageResult<AuditPlanSummary>> fetchFirstPage({bool mine = true}) async {
    final page = await mapDioFailure(() => _api.listPlans(mine: mine));
    await _cache.savePlans(page, append: false);
    return page;
  }

  Future<PageResult<AuditPlanSummary>> fetchNextPage(
    int page, {
    bool mine = true,
  }) async {
    final result = await mapDioFailure(() => _api.listPlans(page: page, mine: mine));
    await _cache.savePlans(result, append: true);
    return result;
  }

  Future<AuditPlanDetail> detail(String planId) async {
    try {
      final plan = await mapDioFailure(() => _api.detail(planId));
      await _cache.savePlan(plan);
      return plan;
    } on AppFailure catch (failure) {
      if (failure.isNetwork) {
        final cached = await _cache.loadPlan(planId);
        if (cached != null) {
          return cached;
        }
      }
      rethrow;
    }
  }

  Future<AuditPlanDetail?> cachedDetail(String planId) => _cache.loadPlan(planId);

  Future<AuditPlanDetail> createPlan(AuditPlanDraft draft) =>
      mapDioFailure(() => _api.createPlan(draft));

  Future<void> addScope(String planId, AuditScopeDraft draft) =>
      mapDioFailure(() => _api.addScope(planId, draft));

  Future<void> addAuditor(String planId, AuditAuditorDraft draft) =>
      mapDioFailure(() => _api.addAuditor(planId, draft));

  Future<void> addSchedule(String planId, AuditScheduleDraft draft) =>
      mapDioFailure(() => _api.addSchedule(planId, draft));

  Future<void> transitionPlan(
    String planId,
    String action, {
    String? comment,
  }) => mapDioFailure(
    () => _api.transitionPlan(planId, action, comment: comment),
  );

  Future<AuditPlanDetail> createStartable(
    AuditPlanDraft plan, {
    required List<AuditScopeDraft> scopes,
    required List<AuditAuditorDraft> auditors,
    required AuditScheduleDraft schedule,
  }) async {
    final created = await createPlan(plan);
    return _runStartable(
      created.id,
      scopes: scopes,
      auditors: auditors,
      schedule: schedule,
      from: 0,
    );
  }

  Future<AuditPlanDetail> resumeStartable(
    AuditPlanCreateFailure failure, {
    required List<AuditScopeDraft> scopes,
    required List<AuditAuditorDraft> auditors,
    required AuditScheduleDraft schedule,
  }) => _runStartable(
    failure.planId,
    scopes: scopes,
    auditors: auditors,
    schedule: schedule,
    from: failure.completed,
  );

  Future<AuditPlanDetail> _runStartable(
    String planId, {
    required List<AuditScopeDraft> scopes,
    required List<AuditAuditorDraft> auditors,
    required AuditScheduleDraft schedule,
    required int from,
  }) async {
    final steps = <(String, Future<void> Function())>[
      for (final scope in scopes) ('scope', () => addScope(planId, scope)),
      for (final auditor in auditors) ('auditor', () => addAuditor(planId, auditor)),
      ('schedule', () => addSchedule(planId, schedule)),
      ('plan', () => transitionPlan(planId, 'plan')),
      ('schedule-transition', () => transitionPlan(planId, 'schedule')),
    ];
    for (var index = from; index < steps.length; index++) {
      final (step, run) = steps[index];
      try {
        await run();
      } catch (error) {
        throw AuditPlanCreateFailure(
          planId: planId,
          step: step,
          completed: index,
          cause: error,
        );
      }
    }
    try {
      return await detail(planId);
    } catch (error) {
      throw AuditPlanCreateFailure(
        planId: planId,
        step: 'detail',
        completed: steps.length,
        cause: error,
      );
    }
  }

  Future<List<ChecklistTemplate>> checklistTemplates() =>
      mapDioFailure(() => _api.checklistTemplates());

  Future<AuditPlanDetail> start(
    String planId, {
    required String versionId,
    String? auditeeUnitId,
    String? comment,
  }) async {
    final plan = await mapDioFailure(
      () => _api.startAudit(
        planId,
        versionId: versionId,
        auditeeUnitId: auditeeUnitId,
        comment: comment,
      ),
    );
    await _cache.savePlan(plan);
    return plan;
  }

  Future<AuditPlanDetail> submit(String planId, {String? comment}) async {
    final plan = await mapDioFailure(() => _api.submitAudit(planId, comment: comment));
    await _cache.savePlan(plan);
    return plan;
  }
}
