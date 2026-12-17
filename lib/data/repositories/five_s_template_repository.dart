import '../../core/http/app_failure.dart';
import '../api/five_s_template_api.dart';
import '../models/five_s_template.dart';

class FiveSTemplateRepository {
  FiveSTemplateRepository(this._api);

  final FiveSTemplateApi _api;

  Future<List<FiveSTemplate>> templates() =>
      mapDioFailure(_api.templates);

  Future<FiveSTemplateDetail> detail(
    String templateId, {
    String? versionId,
  }) => mapDioFailure(
    () => _api.detail(templateId, versionId: versionId),
  );

  Future<String> createDraftVersion(String templateId) =>
      mapDioFailure(() => _api.createDraftVersion(templateId));

  Future<void> publishVersion(String versionId) =>
      mapDioFailure(() => _api.publishVersion(versionId));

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
  }) => mapDioFailure(
    () => _api.createCriterion(
      versionId: versionId,
      domainId: domainId,
      description: description,
      criterionNo: criterionNo,
      maxScore: maxScore,
      weight: weight,
      sequenceNo: sequenceNo,
      isRequired: isRequired,
      evidenceRequired: evidenceRequired,
      acceptanceCriteria: acceptanceCriteria,
      evidenceGuidance: evidenceGuidance,
    ),
  );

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
  }) => mapDioFailure(
    () => _api.updateCriterion(
      criterionId,
      domainId: domainId,
      criterionNo: criterionNo,
      description: description,
      maxScore: maxScore,
      weight: weight,
      sequenceNo: sequenceNo,
      isRequired: isRequired,
      evidenceRequired: evidenceRequired,
      acceptanceCriteria: acceptanceCriteria,
      evidenceGuidance: evidenceGuidance,
    ),
  );

  Future<void> deleteCriterion(String criterionId) =>
      mapDioFailure(() => _api.deleteCriterion(criterionId));

  Future<void> updateScoringConfig(
    String versionId,
    Map<String, dynamic>? config,
  ) => mapDioFailure(
    () => _api.updateScoringConfig(versionId, config),
  );
}
