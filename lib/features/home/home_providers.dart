import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../data/models/home_dashboard.dart';
import '../session/session_controller.dart';
import 'module_access.dart';

final homeDashboardProvider = FutureProvider<List<HomeModuleSnapshot>>((
  ref,
) async {
  final modules = ref.watch(accessibleModulesProvider);
  final userId = ref.watch(currentUserIdProvider);
  if (modules.isEmpty || userId == null) {
    return const [];
  }
  return ref.watch(homeRepositoryProvider).fetch(modules, userId);
});
