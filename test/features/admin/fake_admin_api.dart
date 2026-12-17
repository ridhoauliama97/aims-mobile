import 'package:aims_mobile/data/api/admin_api.dart';
import 'package:aims_mobile/data/models/admin.dart';
import 'package:aims_mobile/data/models/page_result.dart';

AdminUser adminUserFixture({
  String id = 'u1',
  String username = 'demo',
  String displayName = 'Demo User',
  String? email,
  String status = 'active',
  List<AdminRole> roles = const [
    AdminRole(id: 'r1', code: 'AUDITOR', name: 'Auditor'),
  ],
  AdminEmployee? employee,
}) => AdminUser(
  id: id,
  username: username,
  displayName: displayName,
  email: email,
  status: status,
  authProvider: 'local',
  lastLoginAt: DateTime.utc(2026, 12, 16, 3, 8, 56),
  createdAt: DateTime.utc(2026, 9, 26, 12, 11, 7),
  updatedAt: DateTime.utc(2026, 12, 16, 3, 8, 56),
  roles: roles,
  employee: employee,
);

AdminOrgUnit adminUnitFixture({
  String id = 'ou1',
  String unitType = 'plant',
  String code = 'PL-1',
  String name = 'Produksi',
  String? parentUnitId = 'p1',
  int depth = 1,
  bool isActive = true,
}) => AdminOrgUnit(
  id: id,
  unitType: unitType,
  code: code,
  name: name,
  parentUnitId: parentUnitId,
  depth: depth,
  path: parentUnitId == null ? '/$id/' : '/$parentUnitId/$id/',
  isActive: isActive,
  createdAt: DateTime.utc(2026, 10, 1),
  updatedAt: DateTime.utc(2026, 10, 2),
);

class FakeAdminApi implements AdminApi {
  PageResult<AdminUser> usersResult = PageResult<AdminUser>(
    items: [adminUserFixture()],
    page: 1,
    pageSize: 500,
    total: 1,
  );
  PageResult<AdminOrgUnit> unitsResult = PageResult<AdminOrgUnit>(
    items: [adminUnitFixture()],
    page: 1,
    pageSize: 500,
    total: 1,
  );
  final Map<String, AdminUser> userDetails = {};
  final Map<String, AdminOrgUnit> unitDetails = {};
  AdminUser? createUserResult;
  AdminUser? updateUserResult;
  AdminOrgUnit? createUnitResult;
  AdminOrgUnit? updateUnitResult;

  final List<({String? q, String? status})> userListCalls = [];
  final List<String> unitListCalls = [];
  final List<String> userDetailCalls = [];
  final List<String> unitDetailCalls = [];
  final List<
    ({
      String username,
      String displayName,
      String? email,
      String password,
      String status,
    })
  >
  createdUsers = [];
  final List<({String id, String displayName, String? email, String status})>
  updatedUsers = [];
  final List<({String id, String newPassword})> resetPasswords = [];
  final List<
    ({
      String unitType,
      String? parentUnitId,
      String code,
      String name,
      bool isActive,
    })
  >
  createdUnits = [];
  final List<({String id, String name, bool isActive})> updatedUnits = [];

  @override
  Future<PageResult<AdminUser>> users({
    String? q,
    String? status,
    int pageSize = 500,
  }) async {
    userListCalls.add((q: q, status: status));
    return usersResult;
  }

  @override
  Future<AdminUser> user(String id) async {
    userDetailCalls.add(id);
    return userDetails[id] ?? adminUserFixture(id: id);
  }

  @override
  Future<AdminUser> createUser({
    required String username,
    required String displayName,
    String? email,
    required String password,
    required String status,
  }) async {
    createdUsers.add((
      username: username,
      displayName: displayName,
      email: email,
      password: password,
      status: status,
    ));
    return createUserResult ??
        adminUserFixture(
          id: 'created',
          username: username,
          displayName: displayName,
          email: email,
          status: status,
          roles: const [],
        );
  }

  @override
  Future<AdminUser> updateUser({
    required String id,
    required String displayName,
    String? email,
    required String status,
  }) async {
    updatedUsers.add((
      id: id,
      displayName: displayName,
      email: email,
      status: status,
    ));
    return updateUserResult ??
        adminUserFixture(
          id: id,
          displayName: displayName,
          email: email,
          status: status,
        );
  }

  @override
  Future<void> resetUserPassword({
    required String id,
    required String newPassword,
  }) async {
    resetPasswords.add((id: id, newPassword: newPassword));
  }

  @override
  Future<PageResult<AdminOrgUnit>> orgUnits({
    String? q,
    String? unitType,
    int pageSize = 500,
  }) async {
    unitListCalls.add(q ?? '');
    return unitsResult;
  }

  @override
  Future<AdminOrgUnit> orgUnit(String id) async {
    unitDetailCalls.add(id);
    return unitDetails[id] ?? adminUnitFixture(id: id);
  }

  @override
  Future<AdminOrgUnit> createOrgUnit({
    required String unitType,
    String? parentUnitId,
    required String code,
    required String name,
    required bool isActive,
  }) async {
    createdUnits.add((
      unitType: unitType,
      parentUnitId: parentUnitId,
      code: code,
      name: name,
      isActive: isActive,
    ));
    return createUnitResult ??
        adminUnitFixture(
          id: 'created-unit',
          unitType: unitType,
          code: code,
          name: name,
          parentUnitId: parentUnitId,
          isActive: isActive,
        );
  }

  @override
  Future<AdminOrgUnit> updateOrgUnit({
    required String id,
    required String name,
    required bool isActive,
  }) async {
    updatedUnits.add((id: id, name: name, isActive: isActive));
    return updateUnitResult ??
        adminUnitFixture(id: id, name: name, isActive: isActive);
  }
}
