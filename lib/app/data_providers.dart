import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage/user_storage.dart';
import '../core/connectivity/connectivity_monitor.dart';
import '../core/connectivity/connectivity_plus_monitor.dart';
import '../data/api/admin_api.dart';
import '../data/api/audit_api.dart';
import '../data/api/bulk_action_api.dart';
import '../data/api/comment_api.dart';
import '../data/api/audit_checklist_api.dart';
import '../data/api/audit_log_api.dart';
import '../data/api/audit_program_api.dart';
import '../data/api/executive_api.dart';
import '../data/api/five_s_template_api.dart';
import '../data/api/notification_api.dart';
import '../data/api/search_api.dart';
import '../data/api/workspace_api.dart';
import '../data/api/module_dashboard_api.dart';
import '../data/api/p3_record_api.dart';
import '../data/api/five_s_api.dart';
import '../data/api/capa_api.dart';
import '../data/api/home_api.dart';
import '../data/api/p3_api.dart';
import '../data/api/report_center_api.dart';
import '../data/cache/capa_cache.dart';
import '../data/cache/p3_cache.dart';
import '../data/repositories/capa_repository.dart';
import '../data/repositories/capa_evidence_repository.dart';
import '../data/repositories/p3_evidence_repository.dart';
import '../data/repositories/p3_repository.dart';
import '../data/repositories/home_repository.dart';
import '../data/repositories/report_center_repository.dart';
import '../data/api/finding_api.dart';
import '../data/api/lookup_api.dart';
import '../data/cache/audit_cache.dart';
import '../data/repositories/finding_repository.dart';
import '../data/repositories/finding_evidence_repository.dart';
import '../data/cache/five_s_cache.dart';
import '../data/outbox/outbox_queue.dart';
import '../data/outbox/outbox_store.dart';
import '../data/media/media_picker.dart';
import '../data/media/media_storage.dart';
import '../data/outbox/sync_engine.dart';
import '../data/repositories/evidence_repository.dart';
import '../data/models/admin.dart';
import '../data/models/audit_log.dart';
import '../data/models/comment.dart';
import '../data/models/audit_program.dart';
import '../data/models/checklist_template.dart';
import '../data/models/executive_summary.dart';
import '../data/models/notification.dart';
import '../data/models/search.dart';
import '../data/models/workspace.dart';
import '../data/models/five_s_template.dart';
import '../data/models/module_dashboard.dart';
import '../data/models/p3_records.dart';
import '../data/models/five_s_schedule.dart';
import '../data/models/lookup_option.dart';
import '../data/models/page_result.dart';
import '../data/repositories/admin_repository.dart';
import '../data/repositories/audit_checklist_repository.dart';
import '../data/repositories/bulk_action_repository.dart';
import '../data/repositories/comment_repository.dart';
import '../data/repositories/audit_log_repository.dart';
import '../data/repositories/audit_program_repository.dart';
import '../data/repositories/executive_repository.dart';
import '../data/repositories/five_s_template_repository.dart';
import '../data/repositories/notification_repository.dart';
import '../data/repositories/search_repository.dart';
import '../data/repositories/workspace_repository.dart';
import '../data/repositories/module_dashboard_repository.dart';
import '../data/repositories/p3_record_repository.dart';
import '../data/repositories/audit_execution_repository.dart';
import '../data/repositories/audit_plan_repository.dart';
import '../data/repositories/five_s_evidence_repository.dart';
import '../data/repositories/five_s_repository.dart';
import '../data/repositories/lookup_repository.dart';
import '../features/audits/audit_plan_draft_store.dart';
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

final auditPlanDraftStoreProvider = Provider<AuditPlanDraftStore?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return null;
  }
  return AuditPlanDraftStore(ref.watch(userStorageProvider).forUser(userId));
});

