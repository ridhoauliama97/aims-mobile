import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/session/session_store.dart';
import 'package:aims_mobile/data/api/auth_api.dart';
import 'package:aims_mobile/data/api/home_api.dart';
import 'package:aims_mobile/data/api/lookup_api.dart';
import 'package:aims_mobile/data/models/user_profile.dart';
import 'package:aims_mobile/data/models/app_release.dart';
import 'package:aims_mobile/features/update/update_service.dart';
import 'package:aims_mobile/data/api/audit_api.dart';
import 'package:aims_mobile/data/api/audit_checklist_api.dart';
import 'package:aims_mobile/data/api/comment_api.dart';
import 'package:aims_mobile/data/api/notification_api.dart';
import 'package:aims_mobile/data/models/comment.dart';
import 'package:aims_mobile/data/models/notification.dart';
import 'package:aims_mobile/data/api/finding_api.dart';
import 'package:aims_mobile/data/api/five_s_api.dart';
import 'package:aims_mobile/data/api/capa_api.dart';
import 'package:aims_mobile/data/api/p3_api.dart';
import 'package:aims_mobile/data/api/report_center_api.dart';
import 'package:aims_mobile/data/models/attachment.dart';
import 'package:aims_mobile/data/models/five_s_assessment.dart';
import 'package:aims_mobile/data/models/five_s_item.dart';
import 'package:aims_mobile/data/models/five_s_schedule.dart';
import 'package:aims_mobile/data/models/capa_detail.dart';
import 'package:aims_mobile/data/models/capa_summary.dart';
import 'package:aims_mobile/data/models/p3_assessment.dart';
import 'package:aims_mobile/data/models/p3_item.dart';
import 'package:aims_mobile/data/models/p3_schedule.dart';
import 'package:aims_mobile/data/models/report_center.dart';
import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/data/models/audit_plan_draft.dart';
import 'package:aims_mobile/data/models/checklist_template.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/data/models/finding_detail.dart';
import 'package:aims_mobile/data/models/lookup_option.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/outbox/sync_engine.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:dio/dio.dart';

import 'fixtures.dart';

class InMemorySessionStore implements SessionStore {
  InMemorySessionStore({
    String? initialCookie,
    Map<String, dynamic>? initialProfile,
  }) : _cookie = initialCookie,
       _profile = initialProfile;

  String? _cookie;
  Map<String, dynamic>? _profile;

  @override
  Future<String?> readCookie() async => _cookie;

  @override
  Future<void> writeCookie(String value) async {
    _cookie = value;
  }

  @override
  Future<void> clearCookie() async {
    _cookie = null;
  }

  @override
  Future<Map<String, dynamic>?> readProfile() async => _profile;

  @override
  Future<void> writeProfile(Map<String, dynamic> json) async {
    _profile = json;
  }

  @override
  Future<void> clearProfile() async {
    _profile = null;
  }
}

class EmptyCommentApi implements CommentApi {
  @override
  Future<List<EntityComment>> list({
    required String entityType,
    required String entityId,
  }) async => const [];

  @override
  Future<EntityComment> create({
    required String entityType,
    required String entityId,
    required String body,
  }) async => EntityComment(
    id: 'comment',
    entityType: entityType,
    entityId: entityId,
    body: body,
    authorUserId: 'user-1',
    authorName: 'Demo User',
    authorUsername: 'demo',
    createdAt: DateTime.utc(2026, 12, 17),
  );
}

class FakeNotificationApi implements NotificationApi {
  NotificationSummaryData data = const NotificationSummaryData(
    unreadCount: 0,
    items: [],
  );
  int markReadCalls = 0;
  int markAllReadCalls = 0;

  @override
  Future<NotificationSummaryData> summary() async => data;

  @override
  Future<void> markRead(String recipientId) async {
    markReadCalls += 1;
  }

  @override
  Future<void> markAllRead() async {
    markAllReadCalls += 1;
  }
}

class FakeAdapter implements HttpClientAdapter {
  RequestOptions? lastRequest;
  ResponseBody respond = ResponseBody.fromString('{}', 200);
  ResponseBody Function()? respondFactory;
  Object? error;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    if (error != null) {
      throw error!;
    }
    return respondFactory?.call() ?? respond;
  }

  @override
  void close({bool force = false}) {}
}

class FakeAuthApi implements AuthApi {
  UserProfile? profile;
  Object? loginError;
  Object? meError;
  int loginCalls = 0;

  @override
  Future<void> login(String username, String password) async {
    loginCalls += 1;
    if (loginError != null) {
      throw loginError!;
    }
  }

  @override
  Future<UserProfile> me() async {
    if (meError != null) {
      throw meError!;
    }
    return profile!;
  }

  @override
  Future<void> logout() async {}

  Uint8List avatarBytes = Uint8List(0);

  @override
  Future<Uint8List> avatar() async => avatarBytes;
}

