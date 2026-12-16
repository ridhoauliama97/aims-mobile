import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../data/models/audit_home.dart';
import '../../data/models/home_dashboard.dart';
import '../../data/models/home_work.dart';
import '../session/session_controller.dart';
import 'module_access.dart';

bool? _allAuditForRef(Ref ref) => switch (ref.watch(
  sessionControllerProvider,
)) {
  SessionAuthenticated(:final profile) => auditShowsAll(profile),
  _ => null,
};

final auditHomeProvider = FutureProvider<AuditHome>((ref) async {
  ref.watch(currentUserIdProvider);
  return ref
      .watch(homeRepositoryProvider)
      .fetchAuditHome(allAudit: _allAuditForRef(ref));
});

final homeWorkProvider = FutureProvider<HomeWork>((ref) async {
  ref.watch(currentUserIdProvider);
  return ref
      .watch(homeRepositoryProvider)
      .fetchHomeWork(allAudit: _allAuditForRef(ref));
});

final homeDashboardProvider = FutureProvider<List<HomeModuleSnapshot>>((
  ref,
) async {
  final modules = ref.watch(accessibleModulesProvider);
  final profile = switch (ref.watch(sessionControllerProvider)) {
    SessionAuthenticated(:final profile) => profile,
    _ => null,
  };
  if (modules.isEmpty || profile == null) {
    return const [];
  }
  return ref
      .watch(homeRepositoryProvider)
      .fetch(
        modules,
        profile.id,
        allAudit: auditShowsAll(profile),
        allFiveS: fiveSShowsAll(profile),
        allP3: p3ShowsAll(profile),
      );
});
