import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/attachment.dart';
import '../models/audit_execution.dart';
import '../models/audit_plan.dart';
import '../models/audit_plan_draft.dart';
import '../models/checklist_template.dart';
import '../models/finding.dart';
import '../models/page_result.dart';

abstract interface class AuditPlanApi {
  Future<PageResult<AuditPlanSummary>> listPlans({
    bool mine = true,
    int page = 1,
    int pageSize = 50,
  });

  Future<AuditPlanDetail> detail(String planId);

  Future<AuditPlanDetail> createPlan(AuditPlanDraft draft);

  Future<void> addScope(String planId, AuditScopeDraft draft);

  Future<void> addAuditor(String planId, AuditAuditorDraft draft);

  Future<void> addSchedule(String planId, AuditScheduleDraft draft);

  Future<void> transitionPlan(String planId, String action, {String? comment});

  Future<List<ChecklistTemplate>> checklistTemplates();

  Future<AuditPlanDetail> startAudit(
    String planId, {
    required String versionId,
    String? auditeeUnitId,
    String? comment,
  });

  Future<AuditPlanDetail> submitAudit(String planId, {String? comment});
}

class HttpAuditPlanApi implements AuditPlanApi {
  HttpAuditPlanApi(this._dio);

  final Dio _dio;

  @override
  Future<PageResult<AuditPlanSummary>> listPlans({
    bool mine = true,
    int page = 1,
    int pageSize = 50,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/audit-plans',
      queryParameters: {
        if (mine) 'mine': 'true',
        'page': page,
        'page_size': pageSize,
      },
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
  Future<AuditPlanDetail> createPlan(AuditPlanDraft draft) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/audit-plans',
      data: draft.toJson(),
    );
    return AuditPlanDetail.fromJson(response.data!);
  }

  @override
  Future<void> addScope(String planId, AuditScopeDraft draft) async {
    await _dio.post<void>(
      '/audit-scopes',
      data: {'audit_plan_id': planId, ...draft.toJson()},
    );
  }

  @override
  Future<void> addAuditor(String planId, AuditAuditorDraft draft) async {
    await _dio.post<void>(
      '/audit-auditors',
      data: {'audit_plan_id': planId, ...draft.toJson()},
    );
  }

  @override
  Future<void> addSchedule(String planId, AuditScheduleDraft draft) async {
    await _dio.post<void>(
      '/audit-schedules',
      data: {'audit_plan_id': planId, ...draft.toJson()},
    );
  }

  @override
  Future<void> transitionPlan(String planId, String action, {String? comment}) async {
    await _dio.post<void>(
      '/audit-plans/$planId/transitions/$action',
      data: {
        if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
      },
    );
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

  @override
  Future<AuditPlanDetail> submitAudit(String planId, {String? comment}) async {
    await _dio.post<void>(
      '/audit-plans/$planId/transitions/submit',
      data: {
        if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
      },
    );
    return detail(planId);
  }
}

abstract interface class AuditExecutionApi {
  Future<AuditExecution> execution(String executionId);

  Future<AuditResponse> respond(String itemId, String response, String? remarks);

  Future<Finding> raiseFinding(String itemId, FindingDraft draft);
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

  @override
  Future<Finding> raiseFinding(String itemId, FindingDraft draft) async {
    final result = await _dio.post<Map<String, dynamic>>(
      '/audit-execution-items/$itemId/finding',
      data: draft.toJson(),
    );
    return Finding.fromJson(result.data!);
  }
}

abstract interface class EvidenceApi {
  Future<Attachment> upload(
    String itemId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
  });

  Future<List<Attachment>> list(String itemId);

  Future<Uint8List> download(String attachmentId);
}

class HttpEvidenceApi implements EvidenceApi {
  HttpEvidenceApi(this._dio);

  final Dio _dio;

  @override
  Future<Attachment> upload(
    String itemId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
  }) async {
    final length = await file.length();
    final response = await _dio.post<Map<String, dynamic>>(
      '/audit-execution-items/$itemId/evidence',
      data: file.openRead(),
      options: Options(
        headers: {
          Headers.contentLengthHeader: length,
          Headers.contentTypeHeader: contentType,
          'x-file-name': fileName,
          'idempotency-key': idempotencyKey,
        },
      ),
    );
    return Attachment.fromJson(response.data!);
  }

  @override
  Future<List<Attachment>> list(String itemId) async {
    final response = await _dio.get<List<dynamic>>('/audit-execution-items/$itemId/evidence');
    return (response.data ?? const [])
        .whereType<Map>()
        .map((row) => Attachment.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<Uint8List> download(String attachmentId) async {
    final response = await _dio.get<List<int>>(
      '/attachments/$attachmentId/download',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const []);
  }
}
