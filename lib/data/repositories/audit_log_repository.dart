import '../../core/http/app_failure.dart';
import '../api/audit_log_api.dart';
import '../models/audit_log.dart';

class AuditLogRepository {
  AuditLogRepository(this._api);

  final AuditLogApi _api;

  Future<List<AuditLogEntry>> listAll() async {
    final items = <AuditLogEntry>[];
    var page = 1;
    while (page <= 10) {
      final pageItems = await mapDioFailure(
        () => _api.list(page: page, pageSize: 50),
      );
      items.addAll(pageItems);
      if (pageItems.length < 50) {
        break;
      }
      page += 1;
    }
    return List.unmodifiable(items);
  }
}