final auditPlanDraftProvider = FutureProvider<AuditPlanDraftSnapshot?>((
  ref,
) async {
  final store = ref.watch(auditPlanDraftStoreProvider);
  return store?.load();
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

final lookupApiProvider = Provider<LookupApi>(
  (ref) => HttpLookupApi(ref.watch(apiClientProvider).dio),
);

final homeApiProvider = Provider<HomeApi>(
  (ref) => HttpHomeApi(ref.watch(apiClientProvider).dio),
);

final homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => HomeRepository(ref.watch(homeApiProvider)),
);

final reportCenterApiProvider = Provider<ReportCenterApi>(
  (ref) => HttpReportCenterApi(ref.watch(apiClientProvider).dio),
);

final reportCenterRepositoryProvider = Provider<ReportCenterRepository>(
  (ref) => ReportCenterRepository(ref.watch(reportCenterApiProvider)),
);

final lookupRepositoryProvider = Provider<LookupRepository>((ref) {
  ref.watch(currentUserIdProvider);
  return LookupRepository(ref.watch(lookupApiProvider));
});

final findingTypesProvider = FutureProvider<List<LookupOption>>(
  (ref) => ref.watch(lookupRepositoryProvider).options('/finding-types'),
);

final findingClassificationsProvider = FutureProvider<List<LookupOption>>(
  (ref) =>
      ref.watch(lookupRepositoryProvider).options('/finding-classifications'),
);

String? lookupLabelFor(List<LookupOption> options, String? id) {
  if (id == null) {
    return null;
  }
  for (final option in options) {
    if (option.id == id) {
      return option.label;
    }
  }
  return null;
}

final findingApiProvider = Provider<FindingApi>(
  (ref) => HttpFindingApi(ref.watch(apiClientProvider).dio),
);

final findingEvidenceApiProvider = Provider<FindingEvidenceApi>(
  (ref) => HttpFindingEvidenceApi(ref.watch(apiClientProvider).dio),
);

final findingRepositoryProvider = Provider<FindingRepository>((ref) {
  ref.watch(currentUserIdProvider);
  return FindingRepository(ref.watch(findingApiProvider));
});

final findingEvidenceRepositoryProvider =
    Provider<FindingEvidenceRepository?>((ref) {
      final queue = ref.watch(outboxQueueProvider);
      final media = ref.watch(mediaStorageProvider);
      if (queue == null || media == null) {
        return null;
      }
      return FindingEvidenceRepository(
        api: ref.watch(findingEvidenceApiProvider),
        queue: queue,
        media: media,
      );
    });

final organizationUnitsProvider = FutureProvider<Map<String, String>>(
  (ref) => ref.watch(lookupRepositoryProvider).organizationUnits(),
);

final businessProcessesProvider =
    FutureProvider.autoDispose<List<LookupOption>>(
      (ref) => ref.watch(lookupRepositoryProvider).options('/business-processes'),
    );

final usersProvider = FutureProvider<Map<String, String>>(
  (ref) => ref.watch(lookupRepositoryProvider).users(),
);

final auditProgramsProvider = FutureProvider<Map<String, String>>(
  (ref) => ref.watch(lookupRepositoryProvider).auditPrograms(),
);

final checklistTemplatesProvider = FutureProvider<List<ChecklistTemplate>>((
  ref,
) async {
  final repository = ref.watch(auditPlanRepositoryProvider);
  if (repository == null) {
    return const [];
  }
  return repository.checklistTemplates();
});

final auditChecklistApiProvider = Provider<AuditChecklistApi>(
  (ref) => HttpAuditChecklistApi(ref.watch(apiClientProvider).dio),
);

final auditChecklistRepositoryProvider = Provider<AuditChecklistRepository>(
  (ref) => AuditChecklistRepository(ref.watch(auditChecklistApiProvider)),
);

final checklistAdminTemplatesProvider =
    FutureProvider.autoDispose<List<ChecklistTemplate>>(
      (ref) => ref.watch(auditChecklistRepositoryProvider).templates(),
    );

final auditLogApiProvider = Provider<AuditLogApi>(
  (ref) => HttpAuditLogApi(ref.watch(apiClientProvider).dio),
);

final auditLogRepositoryProvider = Provider<AuditLogRepository>(
  (ref) => AuditLogRepository(ref.watch(auditLogApiProvider)),
);

final auditLogListProvider = FutureProvider.autoDispose<List<AuditLogEntry>>(
  (ref) => ref.watch(auditLogRepositoryProvider).listAll(),
);

final executiveApiProvider = Provider<ExecutiveApi>(
  (ref) => HttpExecutiveApi(ref.watch(apiClientProvider).dio),
);

final executiveRepositoryProvider = Provider<ExecutiveRepository>(
  (ref) => ExecutiveRepository(ref.watch(executiveApiProvider)),
);

final executiveSummaryProvider =
    FutureProvider.autoDispose.family<ExecutiveSummary, int>((ref, year) {
      final repository = ref.watch(executiveRepositoryProvider);
      return repository.summary(
        periodStart: '$year-01-01',
        periodEnd: '$year-12-31',
      );
    });

final notificationApiProvider = Provider<NotificationApi>(
  (ref) => HttpNotificationApi(ref.watch(apiClientProvider).dio),
);

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(notificationApiProvider)),
);