class FakeAuditPlanApi implements AuditPlanApi {
  PageResult<AuditPlanSummary> firstPage = const PageResult(
    items: [],
    page: 1,
    pageSize: 50,
    total: 0,
  );
  PageResult<AuditPlanSummary>? nextPage;
  AuditPlanDetail? detailResult;
  AuditPlanDetail? startResult;
  List<ChecklistTemplate> templates = const [];
  Object? error;
  Object? startError;
  AuditPlanDetail? submitResult;
  Object? submitError;
  int listCalls = 0;
  int startCalls = 0;
  int submitCalls = 0;
  bool? lastMine;
  final List<String> calls = [];
  AuditPlanDraft? lastPlanDraft;
  AuditScopeDraft? lastScope;
  AuditAuditorDraft? lastAuditor;
  AuditScheduleDraft? lastSchedule;
  final List<AuditScopeDraft> scopes = [];
  final List<AuditAuditorDraft> auditors = [];
  final List<String> transitions = [];
  int createdPlans = 0;
  int schedules = 0;
  bool failScheduleOnce = false;
  AuditPlanDetail? createResult;
  Object? createError;
  Object? addScopeError;
  Object? addAuditorError;
  Object? addScheduleError;
  Object? transitionError;
  final Map<String, Object?> transitionErrors = {};

  @override
  Future<PageResult<AuditPlanSummary>> listPlans({
    bool mine = true,
    int page = 1,
    int pageSize = 50,
  }) async {
    listCalls += 1;
    lastMine = mine;
    if (error != null) {
      throw error!;
    }
    if (page == 1) {
      return firstPage;
    }
    return nextPage ?? firstPage;
  }

  @override
  Future<AuditPlanDetail> detail(String planId) async {
    calls.add('detail');
    if (detailResult == null) {
      throw UnimplementedError();
    }
    return detailResult!;
  }

  @override
  Future<AuditPlanDetail> createPlan(AuditPlanDraft draft) async {
    calls.add('create');
    createdPlans += 1;
    lastPlanDraft = draft;
    if (createError != null) {
      throw createError!;
    }
    return createResult ?? detailFixture();
  }

  @override
  Future<void> addScope(String planId, AuditScopeDraft draft) async {
    calls.add('scope');
    lastScope = draft;
    if (addScopeError != null) {
      throw addScopeError!;
    }
    scopes.add(draft);
  }

  @override
  Future<void> addAuditor(String planId, AuditAuditorDraft draft) async {
    calls.add('auditor');
    lastAuditor = draft;
    if (addAuditorError != null) {
      throw addAuditorError!;
    }
    auditors.add(draft);
  }

  @override
  Future<void> addSchedule(String planId, AuditScheduleDraft draft) async {
    calls.add('schedule');
    lastSchedule = draft;
    if (failScheduleOnce) {
      failScheduleOnce = false;
      throw const AppFailure(message: 'offline', isNetwork: true);
    }
    if (addScheduleError != null) {
      throw addScheduleError!;
    }
    schedules += 1;
  }

  @override
  Future<void> transitionPlan(
    String planId,
    String action, {
    String? comment,
  }) async {
    calls.add(action);
    transitions.add(action);
    final actionError = transitionErrors[action];
    if (actionError != null) {
      throw actionError;
    }
    if (transitionError != null) {
      throw transitionError!;
    }
  }

  @override
  Future<List<ChecklistTemplate>> checklistTemplates() async => templates;

  @override
  Future<AuditPlanDetail> startAudit(
    String planId, {
    required String versionId,
    String? auditeeUnitId,
    String? comment,
  }) async {
    startCalls += 1;
    if (startError != null) {
      throw startError!;
    }
    return startResult ?? detailResult!;
  }

  @override
  Future<AuditPlanDetail> submitAudit(String planId, {String? comment}) async {
    submitCalls += 1;
    if (submitError != null) {
      throw submitError!;
    }
    return submitResult ?? detailResult!;
  }
}

class FakeAuditExecutionApi implements AuditExecutionApi {
  AuditExecution? result;
  Object? error;
  int calls = 0;
  final List<String> requestedIds = [];

  AuditResponse? respondResult;
  Object? respondError;
  Future<void>? respondGate;
  int respondCalls = 0;

  @override
  Future<AuditExecution> execution(String executionId) async {
    calls += 1;
    requestedIds.add(executionId);
    if (error != null) {
      throw error!;
    }
    return result!;
  }

  @override
  Future<AuditResponse> respond(
    String itemId,
    String response,
    String? remarks,
  ) async {
    respondCalls += 1;
    final gate = respondGate;
    if (gate != null) {
      await gate;
    }
    if (respondError != null) {
      throw respondError!;
    }
    return respondResult ??
        AuditResponse(
          id: 'r-$respondCalls',
          response: response,
          remarks: remarks,
          respondedAt: null,
        );
  }

  Finding? findingResult;
  Object? findingError;
  int findingCalls = 0;

  @override
  Future<Finding> raiseFinding(String itemId, FindingDraft draft) async {
    findingCalls += 1;
    if (findingError != null) {
      throw findingError!;
    }
    return findingResult ??
        const Finding(
          id: 'f1',
          findingNo: 'F-1',
          status: 'open',
          title: 'Temuan',
        );
  }
}

class FakeSyncController extends SyncController {
  @override
  SyncState build() => const SyncState();

  @override
  Future<SyncOutcome?> syncNow() async => null;
}

class FakeSessionController extends SessionController {
  FakeSessionController({this.session});

  final SessionState? session;

  @override
  SessionState build() =>
      session ?? SessionAuthenticated(profile: profileFixture);
}

class FakeEvidenceApi implements EvidenceApi {
  Attachment? uploadResult;
  Object? uploadError;
  int uploadCalls = 0;
  final List<String> keys = [];
  final List<String> fileNames = [];

