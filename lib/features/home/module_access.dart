import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/mobile_module.dart';
import '../../data/models/user_profile.dart';
import '../session/session_controller.dart';

export '../../data/models/mobile_module.dart';

extension MobileModuleInfo on MobileModule {
  String get label => switch (this) {
    MobileModule.audit => 'Audit Internal',
    MobileModule.fiveS => '5S',
    MobileModule.p3 => 'P3',
    MobileModule.capa => 'CAPA',
  };

  String get route => switch (this) {
    MobileModule.audit => '/audits',
    MobileModule.fiveS => '/five-s',
    MobileModule.p3 => '/p3',
    MobileModule.capa => '/capa',
  };

  String get reportCategory => switch (this) {
    MobileModule.audit => 'Internal Audit',
    MobileModule.fiveS => '5S Management',
    MobileModule.p3 => 'P3 Leadership',
    MobileModule.capa => 'Findings, NCR & CAPA',
  };
}

const _moduleRoles = <MobileModule, Set<String>>{
  MobileModule.audit: {'AUDIT_MANAGER', 'AUDITOR', 'AUDIT_VERIFIER'},
  MobileModule.fiveS: {'FIVE_S_COORDINATOR', 'FIVE_S_ASSESSOR'},
  MobileModule.p3: {
    'P3_COORDINATOR',
    'P3_ASSESSOR',
    'P3_VERIFIER',
    'P3_LEADER',
  },
  MobileModule.capa: {'CAPA_VERIFIER', 'FINDING_OWNER'},
};

const _moduleReadPermissions = <MobileModule, Set<String>>{
  MobileModule.audit: {'audit_plans:read'},
  MobileModule.fiveS: {'five_s_schedules:read', 'five_s_assessments:read'},
  MobileModule.p3: {'p3_schedules:read', 'p3_assessments:read'},
  MobileModule.capa: {'corrective_actions:read'},
};

const _auditAllRoles = {'AUDIT_MANAGER', 'AUDIT_VERIFIER'};
const _fiveSAllRoles = {'FIVE_S_COORDINATOR'};
const _p3AllRoles = {'P3_COORDINATOR', 'P3_VERIFIER', 'P3_LEADER'};

bool _hasAnyRole(UserProfile profile, Set<String> roles) =>
    profile.roles.contains('SYSTEM_ADMIN') ||
    profile.roles.any(roles.contains);

bool auditShowsAll(UserProfile profile) =>
    _hasAnyRole(profile, _auditAllRoles);

bool fiveSShowsAll(UserProfile profile) =>
    _hasAnyRole(profile, _fiveSAllRoles);

bool p3ShowsAll(UserProfile profile) =>
    _hasAnyRole(profile, _p3AllRoles);

String auditListTitle(UserProfile profile) =>
    auditShowsAll(profile) ? 'Semua Audit' : 'Audit Saya';

String fiveSListTitle(UserProfile profile) =>
    fiveSShowsAll(profile) ? '5S' : '5S Saya';

String p3ListTitle(UserProfile profile) =>
    p3ShowsAll(profile) ? 'P3' : 'P3 Saya';

List<MobileModule> mobileModulesFor(UserProfile profile) {
  if (profile.roles.contains('SYSTEM_ADMIN')) {
    return MobileModule.values;
  }
  return [
    for (final module in MobileModule.values)
      if (_moduleRoles[module]!.any(profile.roles.contains) &&
          _moduleReadPermissions[module]!.any(profile.permissions.contains))
        module,
  ];
}

String? homeLandingLocation(List<MobileModule> modules) {
  if (modules.length != 1) {
    return null;
  }
  final module = modules.single;
  return module == MobileModule.audit ? '/home' : module.route;
}

bool canReadReports(UserProfile profile) =>
    profile.permissions.contains('reports:read');

final accessibleModulesProvider = Provider<List<MobileModule>>((ref) {
  final session = ref.watch(sessionControllerProvider);
  if (session is! SessionAuthenticated) {
    return const [];
  }
  return mobileModulesFor(session.profile);
});

final canReadReportsProvider = Provider<bool>((ref) {
  final session = ref.watch(sessionControllerProvider);
  if (session is! SessionAuthenticated) {
    return false;
  }
  return canReadReports(session.profile);
});
