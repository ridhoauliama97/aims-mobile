import 'dart:io';
import 'dart:typed_data';

import 'package:aims_mobile/core/session/session_store.dart';
import 'package:aims_mobile/data/api/auth_api.dart';
import 'package:aims_mobile/data/models/user_profile.dart';
import 'package:aims_mobile/data/api/audit_api.dart';
import 'package:aims_mobile/data/models/attachment.dart';
import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/data/models/checklist_template.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/outbox/sync_engine.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:dio/dio.dart';

class InMemorySessionStore implements SessionStore {
  InMemorySessionStore({String? initialCookie, Map<String, dynamic>? initialProfile})
    : _cookie = initialCookie,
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

class FakeAdapter implements HttpClientAdapter {
  RequestOptions? lastRequest;
  ResponseBody respond = ResponseBody.fromString('{}', 200);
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
    return respond;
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
  int calls = 0;
  int startCalls = 0;
  int submitCalls = 0;

  @override
  Future<PageResult<AuditPlanSummary>> listMyPlans({int page = 1, int pageSize = 50}) async {
    calls += 1;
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
    if (detailResult == null) {
      throw UnimplementedError();
    }
    return detailResult!;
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
  Future<AuditResponse> respond(String itemId, String response, String? remarks) async {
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
        const Finding(id: 'f1', findingNo: 'F-1', status: 'open', title: 'Temuan');
  }
}

class FakeSyncController extends SyncController {
  @override
  SyncState build() => const SyncState();

  @override
  Future<SyncOutcome?> syncNow() async => null;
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
