import 'package:aims_mobile/features/auth/permissions.dart';
import 'package:aims_mobile/features/home/module_access.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('permission helper checks the exact code', () {
    final profile = profileWith(permissions: ['audit_plans:create']);

    expect(can(profile, 'audit_plans:create'), isTrue);
    expect(can(profile, 'audit_plans:read'), isFalse);
  });

  test('any and all combine permission codes', () {
    final profile = profileWith(
      permissions: ['audit_plans:read', 'findings:read'],
    );

    expect(
      canAny(profile, ['audit_plans:create', 'audit_plans:read']),
      isTrue,
    );
    expect(canAny(profile, ['audit_plans:create']), isFalse);
    expect(
      canAll(profile, ['audit_plans:read', 'findings:read']),
      isTrue,
    );
    expect(
      canAll(profile, ['audit_plans:read', 'findings:update']),
      isFalse,
    );
  });

  test('roles decide the list scope and title', () {
    expect(auditShowsAll(profileWith(roles: ['AUDIT_MANAGER'])), isTrue);
    expect(auditShowsAll(profileWith(roles: ['AUDIT_VERIFIER'])), isTrue);
    expect(auditShowsAll(profileWith(roles: ['AUDITOR'])), isFalse);
    expect(auditShowsAll(systemAdminProfileFixture), isTrue);
    expect(
      auditListTitle(profileWith(roles: ['AUDIT_MANAGER'])),
      'Audit Internal',
    );
    expect(auditListTitle(profileWith(roles: ['AUDITOR'])), 'Audit Saya');

    expect(fiveSShowsAll(profileWith(roles: ['FIVE_S_COORDINATOR'])), isTrue);
    expect(fiveSShowsAll(profileWith(roles: ['FIVE_S_ASSESSOR'])), isFalse);
    expect(
      fiveSListTitle(profileWith(roles: ['FIVE_S_COORDINATOR'])),
      '5S',
    );
    expect(fiveSListTitle(profileWith(roles: ['FIVE_S_ASSESSOR'])), '5S Saya');

    expect(p3ShowsAll(profileWith(roles: ['P3_COORDINATOR'])), isTrue);
    expect(p3ShowsAll(profileWith(roles: ['P3_VERIFIER'])), isTrue);
    expect(p3ShowsAll(profileWith(roles: ['P3_LEADER'])), isTrue);
    expect(p3ShowsAll(profileWith(roles: ['P3_ASSESSOR'])), isFalse);
    expect(p3ListTitle(profileWith(roles: ['P3_LEADER'])), 'P3');
    expect(p3ListTitle(profileWith(roles: ['P3_ASSESSOR'])), 'P3 Saya');
  });
}
