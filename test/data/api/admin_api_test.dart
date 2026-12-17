import 'package:aims_mobile/data/api/admin_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

ResponseBody _json(String body, [int status = 200]) => ResponseBody.fromString(
  body,
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

const _userJson = '''
{
  "id": "u1",
  "username": "demo",
  "display_name": "Demo User",
  "email": null,
  "status": "active",
  "auth_provider": "local",
  "roles": [{"id":"r1","code":"AUDITOR","name":"Auditor"}],
  "employee": null
}
''';

const _unitJson = '''
{
  "id": "ou1",
  "unit_type": "plant",
  "code": "PL-1",
  "name": "Produksi",
  "parent_unit_id": "p1",
  "depth": 1,
  "path": "/p1/ou1/",
  "is_active": true
}
''';

void main() {
  test('users endpoints send parcels and requests', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => _json('''
{"items":[{"id":"u1","username":"demo","display_name":"Demo User","status":"active","roles":[],"employee":null}],
 "page":1,"page_size":500,"total":1}
''');
    final api = HttpAdminApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter,
    );

    final page = await api.users(q: 'demo', status: 'active');
    expect(page.total, 1);
    expect(page.items.single.username, 'demo');
    expect(adapter.lastRequest!.method, 'GET');
    expect(adapter.lastRequest!.path, '/users');
    expect(adapter.lastRequest!.queryParameters['q'], 'demo');
    expect(adapter.lastRequest!.queryParameters['status'], 'active');
    expect(adapter.lastRequest!.queryParameters['page_size'], 500);

    adapter.respondFactory = () => _json(_userJson);
    final user = await api.user('u1');
    expect(user.roles.single.name, 'Auditor');
    expect(adapter.lastRequest!.path, '/users/u1');

    adapter.respondFactory = () => _json(_userJson);
    await api.createUser(
      username: 'demo',
      displayName: 'Demo User',
      email: null,
      password: 'password123',
      status: 'active',
    );
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/users');
    final createBody = adapter.lastRequest!.data as Map;
    expect(createBody['username'], 'demo');
    expect(createBody['display_name'], 'Demo User');
    expect(createBody['password'], 'password123');
    expect(createBody['status'], 'active');
    expect(createBody.containsKey('email'), isFalse);

    adapter.respondFactory = () => _json(_userJson);
    await api.updateUser(
      id: 'u1',
      displayName: 'Demo User',
      email: null,
      status: 'inactive',
    );
    expect(adapter.lastRequest!.method, 'PATCH');
    expect(adapter.lastRequest!.path, '/users/u1');
    final updateBody = adapter.lastRequest!.data as Map;
    expect(updateBody['display_name'], 'Demo User');
    expect(updateBody.containsKey('email'), isTrue);
    expect(updateBody['email'], isNull);
    expect(updateBody['status'], 'inactive');

    adapter.respondFactory = () => _json('', 204);
    await api.resetUserPassword(id: 'u1', newPassword: 'newpassword1');
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/users/u1/password');
    expect((adapter.lastRequest!.data as Map)['new_password'], 'newpassword1');
  });

  test('organization unit endpoints send params and bodies', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => _json('''
{"items":[{"id":"ou1","unit_type":"plant","code":"PL-1","name":"Produksi","is_active":true}],
 "page":1,"page_size":500,"total":1}
''');
    final api = HttpAdminApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter,
    );

    final page = await api.orgUnits(q: 'prod', unitType: 'plant');
    expect(page.items.single.name, 'Produksi');
    expect(adapter.lastRequest!.path, '/organization-units');
    expect(adapter.lastRequest!.queryParameters['q'], 'prod');
    expect(adapter.lastRequest!.queryParameters['unit_type'], 'plant');
    expect(adapter.lastRequest!.queryParameters['page_size'], 500);

    adapter.respondFactory = () => _json(_unitJson);
    final unit = await api.orgUnit('ou1');
    expect(unit.parentUnitId, 'p1');
    expect(adapter.lastRequest!.path, '/organization-units/ou1');

    adapter.respondFactory = () => _json(_unitJson);
    await api.createOrgUnit(
      unitType: 'plant',
      parentUnitId: 'p1',
      code: 'PL-1',
      name: 'Produksi',
      isActive: true,
    );
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/organization-units');
    final createBody = adapter.lastRequest!.data as Map;
    expect(createBody['unit_type'], 'plant');
    expect(createBody['parent_unit_id'], 'p1');
    expect(createBody['code'], 'PL-1');
    expect(createBody['name'], 'Produksi');
    expect(createBody['is_active'], isTrue);

    adapter.respondFactory = () => _json(_unitJson);
    await api.updateOrgUnit(id: 'ou1', name: 'Produksi Baru', isActive: false);
    expect(adapter.lastRequest!.method, 'PATCH');
    expect(adapter.lastRequest!.path, '/organization-units/ou1');
    final updateBody = adapter.lastRequest!.data as Map;
    expect(updateBody['name'], 'Produksi Baru');
    expect(updateBody['is_active'], isFalse);
  });
}
