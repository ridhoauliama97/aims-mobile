import 'package:dio/dio.dart';

import '../models/audit_plan.dart';
import '../models/page_result.dart';

abstract interface class AuditPlanApi {
  Future<PageResult<AuditPlanSummary>> listMyPlans({int page = 1, int pageSize = 50});

  Future<AuditPlanDetail> detail(String planId);
}

class HttpAuditPlanApi implements AuditPlanApi {
  HttpAuditPlanApi(this._dio);

  final Dio _dio;

  @override
  Future<PageResult<AuditPlanSummary>> listMyPlans({int page = 1, int pageSize = 50}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/audit-plans',
      queryParameters: {'mine': 'true', 'page': page, 'page_size': pageSize},
    );
    final data = response.data!;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => AuditPlanSummary.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
    return PageResult(
      items: items,
      page: data['page'] as int? ?? page,
      pageSize: data['page_size'] as int? ?? pageSize,
      total: data['total'] as int? ?? items.length,
    );
  }

  @override
  Future<AuditPlanDetail> detail(String planId) async {
    final response = await _dio.get<Map<String, dynamic>>('/audit-plans/$planId');
    return AuditPlanDetail.fromJson(response.data!);
  }
}
