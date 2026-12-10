import '../../core/storage/local_store.dart';
import '../models/audit_execution.dart';
import '../models/audit_plan.dart';
import '../models/page_result.dart';

class AuditCache {
  AuditCache(this._store);

  static const _listPath = 'lists/plans.json';

  final LocalStore _store;

  LocalStore get store => _store;

  Future<void> savePlans(PageResult<AuditPlanSummary> page, {required bool append}) async {
    var items = page.items;
    if (append) {
      final existing = await loadPlans();
      if (existing != null) {
        final seen = <String>{};
        items = [...existing.items, ...page.items]
            .where((plan) => seen.add(plan.id))
            .toList(growable: false);
      }
    }
    await _store.writeJson(_listPath, {
      'page': page.page,
      'page_size': page.pageSize,
      'total': page.total,
      'items': items.map((plan) => plan.toJson()).toList(),
    });
  }

  Future<PageResult<AuditPlanSummary>?> loadPlans() async {
    final data = await _store.readJson(_listPath);
    if (data == null) {
      return null;
    }
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => AuditPlanSummary.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
    return PageResult(
      items: items,
      page: data['page'] as int? ?? 1,
      pageSize: data['page_size'] as int? ?? items.length,
      total: data['total'] as int? ?? items.length,
    );
  }

  Future<void> savePlan(AuditPlanDetail plan) =>
      _store.writeJson('plans/${plan.id}.json', plan.toJson());

  Future<AuditPlanDetail?> loadPlan(String planId) async {
    final data = await _store.readJson('plans/$planId.json');
    return data == null ? null : AuditPlanDetail.fromJson(data);
  }

  Future<void> saveExecution(AuditExecution execution) =>
      _store.writeJson('executions/${execution.id}.json', execution.toJson());

  Future<AuditExecution?> loadExecution(String executionId) async {
    final data = await _store.readJson('executions/$executionId.json');
    return data == null ? null : AuditExecution.fromJson(data);
  }
}
