import '../../core/http/app_failure.dart';
import '../api/home_api.dart';
import '../models/audit_home.dart';
import '../models/home_dashboard.dart';
import '../models/mobile_module.dart';

class HomeRepository {
  HomeRepository(this._api);

  final HomeApi _api;

  Future<AuditHome> fetchAuditHome() async {
    final json = await mapDioFailure(_api.myWork);
    final audit = json['audit'];
    if (audit is! Map) {
      return AuditHome.empty;
    }
    return AuditHome.fromJson(Map<String, dynamic>.from(audit));
  }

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