  @override
  Future<Attachment> upload(
    String itemId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
  }) async {
    uploadCalls += 1;
    keys.add(idempotencyKey);
    fileNames.add(fileName);
    if (uploadError != null) {
      throw uploadError!;
    }
    return uploadResult ??
        Attachment(
          attachmentId: 'a-$uploadCalls',
          fileName: fileName,
          contentType: contentType,
          sizeBytes: await file.length(),
          createdAt: DateTime.now().toIso8601String(),
        );
  }

  @override
  Future<List<Attachment>> list(String itemId) async => const [];

  @override
  Future<Uint8List> download(String attachmentId) async => Uint8List(0);
}

class FakeFiveSApi implements FiveSApi {
  PageResult<FiveSScheduleSummary> firstPage = const PageResult(
    items: [],
    page: 1,
    pageSize: 50,
    total: 0,
  );
  PageResult<FiveSScheduleSummary>? nextPage;
  FiveSScheduleDetail? detailResult;
  FiveSScheduleDetail? startResult;
  FiveSScheduleDetail? completeResult;
  FiveSScheduleDetail? evaluateGapsResult;
  FiveSAssessment? assessmentResult;
  FiveSItem? updateResult;
  List<FiveSArea> areasResult = const [];
  Object? error;
  Object? startError;
  Object? assessError;
  Object? calculateError;
  Object? completeError;
  Object? evaluateGapsError;
  Object? updateError;
  int listCalls = 0;
  int startCalls = 0;
  int assessCalls = 0;
  int calculateCalls = 0;
  int completeCalls = 0;
  int evaluateGapsCalls = 0;
  String? lastVerificationSummary;
  String? lastEffectivenessResult;
  int updateCalls = 0;
  int createCalls = 0;
  int scheduleCalls = 0;
  Map<String, dynamic>? lastUpdate;
  String? lastAssessorUserId;
  FiveSScheduleDraft? lastDraft;
  FiveSScheduleSummary? createResult;
  Object? createError;
  Object? scheduleError;

  @override
  Future<PageResult<FiveSScheduleSummary>> listSchedules({
    String? assessorUserId,
    int page = 1,
    int pageSize = 50,
    String? status,
  }) async {
    listCalls += 1;
    lastAssessorUserId = assessorUserId;
    if (error != null) {
      throw error!;
    }
    if (page == 1) {
      return firstPage;
    }
    return nextPage ?? firstPage;
  }

  @override
  Future<FiveSScheduleSummary> createSchedule(FiveSScheduleDraft draft) async {
    createCalls += 1;
    lastDraft = draft;
    if (createError != null) {
      throw createError!;
    }
    return createResult ?? fiveSScheduleSummaryFixture();
  }

  @override
  Future<FiveSScheduleDetail> detail(String scheduleId) async {
    if (detailResult == null) {
      throw UnimplementedError();
    }
    return detailResult!;
  }

  @override
  Future<void> schedule(String scheduleId) async {
    scheduleCalls += 1;
    if (scheduleError != null) {
      throw scheduleError!;
    }
  }

  @override
  Future<void> start(String scheduleId) async {
    startCalls += 1;
    if (startError != null) {
      throw startError!;
    }
    if (startResult != null) {
      detailResult = startResult;
    }
  }

  @override
  Future<void> assess(String scheduleId) async {
    assessCalls += 1;
    if (assessError != null) {
      throw assessError!;
    }
  }

  @override
  Future<void> calculate(String scheduleId) async {
    calculateCalls += 1;
    if (calculateError != null) {
      throw calculateError!;
    }
  }

  @override
  Future<void> complete(
    String scheduleId, {
    required String verificationSummary,
    required String effectivenessResult,
  }) async {
    completeCalls += 1;
    lastVerificationSummary = verificationSummary;
    lastEffectivenessResult = effectivenessResult;
    if (completeError != null) {
      throw completeError!;
    }
    if (completeResult != null) {
      detailResult = completeResult;
    }
  }

  @override
  Future<void> evaluateGaps(String scheduleId) async {
    evaluateGapsCalls += 1;
    if (evaluateGapsError != null) {
      throw evaluateGapsError!;
    }
    if (evaluateGapsResult != null) {
      detailResult = evaluateGapsResult;
    }
  }

  @override
  Future<FiveSAssessment> assessment(String assessmentId) async {
    if (assessmentResult == null) {
      throw UnimplementedError();
    }
    return assessmentResult!;
  }

  @override
  Future<FiveSItem> updateItem(
    String itemId,
    Map<String, dynamic> payload,
  ) async {
    updateCalls += 1;
    lastUpdate = payload;
    if (updateError != null) {
      throw updateError!;
    }
    return updateResult ?? fiveSItemFixture();
  }

  @override
  Future<List<FiveSArea>> areas() async => areasResult;
}

class FakeFiveSEvidenceApi implements FiveSEvidenceApi {
  Attachment? uploadResult;
  Object? uploadError;
  int uploadCalls = 0;
  final List<String> keys = [];
  final List<String> roles = [];
  List<Attachment> listResult = const [];
  int listCalls = 0;

  @override
  Future<Attachment> upload(
    String itemId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
    required String role,
  }) async {
    uploadCalls += 1;
    keys.add(idempotencyKey);
    roles.add(role);
    if (uploadError != null) {
      throw uploadError!;
    }
    return uploadResult ??
        Attachment(
          attachmentId: 'a-$uploadCalls',
          fileName: fileName,
          contentType: contentType,
          sizeBytes: await file.length(),
          createdAt: DateTime.now().toIso8601String(),
        );
  }

  @override
  Future<List<Attachment>> list(String itemId) async {
    listCalls += 1;
    return listResult;
  }

  @override
  Future<Uint8List> download(String attachmentId) async => Uint8List(0);
}

