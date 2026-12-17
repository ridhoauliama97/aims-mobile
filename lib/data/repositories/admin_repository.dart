import '../../core/http/app_failure.dart';
import '../api/admin_api.dart';
import '../models/admin.dart';
import '../models/page_result.dart';

class AdminRepository {
  AdminRepository(this._api);

  final AdminApi _api;

  Future<PageResult<AdminUser>> users({
    String? q,
    String? status,
    int pageSize = 500,
  }) => mapDioFailure(
    () => _api.users(q: q, status: status, pageSize: pageSize),
  );

  Future<AdminUser> user(String id) => mapDioFailure(() => _api.user(id));

  Future<AdminUser> createUser({
    required String username,
    required String displayName,
    String? email,
    required String password,
    required String status,
  }) => mapDioFailure(
    () => _api.createUser(
      username: username,
      displayName: displayName,
      email: email,
      password: password,
      status: status,
    ),
  );

  Future<AdminUser> updateUser({
    required String id,
    required String displayName,
    String? email,
    required String status,
  }) => mapDioFailure(
    () => _api.updateUser(
      id: id,
      displayName: displayName,
      email: email,
      status: status,
    ),
  );

  Future<void> resetUserPassword({
    required String id,
    required String newPassword,
  }) => mapDioFailure(
    () => _api.resetUserPassword(id: id, newPassword: newPassword),
  );

  Future<PageResult<AdminOrgUnit>> orgUnits({
    String? q,
    String? unitType,
    int pageSize = 500,
  }) => mapDioFailure(
    () => _api.orgUnits(q: q, unitType: unitType, pageSize: pageSize),
  );

  Future<AdminOrgUnit> orgUnit(String id) =>
      mapDioFailure(() => _api.orgUnit(id));

  Future<AdminOrgUnit> createOrgUnit({
    required String unitType,
    String? parentUnitId,
    required String code,
    required String name,
    required bool isActive,
  }) => mapDioFailure(
    () => _api.createOrgUnit(
      unitType: unitType,
      parentUnitId: parentUnitId,
      code: code,
      name: name,
      isActive: isActive,
    ),
  );

  Future<AdminOrgUnit> updateOrgUnit({
    required String id,
    required String name,
    required bool isActive,
  }) => mapDioFailure(
    () => _api.updateOrgUnit(id: id, name: name, isActive: isActive),
  );
}
