import '../../core/http/app_failure.dart';
import '../api/lookup_api.dart';
import '../models/lookup_option.dart';

class LookupRepository {
  LookupRepository(this._api);

  final LookupApi _api;
  final Map<String, List<LookupOption>> _options = {};
  Future<Map<String, dynamic>> raw(String path, String id) =>
      mapDioFailure(() => _api.raw(path, id));

  Map<String, String>? _organizationUnits;
  Map<String, String>? _users;
  Map<String, String>? _auditPrograms;

  Future<List<LookupOption>> options(String path, {String? query}) {
    final term = query?.trim() ?? '';
    final cached = _options[path];
    if (term.isEmpty && cached != null) {
      return Future.value(cached);
    }
    return mapDioFailure(() async {
      final loaded = await _api.options(
        path,
        query: term.isEmpty ? null : term,
      );
      if (term.isEmpty) {
        _options[path] = loaded;
      }
      return loaded;
    });
  }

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
