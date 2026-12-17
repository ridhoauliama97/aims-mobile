import 'package:aims_mobile/data/models/admin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses admin user with roles and employee', () {
    final user = AdminUser.fromJson({
      'id': 'u1',
      'username': 'demo',
      'display_name': 'Demo User',
      'email': null,
      'status': 'active',
      'auth_provider': 'local',
      'last_login_at': '2026-12-17T01:02:03Z',
      'created_at': '2026-12-01T00:00:00Z',
      'updated_at': null,
      'roles': [
        {'id': 'r1', 'code': 'AUDITOR', 'name': 'Auditor'},
      ],
      'employee': {
        'id': 'e1',
        'code': 'EMP-1',
        'full_name': 'Demo User',
        'position_title': null,
      },
    });

    expect(user.id, 'u1');
    expect(user.username, 'demo');
    expect(user.displayName, 'Demo User');
    expect(user.email, isNull);
    expect(user.status, 'active');
    expect(user.lastLoginAt, DateTime.utc(2026, 12, 17, 1, 2, 3));
    expect(user.updatedAt, isNull);
    expect(user.roles.single.code, 'AUDITOR');
    expect(user.employee?.code, 'EMP-1');
    expect(user.employee?.positionTitle, isNull);
  });

  test('parses admin user without roles or employee', () {
    final user = AdminUser.fromJson({
      'id': 'u2',
      'username': 'admin',
      'display_name': 'System Administrator',
      'status': 'inactive',
      'roles': [],
      'employee': null,
    });

    expect(user.isActive, isFalse);
    expect(user.roles, isEmpty);
    expect(user.employee, isNull);
  });

  test('parses org unit and exposes unit type helpers', () {
    final unit = AdminOrgUnit.fromJson({
      'id': 'ou1',
      'unit_type': 'plant',
      'code': 'PL-1',
      'name': 'Produksi',
      'parent_unit_id': 'p1',
      'depth': 1,
      'path': '/p1/ou1/',
      'is_active': true,
      'created_at': '2026-10-01T00:00:00Z',
      'updated_at': '2026-10-02T00:00:00Z',
    });

    expect(unit.unitType, 'plant');
    expect(unit.name, 'Produksi');
    expect(unit.parentUnitId, 'p1');
    expect(unit.depth, 1);
    expect(unit.isActive, isTrue);
    expect(adminUnitTypeLabel('plant'), 'Pabrik');
    expect(adminUnitTypeLabel('unknown'), 'unknown');
    expect(adminAllowedParentTypes['company'], isEmpty);
    expect(adminAllowedParentTypes['area'], containsAll(['plant', 'department', 'section']));
  });
}
