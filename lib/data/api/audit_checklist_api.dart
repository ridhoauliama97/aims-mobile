import 'package:dio/dio.dart';

import '../models/checklist_template.dart';

abstract interface class AuditChecklistApi {
  Future<List<ChecklistTemplate>> templates();

  Future<ChecklistTemplateDetail> templateDetail(
    String templateId, {
    String? versionId,
  });

  Future<String> createTemplate({
    required String code,
    required String name,
    String? description,
  });

  Future<String> createDraftVersion(String templateId);

  Future<void> createSection({
    required String versionId,
    required String title,
    String? sectionNo,
    int? sequenceNo,
  });

  Future<void> createItem({
    required String sectionId,
    required String questionText,
    String? itemNo,
    String? guidance,
    int? sequenceNo,
  });

  Future<void> deleteSection(String sectionId);

  Future<void> deleteItem(String itemId);

  Future<void> publishVersion(String versionId);
}

class HttpAuditChecklistApi implements AuditChecklistApi {
  HttpAuditChecklistApi(this._dio);

  final Dio _dio;

  @override
  Future<List<ChecklistTemplate>> templates() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/audit-checklist-templates',
      queryParameters: {'page_size': 50},
    );
    return (response.data?['items'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (row) => ChecklistTemplate.fromJson(Map<String, dynamic>.from(row)),
        )
        .toList(growable: false);
  }

  @override
  Future<ChecklistTemplateDetail> templateDetail(
    String templateId, {
    String? versionId,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/audit-checklist-templates/$templateId',
      queryParameters: {'version_id': ?versionId},
    );
    return ChecklistTemplateDetail.fromJson(response.data!);
  }

  @override
  Future<String> createTemplate({
    required String code,
    required String name,
    String? description,
  }) async {
    final data = <String, dynamic>{'code': code, 'name': name};
    final trimmedDescription = description?.trim();
    if (trimmedDescription != null && trimmedDescription.isNotEmpty) {
      data['description'] = trimmedDescription;
    }
    final response = await _dio.post<Map<String, dynamic>>(
      '/audit-checklist-templates',
      data: data,
    );
    return response.data!['id'] as String;
  }

  @override
  Future<String> createDraftVersion(String templateId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/audit-checklist-templates/$templateId/versions',
    );
    return response.data!['id'] as String;
  }

  @override
  Future<void> createSection({
    required String versionId,
    required String title,
    String? sectionNo,
    int? sequenceNo,
  }) async {
    final data = <String, dynamic>{
      'audit_checklist_template_version_id': versionId,
      'title': title,
      'sequence_no': ?sequenceNo,
    };
    final trimmedSectionNo = sectionNo?.trim();
    if (trimmedSectionNo != null && trimmedSectionNo.isNotEmpty) {
      data['section_no'] = trimmedSectionNo;
    }
    await _dio.post<void>('/audit-checklist-sections', data: data);
  }

  @override
  Future<void> createItem({
    required String sectionId,
    required String questionText,
    String? itemNo,
    String? guidance,
    int? sequenceNo,
  }) async {
    final data = <String, dynamic>{
      'audit_checklist_section_id': sectionId,
      'question_text': questionText,
      'sequence_no': ?sequenceNo,
    };
    final trimmedItemNo = itemNo?.trim();
    if (trimmedItemNo != null && trimmedItemNo.isNotEmpty) {
      data['item_no'] = trimmedItemNo;
    }
    final trimmedGuidance = guidance?.trim();
    if (trimmedGuidance != null && trimmedGuidance.isNotEmpty) {
      data['guidance'] = trimmedGuidance;
    }
    await _dio.post<void>('/audit-checklist-items', data: data);
  }

  @override
  Future<void> deleteSection(String sectionId) async {
    await _dio.delete<void>('/audit-checklist-sections/$sectionId');
  }

  @override
  Future<void> deleteItem(String itemId) async {
    await _dio.delete<void>('/audit-checklist-items/$itemId');
  }

  @override
  Future<void> publishVersion(String versionId) async {
    await _dio.post<void>('/audit-checklist-versions/$versionId/publish');
  }
}
