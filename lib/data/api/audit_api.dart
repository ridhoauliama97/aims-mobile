import 'package:dio/dio.dart';

import '../models/audit_execution.dart';
import '../models/audit_plan.dart';
import '../models/checklist_template.dart';
import '../models/page_result.dart';

abstract interface class AuditPlanApi {
  Future<PageResult<AuditPlanSummary>> listMyPlans({int page = 1, int pageSize = 50});

  Future<AuditPlanDetail> detail(String planId);

  Future<List<ChecklistTemplate>> checklistTemplates();

  Future<AuditPlanDetail> startAudit(
    String planId, {
    required String versionId,
    String? auditeeUnitId,
    String? comment,
  });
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

  @override
  Future<List<ChecklistTemplate>> checklistTemplates() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/audit-checklist-templates',
      queryParameters: {'is_active': 'true', 'page_size': 50},
    );
    return (response.data!['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => ChecklistTemplate.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<AuditPlanDetail> startAudit(
    String planId, {
    required String versionId,
    String? auditeeUnitId,
    String? comment,
  }) async {
    await _dio.post<void>(
      '/audit-plans/$planId/transitions/start',
      data: {
        'audit_checklist_template_version_id': versionId,
        'auditee_organization_unit_id': auditeeUnitId,
        if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
      },
    );
    return detail(planId);
  }
}

abstract interface class AuditExecutionApi {
  Future<AuditExecution> execution(String executionId);

  Future<AuditResponse> respond(String itemId, String response, String? remarks);
}

class HttpAuditExecutionApi implements AuditExecutionApi {
  HttpAuditExecutionApi(this._dio);

  final Dio _dio;

  @override
  Future<AuditExecution> execution(String executionId) async {
    final response = await _dio.get<Map<String, dynamic>>('/audit-executions/$executionId');
    return AuditExecution.fromJson(response.data!);
  }

  @override
  Future<AuditResponse> respond(String itemId, String response, String? remarks) async {
    final result = await _dio.put<Map<String, dynamic>>(
      '/audit-execution-items/$itemId/response',
      data: {'response': response, 'remarks': remarks},
    );
    return AuditResponse.fromJson(result.data!);
  }
}