class FakeP3Api implements P3Api {
  PageResult<P3ScheduleSummary> firstPage = const PageResult(
    items: [],
    page: 1,
    pageSize: 50,
    total: 0,
  );
  PageResult<P3ScheduleSummary>? nextPage;
  P3ScheduleDetail? detailResult;
  P3ScheduleDetail? startResult;
  P3ScheduleDetail? verifyResult;
  P3ScheduleDetail? rejectResult;
  P3Assessment? assessmentResult;
  P3Item? updateResult;
  Map<String, String> employeesResult = const {};
  Object? error;
  Object? startError;
  Object? submitError;
  Object? beginVerificationError;
  Object? verifyError;
  Object? rejectError;
  Object? assessmentError;
  Object? updateError;
  int listCalls = 0;
  int startCalls = 0;
  int submitCalls = 0;
  int beginVerificationCalls = 0;
  int verifyCalls = 0;
  int rejectCalls = 0;
  String? lastVerificationSummary;
  String? lastEffectivenessResult;
  String? lastRejectComment;
  int assessmentCalls = 0;
  int updateCalls = 0;
  int createCalls = 0;
  int scheduleCalls = 0;
  int lswCalls = 0;
  Map<String, dynamic>? lastUpdate;
  String? lastAssessorUserId;
  P3ScheduleDraft? lastDraft;
  P3ScheduleSummary? createResult;
  LeaderStandardWorkRef? lswResult;
  Object? createError;
  Object? scheduleError;
  Object? lswError;

  @override
  Future<PageResult<P3ScheduleSummary>> listSchedules({
    String? assessorUserId,
    int page = 1,
    int pageSize = 50,
    String? status,
  }) async {
    listCalls += 1;
    lastAssessorUserId = assessorUserId;
    if (error != null) {
      throw error!;
    }
    if (page > 1 && nextPage != null) {
      return nextPage!;
    }
    return firstPage;
  }

  @override
  Future<P3ScheduleSummary> createSchedule(P3ScheduleDraft draft) async {
    createCalls += 1;
    lastDraft = draft;
    if (createError != null) {
      throw createError!;
    }
    return createResult ?? p3ScheduleSummaryFixture();
  }

  @override
  Future<P3ScheduleDetail> detail(String scheduleId) async {
    if (error != null) {
      throw error!;
    }
    return detailResult!;
  }

  @override
  Future<LeaderStandardWorkRef> leaderStandardWork(String id) async {
    lswCalls += 1;
    if (lswError != null) {
      throw lswError!;
    }
    return lswResult!;
  }

  @override
  Future<void> schedule(String scheduleId) async {
    scheduleCalls += 1;
    if (scheduleError != null) {
      throw scheduleError!;
    }
  }

  @override
  Future<void> start(String scheduleId) async {
    startCalls += 1;
    if (startError != null) {
      throw startError!;
    }
    if (startResult != null) {
      detailResult = startResult;
    }
  }

  @override
  Future<void> submit(String scheduleId) async {
    submitCalls += 1;
    if (submitError != null) {
      throw submitError!;
    }
  }

  @override
  Future<void> beginVerification(String scheduleId) async {
    beginVerificationCalls += 1;
    if (beginVerificationError != null) {
      throw beginVerificationError!;
    }
  }

  @override
  Future<void> verify(
    String scheduleId, {
    required String verificationSummary,
    required String effectivenessResult,
  }) async {
    verifyCalls += 1;
    lastVerificationSummary = verificationSummary;
    lastEffectivenessResult = effectivenessResult;
    if (verifyError != null) {
      throw verifyError!;
    }
    if (verifyResult != null) {
      detailResult = verifyResult;
    }
  }

  @override
  Future<void> reject(String scheduleId, {required String comment}) async {
    rejectCalls += 1;
    lastRejectComment = comment;
    if (rejectError != null) {
      throw rejectError!;
    }
    if (rejectResult != null) {
      detailResult = rejectResult;
    }
  }

  @override
  Future<P3Assessment> assessment(String assessmentId) async {
    assessmentCalls += 1;
    if (assessmentError != null) {
      throw assessmentError!;
    }
    return assessmentResult!;
  }

  @override
  Future<P3Item> updateItem(String itemId, Map<String, dynamic> payload) async {
    updateCalls += 1;
    lastUpdate = payload;
    if (updateError != null) {
      throw updateError!;
    }
    return updateResult!;
  }

  @override
  Future<Map<String, String>> employees() async {
    if (error != null) {
      throw error!;
    }
    return employeesResult;
  }
}

class FakeP3EvidenceApi implements P3EvidenceApi {
  Attachment? uploadResult;
  Object? uploadError;
  int uploadCalls = 0;
  final List<String> keys = [];
  final List<String> roles = [];
  List<Attachment> listResult = const [];
  int listCalls = 0;
  int downloadCalls = 0;

  @override
  Future<Attachment> upload(
    String itemId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
    required String role,
  }) async {
    uploadCalls += 1;
    keys.add(idempotencyKey);
    roles.add(role);
    if (uploadError != null) {
      throw uploadError!;
    }
    return uploadResult ??
        Attachment(
          attachmentId: 'a-$uploadCalls',
          fileName: fileName,
          contentType: contentType,
          sizeBytes: await file.length(),
          createdAt: DateTime.now().toIso8601String(),
        );
  }

  @override
  Future<List<Attachment>> list(String itemId) async {
    listCalls += 1;
    return listResult;
  }

  @override
  Future<Uint8List> download(String attachmentId) async {
    downloadCalls += 1;
    return Uint8List(0);
  }
}

