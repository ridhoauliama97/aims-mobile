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

String? homeLandingLocation(List<MobileModule> modules) =>
    modules.length == 1 ? modules.single.route : null;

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
