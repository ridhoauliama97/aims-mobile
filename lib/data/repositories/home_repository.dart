import '../../core/http/app_failure.dart';
import '../api/home_api.dart';
import '../models/audit_home.dart';
import '../models/home_dashboard.dart';
import '../models/home_work.dart';
import '../models/mobile_module.dart';

class HomeRepository {
  HomeRepository(this._api);

  final HomeApi _api;

  Future<HomeWork> fetchHomeWork({bool? allAudit}) async {
    final json = await mapDioFailure(_api.myWork);
    final work = HomeWork.fromJson(json);
    if (work.audit.progress.target > 0 || allAudit == null) {
      return work;
    }
    try {
      final plans = await _api.auditPlans(mine: !allAudit);
      final active = plans
          .where((row) => row['status'] != 'cancelled')
          .toList(growable: false);
      final actual = active
          .where(
            (row) =>
                row['status'] == 'completed' || row['status'] == 'closed',
          )
          .length;
      final target = active.length;
      final progress = AuditHomeProgress(
        target: target,
        actual: actual,
        percent: target > 0 ? (actual * 100 / target).round() : 0,
      );
      return HomeWork(
        summary: work.summary,
        tasks: work.tasks,
        slaRiskTasks: work.slaRiskTasks,
        approvals: work.approvals,
        exceptions: work.exceptions,
        targets: work.targets,
        audit: AuditHome(
          summary: work.audit.summary,
          items: work.audit.items,
          progress: progress,
        ),
      );
    } catch (_) {
      return work;
    }
  }

  Future<AuditHome> fetchAuditHome({bool? allAudit}) async =>
      (await fetchHomeWork(allAudit: allAudit)).audit;

  Future<List<HomeModuleSnapshot>> fetch(
    List<MobileModule> modules,
    String userId, {
    bool allAudit = false,
    bool allFiveS = false,
    bool allP3 = false,
  }) async {
    final snapshots = <HomeModuleSnapshot>[];
    for (final module in modules) {
      try {
        final rows = await mapDioFailure(
          () => switch (module) {
            MobileModule.audit => _api.auditPlans(mine: !allAudit),
            MobileModule.fiveS => _api.fiveSSchedules(allFiveS ? null : userId),
            MobileModule.p3 => _api.p3Schedules(allP3 ? null : userId),
            MobileModule.capa => _api.correctiveActions(),
          },
        );
        snapshots.add(
          HomeModuleSnapshot(
            module: module,
            tasks: [for (final row in rows) _task(module, row)],
          ),
        );
      } on AppFailure catch (failure) {
        snapshots.add(
          HomeModuleSnapshot(module: module, tasks: const [], error: failure),
        );
      }
    }
    return snapshots;
  }

  HomeTask _task(MobileModule module, Map<String, dynamic> row) {
    return HomeTask(
      module: module,
      id: row['id'] as String? ?? '',
      code:
          (row['plan_no'] ??
              row['schedule_no'] ??
              row['patrol_no'] ??
              row['action_no'] ??
              '')
              as String,
      title: (row['title'] ?? row['name'] ?? '') as String,
      status: row['status'] as String? ?? '',
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? ''),
    );
  }
}
