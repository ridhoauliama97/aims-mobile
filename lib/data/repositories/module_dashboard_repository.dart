import '../../core/http/app_failure.dart';
import '../api/module_dashboard_api.dart';
import '../models/module_dashboard.dart';

class ModuleDashboardRepository {
  ModuleDashboardRepository(this._api);

  final ModuleDashboardApi _api;

  Future<FiveSDashboard> fiveSDashboard({
    String? periodStart,
    String? periodEnd,
  }) => mapDioFailure(
    () => _api.fiveSDashboard(
      periodStart: periodStart,
      periodEnd: periodEnd,
    ),
  );

  Future<P3Dashboard> p3Dashboard({
    String? periodStart,
    String? periodEnd,
  }) => mapDioFailure(
    () => _api.p3Dashboard(periodStart: periodStart, periodEnd: periodEnd),
  );

  Future<int> calculateFiveSRanking({
    required String periodStart,
    required String periodEnd,
  }) => mapDioFailure(
    () => _api.calculateFiveSRanking(
      periodStart: periodStart,
      periodEnd: periodEnd,
    ),
  );
}