class FakeCapaApi implements CapaApi {
  PageResult<CapaSummary> firstPage = const PageResult(
    items: [],
    page: 1,
    pageSize: 50,
    total: 0,
  );
  PageResult<CapaSummary>? nextPage;
  CapaDetail? detailResult;
  CapaSummary? updateResult;
  CapaSummary? transitionResult;
  CapaRootCause? rootCauseResult;
  Object? error;
  Object? detailError;
  Object? updateError;
  Object? rootCauseError;
  Object? dueDateError;
  Object? transitionError;
  Object? effectivenessError;
  CapaEffectivenessReview? effectivenessResult;
  int listCalls = 0;
  int detailCalls = 0;
  int updateCalls = 0;
  int rootCauseCalls = 0;
  int updateRootCauseCalls = 0;
  int deleteRootCauseCalls = 0;
  int dueDateCalls = 0;
  int transitionCalls = 0;
  int effectivenessCalls = 0;
  int createCapaCalls = 0;
  String? lastComment;
  bool? lastIsEffective;
  String? lastEffectivenessComment;
  String? lastSourceModule;
  final Map<String?, Completer<void>> listGates = {};
  final Map<String?, PageResult<CapaSummary>> pagesBySource = {};
  Map<String, dynamic>? lastUpdate;
  Map<String, dynamic>? lastRootCause;
  String? lastUpdateRootCauseId;
  Map<String, dynamic>? lastUpdateRootCause;
  String? lastTransition;
  String? createCapaFindingId;
  Map<String, dynamic>? lastCreateCapaPayload;
  CapaSummary? createCapaResult;
  Object? createCapaError;

  @override
  Future<CapaSummary> createCapa(
    String findingId,
    Map<String, dynamic> payload,
  ) async {
    createCapaCalls += 1;
    createCapaFindingId = findingId;
    lastCreateCapaPayload = payload;
    if (createCapaError != null) {
      throw createCapaError!;
    }
    return createCapaResult ?? capaSummaryFixture();
  }

  @override
  Future<PageResult<CapaSummary>> list({
    int page = 1,
    int pageSize = 50,
    String? status,
    String? sourceModule,
  }) async {
    listCalls += 1;
    lastSourceModule = sourceModule;
    final gate = listGates[sourceModule];
    if (gate != null) {
      await gate.future;
    }
    if (error != null) {
      throw error!;
    }
    if (page > 1 && nextPage != null) {
      return nextPage!;
    }
    return pagesBySource[sourceModule] ?? firstPage;
  }

  @override
  Future<CapaDetail> detail(String id) async {
    detailCalls += 1;
    if (detailError != null) {
      throw detailError!;
    }
    return detailResult!;
  }

  @override
  Future<CapaSummary> updateFields(
    String id,
    Map<String, dynamic> payload,
  ) async {
    updateCalls += 1;
    lastUpdate = payload;
    if (updateError != null) {
      throw updateError!;
    }
    return updateResult ?? capaSummaryFixture();
  }

  @override
  Future<CapaRootCause> addRootCause(
    String id,
    Map<String, dynamic> payload,
  ) async {
    rootCauseCalls += 1;
    lastRootCause = payload;
    if (rootCauseError != null) {
      throw rootCauseError!;
    }
    return rootCauseResult ?? capaRootCauseFixture();
  }

  @override
  Future<CapaRootCause> updateRootCause(
    String id,
    String rootCauseId,
    Map<String, dynamic> payload,
  ) async {
    updateRootCauseCalls += 1;
    lastUpdateRootCauseId = rootCauseId;
    lastUpdateRootCause = payload;
    if (rootCauseError != null) {
      throw rootCauseError!;
    }
    return CapaRootCause(
      id: rootCauseId,
      method: payload['method'] as String?,
      causeDescription:
          payload['cause_description'] as String? ?? 'Akar masalah',
      isPrimary: payload['is_primary'] as bool? ?? false,
      sequenceNo: null,
    );
  }

  @override
  Future<void> deleteRootCause(String id, String rootCauseId) async {
    deleteRootCauseCalls += 1;
    if (error != null) {
      throw error!;
    }
  }

  @override
  Future<CapaSummary> changeDueDate(
    String id,
    DateTime dueDate,
    String reason,
  ) async {
    dueDateCalls += 1;
    if (dueDateError != null) {
      throw dueDateError!;
    }
    return updateResult ?? capaSummaryFixture();
  }

  @override
  Future<CapaSummary> transition(
    String id,
    String action, {
    String? comment,
  }) async {
    transitionCalls += 1;
    lastTransition = action;
    lastComment = comment;
    if (transitionError != null) {
      throw transitionError!;
    }
    return transitionResult ?? capaSummaryFixture();
  }

  @override
  Future<CapaEffectivenessReview> recordEffectiveness(
    String id, {
    required bool isEffective,
    String? comment,
  }) async {
    effectivenessCalls += 1;
    lastIsEffective = isEffective;
    lastEffectivenessComment = comment;
    if (effectivenessError != null) {
      throw effectivenessError!;
    }
    return effectivenessResult ??
        CapaEffectivenessReview(
          id: 'er-$effectivenessCalls',
          isEffective: isEffective,
          comment: comment,
          reviewerUserId: 'user-1',
          reviewedAt: DateTime.utc(2026, 12, 12),
        );
  }
}

