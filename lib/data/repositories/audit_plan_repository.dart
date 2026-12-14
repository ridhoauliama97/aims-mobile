import '../../core/http/app_failure.dart';
import '../api/audit_api.dart';
import '../cache/audit_cache.dart';
import '../models/audit_plan.dart';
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
