import '../api/lookup_api.dart';

class LookupRepository {
  LookupRepository(this._api);

  final LookupApi _api;
  Map<String, String>? _organizationUnits;
  Map<String, String>? _users;

  Future<Map<String, String>> organizationUnits() async =>
      _organizationUnits ??= await _api.organizationUnits();

  Future<Map<String, String>> users() async => _users ??= await _api.users();
}