final notificationSummaryProvider =
    FutureProvider.autoDispose<NotificationSummaryData>(
      (ref) => ref.watch(notificationRepositoryProvider).summary(),
    );

final searchApiProvider = Provider<SearchApi>(
  (ref) => HttpSearchApi(ref.watch(apiClientProvider).dio),
);

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SearchRepository(ref.watch(searchApiProvider)),
);

final searchQueryProvider = FutureProvider.autoDispose
    .family<List<AppSearchGroup>, String>(
      (ref, query) => ref.watch(searchRepositoryProvider).search(query),
    );

final workspaceApiProvider = Provider<WorkspaceApi>(
  (ref) => HttpWorkspaceApi(ref.watch(apiClientProvider).dio),
);

final workspaceRepositoryProvider = Provider<WorkspaceRepository>(
  (ref) => WorkspaceRepository(ref.watch(workspaceApiProvider)),
);

final savedViewsProvider = FutureProvider.autoDispose
    .family<List<SavedView>, String>(
      (ref, scope) => ref.watch(workspaceRepositoryProvider).savedViews(scope),
    );

final favoritesProvider = FutureProvider.autoDispose<List<WorkspaceFavorite>>(
  (ref) => ref.watch(workspaceRepositoryProvider).favorites(),
);

final adminApiProvider = Provider<AdminApi>(
  (ref) => HttpAdminApi(ref.watch(apiClientProvider).dio),
);

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(adminApiProvider)),
);

final adminUsersProvider = FutureProvider.autoDispose
    .family<PageResult<AdminUser>, ({String query, String status})>(
      (ref, filter) => ref
          .watch(adminRepositoryProvider)
          .users(
            q: filter.query.isEmpty ? null : filter.query,
            status: filter.status.isEmpty ? null : filter.status,
          ),
    );

final adminUserDetailProvider = FutureProvider.autoDispose
    .family<AdminUser, String>(
      (ref, id) => ref.watch(adminRepositoryProvider).user(id),
    );

final adminOrgUnitsProvider = FutureProvider.autoDispose
    .family<PageResult<AdminOrgUnit>, String>(
      (ref, query) => ref
          .watch(adminRepositoryProvider)
          .orgUnits(q: query.isEmpty ? null : query),
    );

final adminOrgUnitDetailProvider = FutureProvider.autoDispose
    .family<AdminOrgUnit, String>(
      (ref, id) => ref.watch(adminRepositoryProvider).orgUnit(id),
    );

final adminAllOrgUnitsProvider =
    FutureProvider.autoDispose<List<AdminOrgUnit>>(
      (ref) async =>
          (await ref.watch(adminRepositoryProvider).orgUnits()).items,
    );

final commentApiProvider = Provider<CommentApi>(
  (ref) => HttpCommentApi(ref.watch(apiClientProvider).dio),
);

final commentRepositoryProvider = Provider<CommentRepository>(
  (ref) => CommentRepository(ref.watch(commentApiProvider)),
);

final commentsProvider = FutureProvider.autoDispose
    .family<List<EntityComment>, ({String entityType, String entityId})>(
      (ref, key) => ref
          .watch(commentRepositoryProvider)
          .list(entityType: key.entityType, entityId: key.entityId),
    );

final bulkActionApiProvider = Provider<BulkActionApi>(
  (ref) => HttpBulkActionApi(ref.watch(apiClientProvider).dio),
);

final bulkActionRepositoryProvider = Provider<BulkActionRepository>(
  (ref) => BulkActionRepository(ref.watch(bulkActionApiProvider)),
);

final fiveSTemplateApiProvider = Provider<FiveSTemplateApi>(
  (ref) => HttpFiveSTemplateApi(ref.watch(apiClientProvider).dio),
);

final fiveSTemplateRepositoryProvider = Provider<FiveSTemplateRepository>(
  (ref) => FiveSTemplateRepository(ref.watch(fiveSTemplateApiProvider)),
);

final fiveSTemplateListProvider = FutureProvider.autoDispose<List<FiveSTemplate>>(
  (ref) => ref.watch(fiveSTemplateRepositoryProvider).templates(),
);

final auditProgramApiProvider = Provider<AuditProgramApi>(
  (ref) => HttpAuditProgramApi(ref.watch(apiClientProvider).dio),
);

final auditProgramRepositoryProvider = Provider<AuditProgramRepository>(
  (ref) => AuditProgramRepository(ref.watch(auditProgramApiProvider)),
);

final auditProgramListProvider =
    FutureProvider.autoDispose<List<AuditProgram>>(
      (ref) => ref.watch(auditProgramRepositoryProvider).listAll(),
    );