class FakeCapaEvidenceApi implements CapaEvidenceApi {
  Attachment? uploadResult;
  Object? uploadError;
  int uploadCalls = 0;
  final List<String> keys = [];
  final List<String> roles = [];
  List<Attachment> listResult = const [];
  int listCalls = 0;
  int downloadCalls = 0;

  @override
  Future<Attachment> upload(
    String capaId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
    required String role,
  }) async {
    uploadCalls += 1;
    keys.add(idempotencyKey);
    roles.add(role);
    if (uploadError != null) {
      throw uploadError!;
    }
    return uploadResult ??
        Attachment(
          attachmentId: 'a-$uploadCalls',
          fileName: fileName,
          contentType: contentType,
          sizeBytes: await file.length(),
          createdAt: DateTime.now().toIso8601String(),
        );
  }

  @override
  Future<List<Attachment>> list(String capaId) async {
    listCalls += 1;
    return listResult;
  }

  @override
  Future<Uint8List> download(String attachmentId) async {
    downloadCalls += 1;
    return Uint8List(0);
  }
}

class FakeFindingEvidenceApi implements FindingEvidenceApi {
  Attachment? uploadResult;
  Object? uploadError;
  int uploadCalls = 0;
  final List<String> keys = [];
  final List<String> roles = [];
  List<Attachment> listResult = const [];
  int listCalls = 0;
  int downloadCalls = 0;

  @override
  Future<Attachment> upload(
    String findingId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
    required String role,
  }) async {
    uploadCalls += 1;
    keys.add(idempotencyKey);
    roles.add(role);
    if (uploadError != null) {
      throw uploadError!;
    }
    return uploadResult ??
        Attachment(
          attachmentId: 'a-$uploadCalls',
          fileName: fileName,
          contentType: contentType,
          sizeBytes: await file.length(),
          createdAt: DateTime.now().toIso8601String(),
        );
  }

  @override
  Future<List<Attachment>> list(String findingId) async {
    listCalls += 1;
    return listResult;
  }

  @override
  Future<Uint8List> download(String attachmentId) async {
    downloadCalls += 1;
    return Uint8List(0);
  }
}

class FakeReportCenterApi implements ReportCenterApi {
  List<ReportEndpoint> endpointsResult = [];
  Object? endpointsError;
  Map<String, List<ReportCatalogItem>> catalogs = {};
  Object? catalogError;
  ReportJob? runResult;
  Object? runError;
  List<ReportJob> jobResults = [];
  Object? jobError;
  Uint8List downloadResult = Uint8List.fromList([1, 2, 3]);
  Object? downloadError;
  int runCalls = 0;
  int jobCalls = 0;
  int downloadCalls = 0;
  String? lastType;
  Map<String, dynamic>? lastParams;

  @override
  Future<List<ReportEndpoint>> endpoints() async {
    if (endpointsError != null) throw endpointsError!;
    return endpointsResult;
  }

  @override
  Future<List<ReportCatalogItem>> catalog(String endpointId) async {
    if (catalogError != null) throw catalogError!;
    return catalogs[endpointId] ?? const [];
  }

  @override
  Future<ReportJob> run(
    String endpointId,
    String type,
    Map<String, dynamic> params,
  ) async {
    runCalls += 1;
    lastType = type;
    lastParams = params;
    if (runError != null) throw runError!;
    return runResult ?? ReportJob(id: 'j1', type: type, status: 'pending');
  }

  @override
  Future<ReportJob> job(String endpointId, String jobId) async {
    jobCalls += 1;
    if (jobError != null) throw jobError!;
    if (jobResults.isEmpty) {
      return ReportJob(id: jobId, type: '', status: 'completed');
    }
    return jobResults.removeAt(0);
  }

  @override
  Future<Uint8List> download(String endpointId, String jobId) async {
    downloadCalls += 1;
    if (downloadError != null) throw downloadError!;
    return downloadResult;
  }
}

class FakeFindingApi implements FindingApi {
  PageResult<Finding> listResult = const PageResult(
    items: [],
    page: 1,
    pageSize: 50,
    total: 0,
  );
  List<Finding> myFindingsResult = const [];
  FindingDetail? detailResult;
  Finding? createResult;
  Object? error;
  Object? detailError;
  int listCalls = 0;
  String? lastSourceModule;
  int myFindingsCalls = 0;
  int detailCalls = 0;
  int createCalls = 0;
  int updateCalls = 0;
  int transitionCalls = 0;
  FindingDraft? lastCreate;
  Map<String, dynamic>? lastUpdate;
  Finding? updateResult;
  Object? updateError;
  String? lastTransitionAction;
  String? lastComment;
  String? lastAssigneeUserId;
  String? lastAssigneeEmployeeId;
  String? lastAssigneeUnitId;

  @override
  Future<PageResult<Finding>> list({
    int page = 1,
    int pageSize = 50,
    String? status,
    String? sourceModule,
  }) async {
    listCalls += 1;
    lastSourceModule = sourceModule;
    if (error != null) {
      throw error!;
    }
    return listResult;
  }

  @override
  Future<List<Finding>> myFindings() async {
    myFindingsCalls += 1;
    if (error != null) {
      throw error!;
    }
    return myFindingsResult;
  }

