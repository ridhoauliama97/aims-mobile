import 'package:aims_mobile/data/models/user_profile.dart';
import 'package:aims_mobile/features/home/module_access.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

UserProfile profileWith({
  required List<String> roles,
  required List<String> permissions,
}) => UserProfile(
  id: 'u1',
  username: 'u1',
  fullname: 'U',
  email: null,
  phone: null,
  division: null,
  company: null,
  avatarUrl: null,
  signatureUrl: null,
  roles: roles,
  permissions: permissions,
  scopeKind: 'all',
);

void main() {
  test('auditor maps to audit and CAPA verification', () {
    expect(
      mobileModulesFor(
        profileWith(
          roles: ['AUDITOR'],
          permissions: ['audit_plans:read', 'corrective_actions:read'],
        ),
      ),
      [MobileModule.audit, MobileModule.capa],
    );
  });

  test('system admin gets all four', () {
    expect(mobileModulesFor(systemAdminProfileFixture), MobileModule.values);
  });

  test('a role without its read permission is hidden', () {
    expect(
      mobileModulesFor(
        profileWith(
          roles: ['FIVE_S_ASSESSOR'],
          permissions: ['audit_plans:read'],
        ),
      ),
      isEmpty,
    );
  });

  test('union order is audit, 5S, P3, CAPA', () {
    expect(
      mobileModulesFor(
        profileWith(
          roles: ['P3_ASSESSOR', 'AUDITOR', 'CAPA_VERIFIER', 'FIVE_S_ASSESSOR'],
          permissions: [
            'audit_plans:read',
            'five_s_schedules:read',
            'p3_schedules:read',
            'corrective_actions:read',
          ],
        ),
      ),
      [MobileModule.audit, MobileModule.fiveS, MobileModule.p3, MobileModule.capa],
    );
  });

  test('EXECUTIVE_VIEWER alone has no mobile module', () {
    expect(
      mobileModulesFor(
        profileWith(roles: ['EXECUTIVE_VIEWER'], permissions: ['reports:read']),
      ),
      isEmpty,
    );
  });

  test('home lands on Beranda for all single-module users', () {
    expect(homeLandingLocation([MobileModule.audit]), '/home');
    expect(homeLandingLocation([MobileModule.fiveS]), '/home');
    expect(homeLandingLocation(MobileModule.values), '/home');
    expect(homeLandingLocation(const []), isNull);
  });

  test('reports need reports:read', () {
    expect(
      canReadReports(profileWith(roles: [], permissions: ['reports:read'])),
      isTrue,
    );
    expect(
      canReadReports(
        profileWith(roles: ['AUDITOR'], permissions: ['audit_plans:read']),
      ),
      isFalse,
    );
  });
}
