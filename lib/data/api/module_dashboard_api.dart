import 'package:dio/dio.dart';

import '../models/module_dashboard.dart';

abstract interface class ModuleDashboardApi {
  Future<FiveSDashboard> fiveSDashboard({
    String? periodStart,
    String? periodEnd,
  });

  Future<P3Dashboard> p3Dashboard({
    String? periodStart,
    String? periodEnd,
  });

  Future<int> calculateFiveSRanking({
    required String periodStart,
    required String periodEnd,
  });
}

class HttpModuleDashboardApi implements ModuleDashboardApi {
  HttpModuleDashboardApi(this._dio);

  final Dio _dio;

  @override
  Future<FiveSDashboard> fiveSDashboard({
    String? periodStart,
    String? periodEnd,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/five-s/dashboard',
      queryParameters: {
        'period_start': ?periodStart,
        'period_end': ?periodEnd,
      },
    );
    return FiveSDashboard.fromJson(response.data!);
  }

  @override
  Future<P3Dashboard> p3Dashboard({
    String? periodStart,
    String? periodEnd,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/p3/dashboard',
      queryParameters: {
        'period_start': ?periodStart,
        'period_end': ?periodEnd,
      },
    );
    return P3Dashboard.fromJson(response.data!);
  }

  @override
  Future<int> calculateFiveSRanking({
    required String periodStart,
    required String periodEnd,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/five-s-rankings/calculate',
      data: {'period_start': periodStart, 'period_end': periodEnd},
    );
    return (response.data?['calculated'] as num?)?.toInt() ?? 0;
  }
}
