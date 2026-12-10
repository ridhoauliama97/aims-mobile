import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage/user_storage.dart';
import '../data/api/audit_api.dart';
import '../data/cache/audit_cache.dart';
import '../data/repositories/audit_plan_repository.dart';
import '../features/session/session_controller.dart';
import 'providers.dart';

final userStorageProvider = Provider<UserStorage>(
  (ref) => UserStorage(ref.watch(appSupportDirProvider)),
);

final auditCacheProvider = Provider<AuditCache?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return null;
  }
  return AuditCache(ref.watch(userStorageProvider).forUser(userId));
});

final auditPlanApiProvider = Provider<AuditPlanApi>(
  (ref) => HttpAuditPlanApi(ref.watch(apiClientProvider).dio),
);

final auditPlanRepositoryProvider = Provider<AuditPlanRepository?>((ref) {
  final cache = ref.watch(auditCacheProvider);
  if (cache == null) {
    return null;
  }
  return AuditPlanRepository(ref.watch(auditPlanApiProvider), cache);
});