final auditQuestionBanksProvider =
    FutureProvider.autoDispose<List<LookupOption>>(
      (ref) => ref.watch(lookupRepositoryProvider).options('/audit-question-banks'),
    );

final isoRequirementsProvider = FutureProvider.autoDispose<List<LookupOption>>(
  (ref) => ref.watch(lookupRepositoryProvider).options('/iso-requirements'),
);

final masterActivitiesProvider = FutureProvider.autoDispose<List<LookupOption>>(
  (ref) => ref.watch(lookupRepositoryProvider).options('/master-activities'),
);

final moduleDashboardApiProvider = Provider<ModuleDashboardApi>(
  (ref) => HttpModuleDashboardApi(ref.watch(apiClientProvider).dio),
);

final moduleDashboardRepositoryProvider = Provider<ModuleDashboardRepository>(
  (ref) => ModuleDashboardRepository(ref.watch(moduleDashboardApiProvider)),
);

final fiveSDashboardProvider =
    FutureProvider.autoDispose.family<FiveSDashboard, int>((ref, year) {
      final repository = ref.watch(moduleDashboardRepositoryProvider);
      return repository.fiveSDashboard(
        periodStart: '$year-01-01',
        periodEnd: '$year-12-31',
      );
    });

final p3DashboardProvider =
    FutureProvider.autoDispose.family<P3Dashboard, int>((ref, year) {
      final repository = ref.watch(moduleDashboardRepositoryProvider);
      return repository.p3Dashboard(
        periodStart: '$year-01-01',
        periodEnd: '$year-12-31',
      );
    });

final auditExecutionApiProvider = Provider<AuditExecutionApi>(
  (ref) => HttpAuditExecutionApi(ref.watch(apiClientProvider).dio),
);

final auditExecutionRepositoryProvider = Provider<AuditExecutionRepository?>((
  ref,
) {
  final cache = ref.watch(auditCacheProvider);
  if (cache == null) {
    return null;
  }
  return AuditExecutionRepository(ref.watch(auditExecutionApiProvider), cache);
});

final outboxQueueProvider = Provider<OutboxQueue?>((ref) {
  final cache = ref.watch(auditCacheProvider);
  if (cache == null) {
    return null;
  }
  return OutboxQueue(OutboxStore(cache.store));
});

final syncEngineProvider = Provider<SyncEngine?>((ref) {
  final queue = ref.watch(outboxQueueProvider);
  final cache = ref.watch(auditCacheProvider);
  if (queue == null || cache == null) {
    return null;
  }
  return SyncEngine(
    queue: queue,
    executionApi: ref.watch(auditExecutionApiProvider),
    cache: cache,
    evidenceApi: ref.watch(evidenceApiProvider),
    mediaStorage: ref.watch(mediaStorageProvider),
    fiveSApi: ref.watch(fiveSApiProvider),
    fiveSEvidenceApi: ref.watch(fiveSEvidenceApiProvider),
    fiveSCache: ref.watch(fiveSCacheProvider),
    p3Api: ref.watch(p3ApiProvider),
    p3EvidenceApi: ref.watch(p3EvidenceApiProvider),
    p3Cache: ref.watch(p3CacheProvider),
    capaApi: ref.watch(capaApiProvider),
    capaEvidenceApi: ref.watch(capaEvidenceApiProvider),
    capaCache: ref.watch(capaCacheProvider),
    findingEvidenceApi: ref.watch(findingEvidenceApiProvider),
  );
});

final connectivityMonitorProvider = Provider<ConnectivityMonitor>(
  (ref) => ConnectivityPlusMonitor(),
);

final connectivityOnlineProvider = StreamProvider<bool>((ref) async* {
  final monitor = ref.watch(connectivityMonitorProvider);
  yield await monitor.isOnline();
  yield* monitor.onOnline;
});

final mediaPickerProvider = Provider<MediaPicker>(
  (ref) => ImagePickerMediaPicker(),
);

final mediaStorageProvider = Provider<MediaStorage?>((ref) {
  final cache = ref.watch(auditCacheProvider);
  if (cache == null) {
    return null;
  }
  return MediaStorage(cache.store.root);
});

final evidenceApiProvider = Provider<EvidenceApi>(
  (ref) => HttpEvidenceApi(ref.watch(apiClientProvider).dio),
);

final evidenceRepositoryProvider = Provider<EvidenceRepository?>((ref) {
  final queue = ref.watch(outboxQueueProvider);
  final media = ref.watch(mediaStorageProvider);
  if (queue == null || media == null) {
    return null;
  }
  return EvidenceRepository(
    api: ref.watch(evidenceApiProvider),
    queue: queue,
    media: media,
  );
});

