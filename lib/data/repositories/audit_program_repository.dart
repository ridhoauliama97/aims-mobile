import '../../core/http/app_failure.dart';
import '../api/audit_program_api.dart';
import '../models/audit_program.dart';

class AuditProgramRepository {
  AuditProgramRepository(this._api);

  final AuditProgramApi _api;

  Future<List<AuditProgram>> listAll() async {
    final items = <AuditProgram>[];
    var page = 1;
    while (page <= 20) {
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

  Future<void> updateStatus(String id, String status) =>
      mapDioFailure(() => _api.updateStatus(id, status));
}
