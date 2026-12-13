import '../../core/http/app_failure.dart';
import 'mobile_module.dart';

class HomeTask {
  const HomeTask({
    required this.module,
    required this.id,
    required this.code,
    required this.title,
    required this.status,
    this.updatedAt,
  });

  final MobileModule module;
  final String id;
  final String code;
  final String title;
  final String status;
  final DateTime? updatedAt;
}

class HomeModuleSnapshot {
  const HomeModuleSnapshot({
    required this.module,
    required this.tasks,
    this.error,
  });

  final MobileModule module;
  final List<HomeTask> tasks;
  final AppFailure? error;
}
