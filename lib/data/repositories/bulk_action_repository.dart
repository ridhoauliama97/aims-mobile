import '../../core/http/app_failure.dart';
import '../api/bulk_action_api.dart';
import '../models/bulk_action.dart';

class BulkActionRepository {
  BulkActionRepository(this._api);

  final BulkActionApi _api;

  Future<BulkCancelResult> cancelFindings({
    required List<String> ids,
    required String reason,
  }) => mapDioFailure(
    () => _api.cancelFindings(ids: ids, reason: reason),
  );

  Future<BulkCancelResult> cancelCapas({
    required List<String> ids,
    required String reason,
  }) => mapDioFailure(() => _api.cancelCapas(ids: ids, reason: reason));
}