  @override
  Future<Finding> create(FindingDraft draft) async {
    createCalls += 1;
    lastCreate = draft;
    if (error != null) {
      throw error!;
    }
    return createResult ?? findingFixture(id: 'created');
  }

  @override
  Future<Finding> update(String id, Map<String, dynamic> payload) async {
    updateCalls += 1;
    lastUpdate = payload;
    if (updateError != null) {
      throw updateError!;
    }
    return updateResult ??
        Finding(
          id: id,
          findingNo: 'FND-2026-0001',
          status: 'assigned',
          title: payload['title'] as String? ?? 'Temuan',
        );
  }

  @override
  Future<FindingDetail> detail(String id) async {
    detailCalls += 1;
    if (detailError != null) {
      throw detailError!;
    }
    return detailResult!;
  }

  @override
  Future<Finding> transition(
    String id,
    String action, {
    String? comment,
    String? assigneeUserId,
    String? assigneeEmployeeId,
    String? assigneeOrganizationUnitId,
  }) async {
    transitionCalls += 1;
    lastTransitionAction = action;
    lastComment = comment;
    lastAssigneeUserId = assigneeUserId;
    lastAssigneeEmployeeId = assigneeEmployeeId;
    lastAssigneeUnitId = assigneeOrganizationUnitId;
    if (error != null) {
      throw error!;
    }
    return findingFixture(status: 'rejected');
  }
}

class FakeLookupApi implements LookupApi {
  Map<String, String> organizationUnitsResult = {};
  Map<String, String> usersResult = {};
  Map<String, String> auditProgramsResult = {};
  Map<String, List<LookupOption>> optionsResult = {};
  Map<String, Map<String, dynamic>> rawResult = {};
  int organizationUnitCalls = 0;
  int auditProgramCalls = 0;
  int optionCalls = 0;
  int rawCalls = 0;
  String? lastOptionPath;
  String? lastOptionQuery;
  String? lastRawPath;
  String? lastRawId;

  @override
  Future<Map<String, dynamic>> raw(String path, String id) async {
    rawCalls += 1;
    lastRawPath = path;
    lastRawId = id;
    return rawResult[id] ?? const {};
  }

  @override
  Future<List<LookupOption>> options(
    String path, {
    String? query,
    int pageSize = 50,
  }) async {
    optionCalls += 1;
    lastOptionPath = path;
    lastOptionQuery = query;
    final rows = optionsResult[path] ?? const <LookupOption>[];
    final term = query?.trim().toLowerCase() ?? '';
    if (term.isEmpty) {
      return rows;
    }
    return rows
        .where((option) => option.label.toLowerCase().contains(term))
        .toList(growable: false);
  }

  @override
  Future<Map<String, String>> organizationUnits() async {
    organizationUnitCalls += 1;
    return organizationUnitsResult;
  }

  @override
  Future<Map<String, String>> users() async => usersResult;

  @override
  Future<Map<String, String>> auditPrograms() async {
    auditProgramCalls += 1;
    return auditProgramsResult;
  }
}

class FakeHomeApi implements HomeApi {
  Map<String, dynamic> myWorkResult = {
    'audit': {
      'summary': {'todo': 0, 'waiting': 0, 'overdue': 0, 'total': 0},
      'items': <dynamic>[],
    },
  };
  Object? myWorkError;
  int myWorkCalls = 0;
  List<Map<String, dynamic>> auditRows = [];
  List<Map<String, dynamic>> fiveSRows = [];
  List<Map<String, dynamic>> p3Rows = [];
  List<Map<String, dynamic>> capaRows = [];
  Object? auditError;
  Object? fiveSError;
  Object? p3Error;
  Object? capaError;
  String? lastFiveSUserId;
  String? lastP3UserId;
  bool? lastAuditMine;

  Future<List<Map<String, dynamic>>> _rows(
    List<Map<String, dynamic>> rows,
    Object? error,
  ) async {
    if (error != null) throw error;
    return rows;
  }

  @override
  Future<Map<String, dynamic>> myWork() async {
    myWorkCalls += 1;
    if (myWorkError != null) {
      throw myWorkError!;
    }
    return myWorkResult;
  }

  @override
  Future<List<Map<String, dynamic>>> auditPlans({required bool mine}) {
    lastAuditMine = mine;
    return _rows(auditRows, auditError);
  }

  @override
  Future<List<Map<String, dynamic>>> fiveSSchedules(String? userId) {
    lastFiveSUserId = userId;
    return _rows(fiveSRows, fiveSError);
  }

  @override
  Future<List<Map<String, dynamic>>> p3Schedules(String? userId) {
    lastP3UserId = userId;
    return _rows(p3Rows, p3Error);
  }

  @override
  Future<List<Map<String, dynamic>>> correctiveActions() =>
      _rows(capaRows, capaError);
}

class FakeAuditChecklistApi implements AuditChecklistApi {
  List<ChecklistTemplate> templatesResult = const [];
  ChecklistTemplateDetail? detailResult;
  String draftId = 'v-draft';
  String newTemplateId = 't-new';
  Object? error;
  Object? publishError;
  Object? createTemplateError;
  final List<String> calls = [];
  String? lastTemplateCode;
  String? lastTemplateName;
  String? lastTemplateDescription;
  String? lastVersionId;
  String? lastSectionTitle;
  String? lastSectionNo;
  int? lastSectionSequence;
  String? lastSectionId;
  String? lastQuestionText;
  String? lastItemNo;
  String? lastGuidance;
  int? lastItemSequence;
  String? lastDeletedId;
  String? lastQuestionBankId;
  String? lastUpdatedItemId;
  String? lastExpectedEvidence;
  bool? lastIsRequired;
  String? lastIsoRequirementId;
  String? lastMasterActivityId;

