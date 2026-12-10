import '../../core/http/app_failure.dart';
import '../api/audit_api.dart';
import '../cache/audit_cache.dart';
import '../models/audit_execution.dart';

class AuditExecutionRepository {
  AuditExecutionRepository(this._api, this._cache);

  final AuditExecutionApi _api;
  final AuditCache _cache;

  Future<AuditExecution?> cached(String executionId) => _cache.loadExecution(executionId);

  Future<AuditExecution> refresh(String executionId) async {
    final execution = await mapDioFailure(() => _api.execution(executionId));
    await _cache.saveExecution(execution);
    return execution;
  }

  Future<AuditExecution> updateLocalResponse(
    String executionId,
    String itemId,
    AuditResponse response,
  ) async {
    final current = await cached(executionId);
    if (current == null) {
      throw StateError('Execution $executionId is not cached.');
    }
    final updated = current.withResponse(itemId, response);
    await _cache.saveExecution(updated);
    return updated;
  }
}
