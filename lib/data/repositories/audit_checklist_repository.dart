import '../../core/http/app_failure.dart';
import '../api/audit_checklist_api.dart';
import '../models/checklist_template.dart';

class AuditChecklistRepository {
  AuditChecklistRepository(this._api);

  final AuditChecklistApi _api;

  Future<List<ChecklistTemplate>> templates() =>
      mapDioFailure(() => _api.templates());

  Future<ChecklistTemplateDetail> templateDetail(
    String templateId, {
    String? versionId,
  }) => mapDioFailure(
    () => _api.templateDetail(templateId, versionId: versionId),
  );

  Future<String> createTemplate({
    required String code,
    required String name,
    String? description,
  }) => mapDioFailure(
    () => _api.createTemplate(
      code: code,
      name: name,
      description: description,
    ),
  );

  Future<String> createDraftVersion(String templateId) =>
      mapDioFailure(() => _api.createDraftVersion(templateId));

  Future<void> createSection({
    required String versionId,
    required String title,
    String? sectionNo,
    int? sequenceNo,
  }) => mapDioFailure(
    () => _api.createSection(
      versionId: versionId,
      title: title,
      sectionNo: sectionNo,
      sequenceNo: sequenceNo,
    ),
  );

  Future<void> createItem({
    required String sectionId,
    required String questionText,
    String? itemNo,
    String? guidance,
    int? sequenceNo,
    String? questionBankId,
  }) => mapDioFailure(
    () => _api.createItem(
      sectionId: sectionId,
      questionText: questionText,
      itemNo: itemNo,
      guidance: guidance,
      sequenceNo: sequenceNo,
      questionBankId: questionBankId,
    ),
  );

  Future<void> updateItem(
    String itemId, {
    String? questionText,
    String? guidance,
    String? expectedEvidence,
    bool? isRequired,
    String? masterActivityId,
  }) => mapDioFailure(
    () => _api.updateItem(
      itemId,
      questionText: questionText,
      guidance: guidance,
      expectedEvidence: expectedEvidence,
      isRequired: isRequired,
      masterActivityId: masterActivityId,
    ),
  );

  Future<void> addIsoLink(String itemId, String isoRequirementId) =>
      mapDioFailure(() => _api.addIsoLink(itemId, isoRequirementId));

  Future<void> removeIsoLink(String linkId) =>
      mapDioFailure(() => _api.removeIsoLink(linkId));

  Future<void> deleteSection(String sectionId) =>
      mapDioFailure(() => _api.deleteSection(sectionId));

  Future<void> deleteItem(String itemId) =>
      mapDioFailure(() => _api.deleteItem(itemId));

  Future<void> publishVersion(String versionId) =>
      mapDioFailure(() => _api.publishVersion(versionId));
}