  @override
  Future<List<ChecklistTemplate>> templates() async {
    if (error != null) throw error!;
    calls.add('templates');
    return templatesResult;
  }

  @override
  Future<ChecklistTemplateDetail> templateDetail(
    String templateId, {
    String? versionId,
  }) async {
    if (error != null) throw error!;
    calls.add('detail:$templateId:${versionId ?? ''}');
    return detailResult!;
  }

  @override
  Future<String> createTemplate({
    required String code,
    required String name,
    String? description,
  }) async {
    if (createTemplateError != null) throw createTemplateError!;
    if (error != null) throw error!;
    calls.add('createTemplate:$code');
    lastTemplateCode = code;
    lastTemplateName = name;
    lastTemplateDescription = description;
    return newTemplateId;
  }

  @override
  Future<String> createDraftVersion(String templateId) async {
    if (error != null) throw error!;
    calls.add('createDraft:$templateId');
    return draftId;
  }

  @override
  Future<void> createSection({
    required String versionId,
    required String title,
    String? sectionNo,
    int? sequenceNo,
  }) async {
    if (error != null) throw error!;
    calls.add('createSection:$versionId');
    lastVersionId = versionId;
    lastSectionTitle = title;
    lastSectionNo = sectionNo;
    lastSectionSequence = sequenceNo;
  }

  @override
  Future<void> createItem({
    required String sectionId,
    required String questionText,
    String? itemNo,
    String? guidance,
    int? sequenceNo,
    String? questionBankId,
  }) async {
    if (error != null) throw error!;
    calls.add('createItem:$sectionId');
    lastSectionId = sectionId;
    lastQuestionText = questionText;
    lastItemNo = itemNo;
    lastGuidance = guidance;
    lastItemSequence = sequenceNo;
    lastQuestionBankId = questionBankId;
  }

  @override
  Future<void> updateItem(
    String itemId, {
    String? questionText,
    String? guidance,
    String? expectedEvidence,
    bool? isRequired,
    String? masterActivityId,
  }) async {
    if (error != null) throw error!;
    calls.add('updateItem:$itemId');
    lastUpdatedItemId = itemId;
    lastQuestionText = questionText;
    lastGuidance = guidance;
    lastExpectedEvidence = expectedEvidence;
    lastIsRequired = isRequired;
    lastMasterActivityId = masterActivityId;
  }

  @override
  Future<void> addIsoLink(String itemId, String isoRequirementId) async {
    if (error != null) throw error!;
    calls.add('addIsoLink:$itemId:$isoRequirementId');
    lastSectionId = itemId;
    lastIsoRequirementId = isoRequirementId;
  }

  @override
  Future<void> removeIsoLink(String linkId) async {
    if (error != null) throw error!;
    calls.add('removeIsoLink:$linkId');
    lastDeletedId = linkId;
  }

  @override
  Future<void> deleteSection(String sectionId) async {
    if (error != null) throw error!;
    calls.add('deleteSection:$sectionId');
    lastDeletedId = sectionId;
  }

  @override
  Future<void> deleteItem(String itemId) async {
    if (error != null) throw error!;
    calls.add('deleteItem:$itemId');
    lastDeletedId = itemId;
  }

  @override
  Future<void> publishVersion(String versionId) async {
    if (publishError != null) throw publishError!;
    if (error != null) throw error!;
    calls.add('publish:$versionId');
    lastVersionId = versionId;
  }
}

class FakeUpdateService implements UpdateService {
  AppVersionInfo current = const AppVersionInfo(
    versionName: '1.0.0',
    buildNumber: 19,
  );
  AppReleaseInfo? latest;
  Object? latestError;
  bool canInstall = true;
  Object? downloadError;
  Object? openError;
  String downloadPath = 'aims-mobile.apk';
  int installSettingsCalls = 0;
  int downloadCalls = 0;
  final List<String> openedPaths = [];
  Future<void> Function(
    AppReleaseInfo release,
    String path,
    void Function(int received, int total)? onProgress,
  )?
  onDownload;

  @override
  Future<AppVersionInfo> currentVersion() async => current;

  @override
  Future<AppReleaseInfo?> latestRelease() async {
    if (latestError != null) {
      throw latestError!;
    }
    return latest;
  }

  @override
  Future<bool> canInstallPackages() async => canInstall;

  @override
  Future<void> openInstallSettings() async {
    installSettingsCalls += 1;
  }

  @override
  Future<String> prepareDownloadPath(AppReleaseInfo release) async =>
      downloadPath;

  @override
  Future<void> downloadUpdate(
    AppReleaseInfo release,
    String path, {
    void Function(int received, int total)? onProgress,
  }) async {
    downloadCalls += 1;
    if (downloadError != null) {
      throw downloadError!;
    }
    final handler = onDownload;
    if (handler != null) {
      await handler(release, path, onProgress);
    } else {
      onProgress?.call(100, 100);
    }
  }

  @override
  Future<void> openInstaller(String path) async {
    if (openError != null) {
      throw openError!;
    }
    openedPaths.add(path);
  }
}