final fiveSCacheProvider = Provider<FiveSCache?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return null;
  }
  return FiveSCache(ref.watch(userStorageProvider).forUser(userId));
});

final fiveSApiProvider = Provider<FiveSApi>(
  (ref) => HttpFiveSApi(ref.watch(apiClientProvider).dio),
);

final fiveSEvidenceApiProvider = Provider<FiveSEvidenceApi>(
  (ref) => HttpFiveSEvidenceApi(ref.watch(apiClientProvider).dio),
);

final fiveSRepositoryProvider = Provider<FiveSRepository?>((ref) {
  final cache = ref.watch(fiveSCacheProvider);
  if (cache == null) {
    return null;
  }
  return FiveSRepository(ref.watch(fiveSApiProvider), cache);
});

final fiveSAreasProvider = FutureProvider<List<FiveSArea>>((ref) async {
  final repository = ref.watch(fiveSRepositoryProvider);
  if (repository == null) {
    return const [];
  }
  return repository.areas();
});

final fiveSEvidenceRepositoryProvider = Provider<FiveSEvidenceRepository?>((
  ref,
) {
  final queue = ref.watch(outboxQueueProvider);
  final media = ref.watch(mediaStorageProvider);
  if (queue == null || media == null) {
    return null;
  }
  return FiveSEvidenceRepository(
    api: ref.watch(fiveSEvidenceApiProvider),
    queue: queue,
    media: media,
  );
});

final p3ApiProvider = Provider<P3Api>(
  (ref) => HttpP3Api(ref.watch(apiClientProvider).dio),
);

final p3RecordApiProvider = Provider<P3RecordApi>(
  (ref) => HttpP3RecordApi(ref.watch(apiClientProvider).dio),
);

final p3RecordRepositoryProvider = Provider<P3RecordRepository>(
  (ref) => P3RecordRepository(ref.watch(p3RecordApiProvider)),
);

final p3CoachingListProvider =
    FutureProvider.autoDispose<List<CoachingRecord>>(
      (ref) => ref.watch(p3RecordRepositoryProvider).coachingAll(),
    );

final p3EvidenceApiProvider = Provider<P3EvidenceApi>(
  (ref) => HttpP3EvidenceApi(ref.watch(apiClientProvider).dio),
);

final p3CacheProvider = Provider<P3Cache?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return null;
  }
  return P3Cache(ref.watch(userStorageProvider).forUser(userId));
});

final p3RepositoryProvider = Provider<P3Repository?>((ref) {
  final cache = ref.watch(p3CacheProvider);
  if (cache == null) {
    return null;
  }
  return P3Repository(ref.watch(p3ApiProvider), cache);
});

final p3EmployeesProvider = FutureProvider<Map<String, String>>((ref) async {
  final repository = ref.watch(p3RepositoryProvider);
  if (repository == null) {
    return const {};
  }
  return repository.employees();
});

final employeesProvider = p3EmployeesProvider;

final capaApiProvider = Provider<CapaApi>(
  (ref) => HttpCapaApi(ref.watch(apiClientProvider).dio),
);

final capaEvidenceApiProvider = Provider<CapaEvidenceApi>(
  (ref) => HttpCapaEvidenceApi(ref.watch(apiClientProvider).dio),
);

final capaCacheProvider = Provider<CapaCache?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return null;
  }
  return CapaCache(ref.watch(userStorageProvider).forUser(userId));
});

final capaRepositoryProvider = Provider<CapaRepository?>((ref) {
  final cache = ref.watch(capaCacheProvider);
  if (cache == null) {
    return null;
  }
  return CapaRepository(
    ref.watch(capaApiProvider),
    cache,
    evidenceApi: ref.watch(capaEvidenceApiProvider),
  );
});

final capaEvidenceRepositoryProvider = Provider<CapaEvidenceRepository?>((ref) {
  final queue = ref.watch(outboxQueueProvider);
  final media = ref.watch(mediaStorageProvider);
  if (queue == null || media == null) {
    return null;
  }
  return CapaEvidenceRepository(
    api: ref.watch(capaEvidenceApiProvider),
    queue: queue,
    media: media,
  );
});

final p3EvidenceRepositoryProvider = Provider<P3EvidenceRepository?>((ref) {
  final queue = ref.watch(outboxQueueProvider);
  final media = ref.watch(mediaStorageProvider);
  if (queue == null || media == null) {
    return null;
  }
  return P3EvidenceRepository(
    api: ref.watch(p3EvidenceApiProvider),
    queue: queue,
    media: media,
  );
});
