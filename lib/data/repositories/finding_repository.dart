import '../../core/http/app_failure.dart';
import '../api/finding_api.dart';
import '../models/finding.dart';
import '../models/finding_detail.dart';
import '../models/page_result.dart';

class FindingRepository {
  FindingRepository(this._api);

  final FindingApi _api;

  Future<PageResult<Finding>> list({
    int page = 1,
    int pageSize = 50,
    String? status,
    String? sourceModule,
  }) => mapDioFailure(
    () => _api.list(
      page: page,
      pageSize: pageSize,
      status: status,
      sourceModule: sourceModule,
    ),
  );

  Future<List<Finding>> myFindings() =>
      mapDioFailure(() => _api.myFindings());

  Future<Finding> create(FindingDraft draft) =>
      mapDioFailure(() => _api.create(draft));

  Future<Finding> update(String id, Map<String, dynamic> payload) =>
      mapDioFailure(() => _api.update(id, payload));

  Future<FindingDetail> detail(String id) =>
      mapDioFailure(() => _api.detail(id));

  Future<Finding> transition(
    String id,
    String action, {
    String? comment,
    String? assigneeUserId,
    String? assigneeEmployeeId,
    String? assigneeOrganizationUnitId,
  }) => mapDioFailure(
    () => _api.transition(
      id,
      action,
      comment: comment,
      assigneeUserId: assigneeUserId,
      assigneeEmployeeId: assigneeEmployeeId,
      assigneeOrganizationUnitId: assigneeOrganizationUnitId,
    ),
  );
}
