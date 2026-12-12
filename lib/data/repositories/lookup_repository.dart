import '../../core/http/app_failure.dart';
import '../api/lookup_api.dart';

class LookupRepository {
  LookupRepository(this._api);

  final LookupApi _api;
  Map<String, String>? _organizationUnits;
  Map<String, String>? _users;
  Map<String, String>? _auditPrograms;

  Future<Map<String, String>> organizationUnits() async {
    final cached = _organizationUnits;
    if (cached != null) {
      return cached;
    }
    final loaded = await mapDioFailure(() => _api.organizationUnits());
    _organizationUnits = loaded;
    return loaded;
  }

  Future<Map<String, String>> users() async {
    final cached = _users;
    if (cached != null) {
      return cached;
    }
    final loaded = await mapDioFailure(() => _api.users());
    _users = loaded;
    return loaded;
  }

  Future<Map<String, String>> auditPrograms() async {
    final cached = _auditPrograms;
    if (cached != null) {
      return cached;
    }
    final loaded = await mapDioFailure(() => _api.auditPrograms());
    _auditPrograms = loaded;
    return loaded;
  }
}
