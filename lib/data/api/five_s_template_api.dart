import 'package:dio/dio.dart';

import '../models/five_s_template.dart';

abstract interface class FiveSTemplateApi {
  Future<List<FiveSTemplate>> templates();

  Future<FiveSTemplateDetail> detail(String templateId, {String? versionId});

  Future<String> createDraftVersion(String templateId);

  Future<void> publishVersion(String versionId);

  Future<void> createCriterion({
    required String versionId,
    required String domainId,
    required String description,
    String? criterionNo,
    double? maxScore,
    double? weight,
    int? sequenceNo,
    required bool isRequired,
    required bool evidenceRequired,
    String? acceptanceCriteria,
    String? evidenceGuidance,
  });

  Future<void> updateCriterion(
    String criterionId, {
    String? domainId,
    String? criterionNo,
    String? description,
    double? maxScore,
    double? weight,
    int? sequenceNo,
    bool? isRequired,
    bool? evidenceRequired,
    String? acceptanceCriteria,
    String? evidenceGuidance,
  });

  Future<void> deleteCriterion(String criterionId);

  Future<void> updateScoringConfig(
    String versionId,
    Map<String, dynamic>? config,
  );
}

class HttpFiveSTemplateApi implements FiveSTemplateApi {
  HttpFiveSTemplateApi(this._dio);

  final Dio _dio;

  @override
  Future<List<FiveSTemplate>> templates() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/five-s-templates',
      queryParameters: {'page_size': 50},
    );
    return (response.data?['items'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (row) => FiveSTemplate.fromJson(Map<String, dynamic>.from(row)),
        )
        .toList(growable: false);
  }

  @override
  Future<FiveSTemplateDetail> detail(
    String templateId, {
    String? versionId,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/five-s-templates/$templateId',
      queryParameters: {'version_id': ?versionId},
    );
    return FiveSTemplateDetail.fromJson(response.data!);
  }

  @override
  Future<String> createDraftVersion(String templateId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/five-s-templates/$templateId/versions',
    );
    return response.data!['id'] as String;
  }

  @override
  Future<void> publishVersion(String versionId) async {
    await _dio.post<void>('/five-s-template-versions/$versionId/publish');
  }

  @override
  Future<void> createCriterion({
    required String versionId,
    required String domainId,
    required String description,
    String? criterionNo,
    double? maxScore,
    double? weight,
    int? sequenceNo,
    required bool isRequired,
    required bool evidenceRequired,
    String? acceptanceCriteria,
    String? evidenceGuidance,
  }) async {
    final data = <String, dynamic>{
      'five_s_template_version_id': versionId,
      'five_s_domain_id': domainId,
      'description': description,
      'is_required': isRequired,
      'evidence_required': evidenceRequired,
      'criterion_no': ?criterionNo,
      'max_score': ?maxScore,
      'weight': ?weight,
      'sequence_no': ?sequenceNo,
      'acceptance_criteria': ?acceptanceCriteria,
      'evidence_guidance': ?evidenceGuidance,
    };
    await _dio.post<void>('/five-s-criteria', data: data);
  }

  @override
  Future<void> updateCriterion(
    String criterionId, {
    String? domainId,
    String? criterionNo,
    String? description,
    double? maxScore,
    double? weight,
    int? sequenceNo,
    bool? isRequired,
    bool? evidenceRequired,
    String? acceptanceCriteria,
    String? evidenceGuidance,
  }) async {
    final data = <String, dynamic>{
      'five_s_domain_id': ?domainId,
      'criterion_no': ?criterionNo,
      'description': ?description,
      'max_score': ?maxScore,
      'weight': ?weight,
      'sequence_no': ?sequenceNo,
      'is_required': ?isRequired,
      'evidence_required': ?evidenceRequired,
      'acceptance_criteria': acceptanceCriteria,
      'evidence_guidance': evidenceGuidance,
    };
    await _dio.patch<void>('/five-s-criteria/$criterionId', data: data);
  }

  @override
  Future<void> deleteCriterion(String criterionId) async {
    await _dio.delete<void>('/five-s-criteria/$criterionId');
  }

  @override
  Future<void> updateScoringConfig(
    String versionId,
    Map<String, dynamic>? config,
  ) async {
    await _dio.put<void>(
      '/five-s-template-versions/$versionId/scoring-config',
      data: {'scoring_config': config},
    );
  }
}
