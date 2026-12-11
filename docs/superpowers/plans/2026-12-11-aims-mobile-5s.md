# AIMS Mobile — 5S v1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the 5S field module to AIMS Mobile: a module hub, assigned 5S schedules, a staged assessment (patrol observation → five-domain scoring → calculate score), photo evidence, and offline outbox support.

**Architecture:** Flutter/Riverpod/Dio app on the existing audit foundation. 5S schedules and assessments are cached per user as JSON; item edits and evidence are queued in the existing outbox, extended with a `module` tag and a `fiveSItem` operation. Transitions (`start`, `assess`, `calculate`) are online-only. The app stops at `calculate`; verification/completion stays on web. No backend changes.

**Tech Stack:** Flutter 3.50.2 / Dart 3.14.2, Material 3, flutter_riverpod 3.5, go_router, dio, flutter_secure_storage, connectivity_plus, image_picker, flutter_image_compress, path_provider, path, uuid, intl. Hand-written models; no code generation.

**Spec:** `docs/superpowers/specs/2026-12-11-aims-mobile-5s-design.md`

## Global Constraints

- Android only, portrait only, minSdk 24. No new dependencies.
- API base: `${API_BASE_URL}/api/v1`; cookie `aims_session`; no Bearer token, no refresh token.
- Timeouts: connect 10 s, receive 20 s, upload 60 s.
- 5S endpoints: `GET /five-s-schedules?assessor_user_id=<me>`, `GET /five-s-schedules/:id`, `POST /five-s-schedules/:id/transitions/{start|assess|calculate}`, `GET /five-s-assessments/:id`, `PATCH /five-s-assessment-items/:id`, evidence under `/five-s-assessment-items/:id/evidence`, lookup `GET /five-s-areas?page_size=500`.
- Backend source of truth is `Z:/aims/aims` + the live DB. Do not use `D:/Projects/panen/aims` for contract decisions.
- Stage rules: `in_progress` accepts only `remarks` and `objective_evidence_summary`; `assessment` accepts `score`, `conformity_result`, `applicability_justification`, `remarks`, `objective_evidence_summary`. Never send score/conformity during observation.
- `calculate` requires: required criteria scored (unless `not_applicable`), required conformity, justification for `not_applicable`, remarks for `partially_conforming`/`nonconforming`, and evidence + objective summary where `evidence_required`.
- Transitions are online-only. Item edits and evidence are outbox operations.
- Per-user storage root: `<app support>/users/<userId>/`. Never flush another user's outbox.
- Photos: camera/gallery, longest edge 1600 px, JPEG quality 80, target < 2 MB.
- UI copy Bahasa Indonesia; dates `id_ID`; light theme only.
- Visual tokens: Barlow, Barlow Semi Condensed, IBM Plex Mono; navy `#1E3A5F`, action blue `#2563EB`, paper `#F8FAFC`, border `#E2E8F0`, green `#16A34A`, red `#DC2626`, amber `#D97706`.
- One accent (blue), one grey family (slate), shape lock: cards/inputs/buttons 12, badges pill. 48dp touch targets, 4.5:1 contrast, labels, TalkBack, safe areas, text scaling.
- UI work uses `frontend-design`, `ui-taste`, `ui-ux-pro-max`, `ui-design`. No Sleek/design-mobile-apps.
- Page size 50.

## Review Focus

1. **A score or conformity value is sent during `in_progress`.** The UI must hide/disable those fields and the outbox payload must contain only remarks/evidence summary. Test in Task 7.
2. **A failed 5S operation blocks audit uploads.** Modules must flush independently. Test in Task 4.
3. **Discarding a failed item leaves unsaved local values on screen.** Discard must refetch the assessment and restore server values. Test in Task 4 and Task 7.
4. **Calculate is attempted with missing required data.** The app must show the exact missing criteria before calling the server, and the server's 400 must still be displayed. Test in Task 8.
5. **Start/assess/calculate is tapped while offline or with pending edits.** The action must be disabled with a clear message, not queued. Test in Task 6 and Task 8.
6. **A required evidence criterion has no photo or no objective summary.** The calculate guard must list it. Test in Task 8 and Task 9.

---

### Task 1: 5S models, status labels, fixtures

**Files:**
- Create: `lib/data/models/five_s_schedule.dart`
- Create: `lib/data/models/five_s_assessment.dart`
- Create: `lib/data/models/five_s_item.dart`
- Modify: `lib/core/widgets/status_badge.dart`
- Modify: `test/support/fixtures.dart`
- Test: `test/data/models/five_s_models_test.dart`

**Interfaces:**
- Produces: `FiveSScheduleSummary`, `FiveSScheduleDetail`, `FiveSScheduleAssessmentRef`, `FiveSPatrolRef`, `FiveSAreaRef`, `FiveSArea`, `FiveSAssessment`, `FiveSDomain`, `FiveSDomainScore`, `FiveSItem`, `FiveSCriterion`, `FiveSFindingRef`, `FiveSItemUpdate`.
- Produces: `statusLabel('assessment') == 'Penilaian'`, `'score_calculation' == 'Hitung Skor'`, `'gap_evaluated' == 'Evaluasi Gap'`.

- [ ] **Step 1: Write the failing model tests**

`test/data/models/five_s_models_test.dart`:

```dart
test('parses a schedule summary with area and assessor', () {
  final schedule = FiveSScheduleSummary.fromJson({
    'id': 's1',
    'title': 'Patroli 5S Line 1',
    'status': 'scheduled',
    'scheduled_start': '2026-12-12T01:00:00.000Z',
    'five_s_area_id': 'a1',
    'organization_unit_id': 'u1',
    'assessor_user_id': 'user-1',
  });
  expect(schedule.title, 'Patroli 5S Line 1');
  expect(schedule.scheduledStart, DateTime.parse('2026-12-12T01:00:00.000Z'));
  expect(schedule.fiveSAreaId, 'a1');
});

test('parses assessment items with decimal strings and finding', () {
  final assessment = FiveSAssessment.fromJson({
    'id': 'ae1', 'assessment_no': 'AE-1', 'status': 'assessment',
    'total_score': '82.5', 'five_s_schedule_id': 's1',
    'domains': [{'id': 'd1', 'code': 'SORT', 'name': 'Sort', 'sequence_no': 1}],
    'scores': [{'five_s_domain_id': 'd1', 'score': '80'}],
    'items': [{
      'id': 'i1', 'domain_id': 'd1',
      'criterion': {'criterion_no': '1', 'description': 'Barang tidak perlu',
        'max_score': '4', 'weight': '4', 'is_required': true,
        'evidence_required': true, 'acceptance_criteria': 'Tidak ada barang',
        'evidence_guidance': 'Foto area'},
      'score': '3', 'is_gap': false, 'remarks': 'Ada 2 barang',
      'conformity_result': 'partially_conforming',
      'applicability_justification': null,
      'objective_evidence_summary': '2 barang di sudut',
      'evidence_count': 1,
      'finding': {'id': 'f1', 'finding_no': 'FND-1', 'status': 'open'},
    }],
  });
  expect(assessment.totalScore, 82.5);
  expect(assessment.items.single.criterion.maxScore, 4);
  expect(assessment.items.single.score, 3);
  expect(assessment.items.single.finding?.findingNo, 'FND-1');
});

test('fiveSItemUpdate merges and applies only provided fields', () {
  final first = FiveSItemUpdate.remarks('A');
  final merged = first.merge(FiveSItemUpdate.score(2));
  final item = fiveSItemFixture();
  final updated = merged.applyTo(item);
  expect(updated.remarks, 'A');
  expect(updated.score, 2);
  expect(updated.conformityResult, item.conformityResult);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/data/models/five_s_models_test.dart -v`
Expected: FAIL — model files do not exist.

- [ ] **Step 3: Implement the models**

Create the three model files with these exact fields:

`FiveSScheduleSummary`: `id`, `title`, `status`, `scheduledStart`, `fiveSAreaId`, `organizationUnitId`, `assessorUserId`; `fromJson`, `toJson`.
`FiveSScheduleDetail`: `summary`, `area` (`FiveSAreaRef`), `patrol` (`FiveSPatrolRef`), `assessment` (`FiveSScheduleAssessmentRef`), `actions` (`List<WorkflowAction>`), `assessmentObjective`, `successCriteria`, `evidenceExpectation`, `riskContext`; `id` getter; `canStart`, `canAssess`, `canCalculate`; `fromJson`, `toJson`.
`FiveSArea`: `id`, `areaCode`, `areaName`, `label`; `fromJson` reads `area_code`/`area_name`.
`FiveSAssessment`: `id`, `assessmentNo`, `status`, `totalScore`, `fiveSScheduleId`, `completedAt`, `patrol`, `domains`, `scores`, `items`, context fields; `withItem(FiveSItem)`, `withEvidenceCount(String itemId, int count)`, `fromJson`, `toJson`.
`FiveSDomain`: `id`, `code`, `name`, `sequenceNo`.
`FiveSDomainScore`: `fiveSDomainId`, `score`.
`FiveSCriterion`: `criterionNo`, `description`, `maxScore`, `weight`, `isRequired`, `evidenceRequired`, `acceptanceCriteria`, `evidenceGuidance`.
`FiveSFindingRef`: `id`, `findingNo`, `status`.
`FiveSItem`: the fields listed in spec §8.4; `fromJson`, `toJson`.
`FiveSItemUpdate`: private `Map<String, dynamic> fields`; named constructors `score`, `remarks`, `conformity`, `applicability`, `evidenceSummary`; `toJson`, `isEmpty`, `merge`, `applyTo`.

Use `double.tryParse('$value')` for Decimal strings. Treat missing/nil as null. `WorkflowAction` already exists at `lib/data/models/workflow_action.dart`; reuse it.

- [ ] **Step 4: Add status labels and colors**

In `status_badge.dart` add:
```dart
'assessment': 'Penilaian',
'score_calculation': 'Hitung Skor',
'gap_evaluated': 'Evaluasi Gap',
```
`statusColor`: `assessment` → blue, `score_calculation` → pending, `gap_evaluated` → comply.

Add fixtures to `test/support/fixtures.dart` with these signatures:
```dart
FiveSItem fiveSItemFixture({
  String id = 'i1',
  double? score,
  String? remarks,
  String? conformity,
  String? applicability,
  String? evidenceSummary,
  int evidenceCount = 0,
  bool evidenceRequired = false,
});
FiveSAssessment fiveSAssessmentFixture({
  String status = 'in_progress',
  int itemCount = 2,
  bool complete = false,
});
FiveSScheduleSummary fiveSScheduleSummaryFixture({
  String id = 's1',
  String status = 'scheduled',
});
FiveSScheduleDetail fiveSScheduleFixture({
  String status = 'scheduled',
  String? assessmentId,
});
```
`complete: true` fills score, conformity, remarks, and evidence summary on every item so the calculate guard returns empty.

- [ ] **Step 5: Run the tests to verify they pass**

Run: `flutter test test/data/models/five_s_models_test.dart -v`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/data/models/five_s_schedule.dart lib/data/models/five_s_assessment.dart lib/data/models/five_s_item.dart lib/core/widgets/status_badge.dart test/support/fixtures.dart test/data/models/five_s_models_test.dart
git commit -m "feat: add 5S models and status labels"
```

---

### Task 2: 5S API, cache, repository, providers

**Files:**
- Create: `lib/data/api/five_s_api.dart`
- Create: `lib/data/cache/five_s_cache.dart`
- Create: `lib/data/repositories/five_s_repository.dart`
- Modify: `lib/app/data_providers.dart`
- Modify: `test/support/fakes.dart`
- Test: `test/data/api/five_s_api_test.dart`
- Test: `test/data/repositories/five_s_repository_test.dart`

**Interfaces:**
- Produces: `FiveSApi` / `HttpFiveSApi`, `FiveSEvidenceApi` / `HttpFiveSEvidenceApi`, `FiveSCache`, `FiveSRepository`.
- Produces providers: `fiveSCacheProvider`, `fiveSApiProvider`, `fiveSEvidenceApiProvider`, `fiveSRepositoryProvider`, `fiveSAreasProvider`.

- [ ] **Step 1: Write the failing API test**

Use `FakeAdapter` from `test/support/fakes.dart`:

```dart
test('lists schedules with the assessor filter', () async {
  final adapter = FakeAdapter()
    ..respond = ResponseBody.fromString(
      '{"items":[{"id":"s1","title":"Patroli","status":"scheduled","five_s_area_id":"a1"}],"page":1,"page_size":50,"total":1}',
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  final dio = Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter;
  final api = HttpFiveSApi(dio);

  final page = await api.listSchedules(assessorUserId: 'user-1');

  expect(page.items.single.id, 's1');
  expect(adapter.lastRequest!.queryParameters['assessor_user_id'], 'user-1');
  expect(adapter.lastRequest!.path, '/five-s-schedules');
});

test('patches an item and posts transitions on the 5S paths', () async {
  final adapter = FakeAdapter()
    ..respond = ResponseBody.fromString(
      '{"id":"i1","score":"2","criterion":{"criterion_no":"1","description":"x","max_score":"4","is_required":true}}',
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  final dio = Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter;
  final api = HttpFiveSApi(dio);

  await api.updateItem('i1', {'score': 2});
  expect(adapter.lastRequest!.method, 'PATCH');
  expect(adapter.lastRequest!.path, '/five-s-assessment-items/i1');

  await api.start('s1');
  expect(adapter.lastRequest!.path, '/five-s-schedules/s1/transitions/start');
  await api.assess('s1');
  await api.calculate('s1');
  expect(adapter.lastRequest!.path, '/five-s-schedules/s1/transitions/calculate');
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/data/api/five_s_api_test.dart -v`
Expected: FAIL — files do not exist.

- [ ] **Step 3: Implement the API**

`FiveSApi`:
```dart
Future<PageResult<FiveSScheduleSummary>> listSchedules({required String assessorUserId, int page = 1, int pageSize = 50, String? status});
Future<FiveSScheduleDetail> schedule(String scheduleId);
Future<void> start(String scheduleId);
Future<void> assess(String scheduleId);
Future<void> calculate(String scheduleId);
Future<FiveSAssessment> assessment(String assessmentId);
Future<FiveSItem> updateItem(String itemId, Map<String, dynamic> payload);
Future<List<FiveSArea>> areas();
```
`HttpFiveSApi` uses `queryParameters: {'assessor_user_id': assessorUserId, 'page': page, 'page_size': pageSize, if (status != null) 'status': status}`. Transitions `POST .../transitions/{action}` with `data: const {}`. `areas()` GET `/five-s-areas` with `page_size: 500`, parse `items`.

`FiveSEvidenceApi`:
```dart
Future<Attachment> upload(String itemId, File file, {required String idempotencyKey, required String fileName, required String contentType, required String role});
Future<List<Attachment>> list(String itemId);
Future<Uint8List> download(String attachmentId);
```
`HttpFiveSEvidenceApi.upload` mirrors `HttpEvidenceApi.upload` but posts to `/five-s-assessment-items/$itemId/evidence` with `queryParameters: {'evidence_role': role}`. `download` uses `/attachments/$attachmentId/download`.

Add `FakeFiveSApi` and `FakeFiveSEvidenceApi` to `test/support/fakes.dart`:
```dart
class FakeFiveSApi implements FiveSApi {
  PageResult<FiveSScheduleSummary> firstPage = const PageResult(items: [], page: 1, pageSize: 50, total: 0);
  PageResult<FiveSScheduleSummary>? nextPage;
  FiveSScheduleDetail? detailResult;
  FiveSAssessment? assessmentResult;
  FiveSItem? updateResult;
  List<FiveSArea> areasResult = const [];
  Object? error;
  Object? startError;
  Object? assessError;
  Object? calculateError;
  Object? updateError;
  int listCalls = 0;
  int startCalls = 0;
  int assessCalls = 0;
  int calculateCalls = 0;
  int updateCalls = 0;
  Map<String, dynamic>? lastUpdate;
  // listSchedules, schedule, start, assess, calculate, assessment, updateItem, areas
}

class FakeFiveSEvidenceApi implements FiveSEvidenceApi {
  Attachment? uploadResult;
  Object? uploadError;
  int uploadCalls = 0;
  final List<String> keys = [];
  final List<String> roles = [];
  // upload, list, download
}
```
`start`, `assess`, and `calculate` increment their counters and throw the matching error. `updateItem` records `lastUpdate` and returns `updateResult` or a fixture item.

- [ ] **Step 4: Write the failing repository test**

```dart
test('loads cached schedules before the network', () async {
  final cache = FiveSCache(LocalStore(dir));
  await cache.saveSchedules(
    PageResult(items: [fiveSScheduleSummaryFixture()], page: 1, pageSize: 50, total: 1),
    append: false,
  );
  final repo = FiveSRepository(FakeFiveSApi(), cache);

  final page = await repo.cachedSchedules();
  expect(page!.items.single.id, 's1');
});

test('updates an item in the cached assessment', () async {
  final cache = FiveSCache(LocalStore(dir));
  await cache.saveAssessment(fiveSAssessmentFixture());
  final repo = FiveSRepository(FakeFiveSApi(), cache);

  final updated = await repo.updateLocalItem('ae1', 'i1', FiveSItemUpdate.remarks('Baru'));
  expect(updated.items.first.remarks, 'Baru');
  expect((await cache.loadAssessment('ae1'))!.items.first.remarks, 'Baru');
});
```

- [ ] **Step 5: Implement the cache and repository**

`FiveSCache` paths: `five-s/schedules.json`, `five-s/schedules/<id>.json`, `five-s/assessments/<id>.json`, `five-s/areas.json`. Mirror `AuditCache` with `saveSchedules(PageResult, {required bool append})`, `loadSchedules`, `saveSchedule`, `loadSchedule`, `saveAssessment`, `loadAssessment`, `saveAreas`, `loadAreas`.

`FiveSRepository`:
```dart
Future<PageResult<FiveSScheduleSummary>?> cachedSchedules();
Future<PageResult<FiveSScheduleSummary>> fetchFirstPage(String assessorUserId);
Future<PageResult<FiveSScheduleSummary>> fetchNextPage(String assessorUserId, int page);
Future<FiveSScheduleDetail?> cachedSchedule(String id);
Future<FiveSScheduleDetail> refreshSchedule(String id);
Future<FiveSAssessment?> cachedAssessment(String id);
Future<FiveSAssessment> refreshAssessment(String id);
Future<FiveSAssessment> updateLocalItem(String assessmentId, String itemId, FiveSItemUpdate update);
Future<void> start(String scheduleId);
Future<void> assess(String scheduleId);
Future<void> calculate(String scheduleId);
Future<List<FiveSArea>> areas();
```
Use `mapDioFailure` around API calls. `updateLocalItem` loads the cached assessment, applies the update to the item, saves, and returns. `areas()` returns cached areas when present, otherwise fetches and caches.

- [ ] **Step 6: Add providers**

In `lib/app/data_providers.dart`:
```dart
final fiveSCacheProvider = Provider<FiveSCache?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  return FiveSCache(ref.watch(userStorageProvider).forUser(userId));
});
final fiveSApiProvider = Provider<FiveSApi>((ref) => HttpFiveSApi(ref.watch(apiClientProvider).dio));
final fiveSEvidenceApiProvider = Provider<FiveSEvidenceApi>((ref) => HttpFiveSEvidenceApi(ref.watch(apiClientProvider).dio));
final fiveSRepositoryProvider = Provider<FiveSRepository?>((ref) {
  final cache = ref.watch(fiveSCacheProvider);
  if (cache == null) return null;
  return FiveSRepository(ref.watch(fiveSApiProvider), cache);
});
final fiveSAreasProvider = FutureProvider<List<FiveSArea>>((ref) async {
  final repository = ref.watch(fiveSRepositoryProvider);
  if (repository == null) return const [];
  return repository.areas();
});
```

- [ ] **Step 7: Run the tests to verify they pass**

Run: `flutter test test/data/api/five_s_api_test.dart test/data/repositories/five_s_repository_test.dart -v`
Expected: PASS.

- [ ] **Step 8: Commit**

```bash
git add lib/data/api/five_s_api.dart lib/data/cache/five_s_cache.dart lib/data/repositories/five_s_repository.dart lib/app/data_providers.dart test/support/fakes.dart test/data/api/five_s_api_test.dart test/data/repositories/five_s_repository_test.dart
git commit -m "feat: add 5S API, cache, and repository"
```

---

### Task 3: Extend the outbox for 5S

**Files:**
- Modify: `lib/data/outbox/outbox_operation.dart`
- Modify: `lib/data/outbox/outbox_queue.dart`
- Test: `test/data/outbox/outbox_operation_test.dart`
- Test: `test/data/outbox/outbox_queue_test.dart`

**Interfaces:**
- Produces: `OutboxModule { audit, fiveS }`, `OutboxKind.fiveSItem`, `OutboxOperation.module`, `OutboxOperation.evidenceRole`.
- Produces: `OutboxQueue.enqueueFiveSItem(String assessmentId, String itemId, Map<String, dynamic> payload)`, `enqueueEvidence(..., {OutboxModule module = OutboxModule.audit, String? evidenceRole})`.

- [ ] **Step 1: Write the failing operation test**

```dart
test('old operations without module default to audit', () {
  final op = OutboxOperation.fromJson({
    'id': 'o1', 'kind': 'respond', 'execution_id': 'e1', 'entity_id': 'i1',
    'payload': {'response': 'comply'}, 'created_at': '2026-12-01T00:00:00.000Z',
  });
  expect(op.module, OutboxModule.audit);
  expect(op.evidenceRole, isNull);
});

test('round-trips module and evidence role', () {
  final op = OutboxOperation(
    id: 'o1', kind: OutboxKind.evidence, module: OutboxModule.fiveS,
    executionId: 'ae1', entityId: 'i1', evidenceRole: 'before',
    createdAt: DateTime.utc(2026, 12, 1),
  );
  final restored = OutboxOperation.fromJson(op.toJson());
  expect(restored.module, OutboxModule.fiveS);
  expect(restored.evidenceRole, 'before');
});
```

- [ ] **Step 2: Write the failing queue test**

```dart
test('coalesces repeated 5S item edits into one operation', () async {
  await queue.enqueueFiveSItem('ae1', 'i1', {'remarks': 'A'});
  await queue.enqueueFiveSItem('ae1', 'i1', {'score': 3});
  expect(queue.pendingCount, 1);
  expect(queue.operations.single.payload, {'remarks': 'A', 'score': 3});
});

test('a later edit resets a failed 5S operation', () async {
  await queue.enqueueFiveSItem('ae1', 'i1', {'score': 9});
  await queue.markFailed(queue.operations.single.id, 'too high');
  await queue.enqueueFiveSItem('ae1', 'i1', {'score': 3});
  final op = queue.operations.single;
  expect(op.failed, isFalse);
  expect(op.lastError, isNull);
  expect(op.payload['score'], 3);
});

test('evidence carries the module and role', () async {
  await queue.enqueueEvidence('ae1', 'i1',
    mediaPath: '/tmp/p.jpg', fileName: 'p.jpg', contentType: 'image/jpeg',
    idempotencyKey: 'k1', module: OutboxModule.fiveS, evidenceRole: 'after');
  expect(queue.operations.single.module, OutboxModule.fiveS);
  expect(queue.operations.single.evidenceRole, 'after');
});
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `flutter test test/data/outbox/outbox_operation_test.dart test/data/outbox/outbox_queue_test.dart -v`
Expected: FAIL — `OutboxModule`, `fiveSItem`, and `enqueueFiveSItem` do not exist.

- [ ] **Step 4: Implement**

`OutboxOperation`: add `module` (default `OutboxModule.audit`) and `evidenceRole`; `fromJson` defaults missing module to audit; `toJson` writes both; `copyWith` preserves them.

`OutboxQueue.enqueueFiveSItem`: `ensureLoaded`; find an existing `fiveSItem` with the same `entityId`; if found and not in-flight, replace with `copyWith(payload: {...existing.payload, ...payload}, failed: false, clearError: true)`; otherwise add a new op with `module: OutboxModule.fiveS`, `executionId: assessmentId`. Persist.

`enqueueEvidence`: add optional `module`/`evidenceRole` and pass them to the operation.

`discard`: `fiveSItem` falls through to the existing "remove only this id" branch; verify with a test that discarding a 5S item does not remove audit operations.

- [ ] **Step 5: Run the tests to verify they pass**

Run: `flutter test test/data/outbox/outbox_operation_test.dart test/data/outbox/outbox_queue_test.dart -v`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/data/outbox/outbox_operation.dart lib/data/outbox/outbox_queue.dart test/data/outbox/outbox_operation_test.dart test/data/outbox/outbox_queue_test.dart
git commit -m "feat: tag outbox operations by module and add 5S item ops"
```

---

### Task 4: Sync engine and sync controller for 5S

**Files:**
- Modify: `lib/data/outbox/sync_engine.dart`
- Modify: `lib/features/sync/sync_controller.dart`
- Modify: `lib/features/sync/sync_sheet.dart`
- Modify: `lib/app/data_providers.dart` (`syncEngineProvider`)
- Test: `test/data/outbox/five_s_sync_test.dart`
- Test: `test/features/sync/sync_controller_test.dart`

**Interfaces:**
- Consumes: `FiveSApi`, `FiveSEvidenceApi`, `FiveSCache` from Task 2; `OutboxModule`/`fiveSItem` from Task 3.
- Produces: `SyncOutcome.changedFiveSAssessmentIds`; `SyncController.retry(OutboxOperation)`; 5S branch in `discard`.

- [ ] **Step 1: Write the failing sync engine tests**

`test/data/outbox/five_s_sync_test.dart`:

```dart
test('flushes a 5S item update and refreshes the cached assessment', () async {
  final api = FakeFiveSApi()
    ..updateResult = fiveSItemFixture(remarks: 'Baru', score: 3);
  final engine = SyncEngine(
    queue: queue, executionApi: FakeAuditExecutionApi(), cache: cache,
    fiveSApi: api, fiveSEvidenceApi: FakeFiveSEvidenceApi(), fiveSCache: fiveSCache,
  );
  await fiveSCache.saveAssessment(fiveSAssessmentFixture());
  await queue.enqueueFiveSItem('ae1', 'i1', {'remarks': 'Baru', 'score': 3});

  final outcome = await engine.flush();

  expect(outcome.status, SyncStatus.done);
  expect(outcome.changedFiveSAssessmentIds, contains('ae1'));
  expect(queue.pendingCount, 0);
  expect((await fiveSCache.loadAssessment('ae1'))!.items.first.remarks, 'Baru');
});

test('uploads 5S evidence with the persisted role', () async {
  final evidence = FakeFiveSEvidenceApi();
  final engine = SyncEngine(
    queue: queue, executionApi: FakeAuditExecutionApi(), cache: cache,
    fiveSApi: FakeFiveSApi(), fiveSEvidenceApi: evidence, fiveSCache: fiveSCache,
  );
  await fiveSCache.saveAssessment(fiveSAssessmentFixture());
  await queue.enqueueEvidence('ae1', 'i1',
    mediaPath: photo.path, fileName: 'p.jpg', contentType: 'image/jpeg',
    idempotencyKey: 'k1', module: OutboxModule.fiveS, evidenceRole: 'before');

  final outcome = await engine.flush();

  expect(outcome.status, SyncStatus.done);
  expect(evidence.roles, ['before']);
  expect(queue.pendingCount, 0);
});

test('a failed 5S operation does not block an audit operation', () async {
  final auditApi = FakeAuditExecutionApi()
    ..respondResult = const AuditResponse(
      id: 'r1', response: 'comply', remarks: null, respondedAt: null,
    );
  final fiveSApi = FakeFiveSApi()..updateError = const AppFailure(message: 'bad', statusCode: 400);
  final engine = SyncEngine(
    queue: queue, executionApi: auditApi, cache: cache,
    fiveSApi: fiveSApi, fiveSEvidenceApi: FakeFiveSEvidenceApi(), fiveSCache: fiveSCache,
  );
  await cache.saveExecution(executionFixture());
  await fiveSCache.saveAssessment(fiveSAssessmentFixture());
  await queue.enqueueFiveSItem('ae1', 'i1', {'score': 9});
  await queue.enqueueRespond('e1', 'i1', 'comply', null);

  final outcome = await engine.flush();

  expect(auditApi.respondCalls, 1);
  expect(queue.operations.where((o) => o.module == OutboxModule.audit), isEmpty);
  expect(queue.operations.where((o) => o.kind == OutboxKind.fiveSItem).single.failed, isTrue);
});
```

Set up `fiveSCache = FiveSCache(LocalStore(dir))` in `setUp`, alongside `cache` and `queue`.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/data/outbox/five_s_sync_test.dart -v`
Expected: FAIL — `SyncEngine` has no 5S dependencies.

- [ ] **Step 3: Implement the sync engine**

Add optional `fiveSApi`, `fiveSEvidenceApi`, `fiveSCache` to `SyncEngine`. Add `changedFiveSAssessmentIds` to `SyncOutcome` (default `const {}`).

Refactor `flush` into per-module passes:

```dart
final operations = queue.operations.toList();
final audit = await _flushModule(operations.where((o) => o.module == OutboxModule.audit), ...);
final fiveS = await _flushModule(operations.where((o) => o.module == OutboxModule.fiveS), ...);
return _merge(audit, fiveS);
```

`_flushModule` keeps the existing FIFO/failed-head logic. `_merge` picks the more severe status: unauthorized > offline > transient > failed > done > idle, and unions changed ids.

In the operation switch:
- `OutboxKind.fiveSItem`: require `fiveSApi`/`fiveSCache`; call `updateItem(entityId, payload)`; load the cached assessment, replace the item via `withItem`, save; add `executionId` to `changedFiveSAssessmentIds`; remove the op.
- `OutboxKind.evidence` with `module == fiveS`: require `fiveSEvidenceApi`/`fiveSCache`; upload with `role: operation.evidenceRole ?? 'evidence'`; update the cached assessment's evidence count; delete the media; add `executionId`; remove the op.
- Audit branches unchanged.

`_handleFailure`: skip the audit finding-409 branch for 5S; 5S 400/409/422 mark failed. Network/5xx/401 behavior is shared.

- [ ] **Step 4: Update the sync controller**

`syncEngineProvider` passes `fiveSApi: ref.watch(fiveSApiProvider)`, `fiveSEvidenceApi: ref.watch(fiveSEvidenceApiProvider)`, `fiveSCache: ref.watch(fiveSCacheProvider)`.

`syncNow`: after the outcome, invalidate `fiveSAssessmentControllerProvider` for `changedFiveSAssessmentIds` (import the controller; family invalidation is safe).

Add:
```dart
Future<void> retry(OutboxOperation operation) async {
  final queue = ref.read(outboxQueueProvider);
  if (queue == null) return;
  await queue.retry(operation.id);
  await syncNow();
}
```

`discard`: before the audit `respond` branch, add:
```dart
if (operation.module == OutboxModule.fiveS) {
  if (operation.kind == OutboxKind.evidence && operation.mediaPath != null) {
    await ref.read(mediaStorageProvider)?.delete(operation.mediaPath!);
  }
  await queue.discard(operation.id);
  final repository = ref.read(fiveSRepositoryProvider);
  if (repository != null) {
    try {
      await repository.refreshAssessment(operation.executionId);
    } catch (_) {
      // Keep the cache when the refetch fails; the next refresh will restore it.
    }
  }
  ref.invalidate(fiveSAssessmentControllerProvider(operation.executionId));
  await syncNow();
  return;
}
```

`sync_sheet.dart`: add `OutboxKind.fiveSItem => 'Penilaian 5S'` to `_label`; change the Coba lagi button to call `syncControllerProvider.notifier.retry(operation)`.

- [ ] **Step 5: Add controller tests**

In `sync_controller_test.dart`:
- `retry` clears the failed flag and calls syncNow.
- `discard` on a failed 5S item refreshes the assessment (fake repository returns a server value) and removes the op.
- A failed 5S op leaves an audit op flushable (the engine test covers this; the controller test can verify `pending` counts and status).

- [ ] **Step 6: Run the tests to verify they pass**

Run: `flutter test test/data/outbox/five_s_sync_test.dart test/features/sync/sync_controller_test.dart -v`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add lib/data/outbox/sync_engine.dart lib/features/sync/sync_controller.dart lib/features/sync/sync_sheet.dart lib/app/data_providers.dart test/data/outbox/five_s_sync_test.dart test/features/sync/sync_controller_test.dart
git commit -m "feat: sync 5S items and evidence per module"
```

---

### Task 5: Module hub and routes

**Files:**
- Create: `lib/features/home/home_screen.dart`
- Create: `lib/features/five_s/five_s_list_screen.dart` (placeholder for this task)
- Modify: `lib/app/router.dart`
- Test: `test/features/home/home_screen_test.dart`

**Interfaces:**
- Produces: route `/home`, redirect after login to `/home`; `/five-s` placeholder.
- Produces: `HomeScreen` with module cards Audit/5S active, P3/CAPA disabled.

**UI gate:** before writing the hub UI, run the four-skill workflow: frontend-design (direction/signature), ui-taste (anti-slop/motion), ui-ux-pro-max (touch/nav), ui-design (engineering/a11y).

- [ ] **Step 1: Write the failing widget test**

```dart
testWidgets('shows four modules and opens 5S', (tester) async {
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
    GoRoute(path: '/audits', builder: (_, __) => const Text('audits')),
    GoRoute(path: '/five-s', builder: (_, __) => const Text('five-s')),
    GoRoute(path: '/profile', builder: (_, __) => const Text('profile')),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [sessionControllerProvider.overrideWith(FakeSessionController.new)],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.pumpAndSettle();

  expect(find.text('Audit Internal'), findsOneWidget);
  expect(find.text('5S'), findsOneWidget);
  expect(find.text('Segera'), findsNWidgets(2));

  await tester.tap(find.text('5S'));
  await tester.pumpAndSettle();
  expect(find.text('five-s'), findsOneWidget);
});
```

Add `FakeSessionController extends SessionController { @override SessionState build() => SessionAuthenticated(profile: profileFixture); }` to `test/support/fakes.dart`.

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/features/home/home_screen_test.dart -v`
Expected: FAIL — `HomeScreen` does not exist.

- [ ] **Step 3: Implement the hub**

`HomeScreen` (ConsumerWidget): navy app bar title `AIMS`, profile icon `context.push('/profile')`; body `ListView` with:
- `Halo, <fullname>` (headlineSmall) and `Pilih modul kerja lapangan.` (bodySmall).
- `GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: NeverScrollableScrollPhysics(), mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.05)`.
- `_ModuleCard(title, description, icon, enabled, badge, onTap)`.
- Audit: `Icons.fact_check_outlined`, `Audit Internal`, `Checklist, temuan, dan submit`, enabled, push `/audits`.
- 5S: `Icons.grid_view_outlined`, `5S`, `Patroli dan penilaian 5S`, enabled, push `/five-s`.
- P3: `Icons.insights_outlined`, `P3`, `Penilaian pemimpin`, disabled, badge `Segera`.
- CAPA: `Icons.assignment_turned_in_outlined`, `CAPA`, `Tindak lanjut temuan`, disabled, badge `Segera`.
- Card: surface, border, 12 radius, padding 14; icon in a 44×44 blue-tinted box; disabled opacity 0.55; `Semantics(button: true, enabled: enabled)`.

Create `FiveSListScreen` as a placeholder `Scaffold(appBar: AppBar(title: Text('5S Saya')), body: const SizedBox())`; replace in Task 6.

- [ ] **Step 4: Update the router**

Import `HomeScreen` and `FiveSListScreen`. Redirect authenticated users from `/splash` or `/login` to `/home`. Add:
```dart
GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
GoRoute(path: '/five-s', builder: (context, state) => const FiveSListScreen()),
```
Keep the audit routes. The audit list now shows a back button when pushed from the hub.

- [ ] **Step 5: Run the test and analyze**

Run: `flutter test test/features/home/home_screen_test.dart -v && flutter analyze`
Expected: PASS and no issues.

- [ ] **Step 6: Commit**

```bash
git add lib/features/home/home_screen.dart lib/features/five_s/five_s_list_screen.dart lib/app/router.dart test/support/fakes.dart test/features/home/home_screen_test.dart
git commit -m "feat: add module hub and 5S route"
```

---

### Task 6: 5S list, schedule detail, and start

**Files:**
- Create: `lib/features/five_s/five_s_list_controller.dart`
- Create: `lib/features/five_s/five_s_list_screen.dart` (replace placeholder)
- Create: `lib/features/five_s/five_s_schedule_controller.dart`
- Create: `lib/features/five_s/five_s_schedule_screen.dart`
- Create: `lib/features/five_s/widgets/five_s_schedule_card.dart`
- Modify: `lib/app/router.dart`
- Test: `test/features/five_s/five_s_list_controller_test.dart`
- Test: `test/features/five_s/five_s_schedule_controller_test.dart`
- Test: `test/features/five_s/five_s_schedule_card_test.dart`

**Interfaces:**
- Consumes: `FiveSRepository`, `fiveSAreasProvider`, `status_badge.dart`.
- Produces: `FiveSListController`, `fiveSListControllerProvider`, `FiveSScheduleController`, `fiveSScheduleControllerProvider`, `filterFiveSUpcoming/Running/Done`.

**UI gate:** run frontend-design/ui-taste/ui-ux-pro-max/ui-design before the list, card, and detail UI; the card reuses the audit status-bar pattern, not a new card style.

- [ ] **Step 1: Write the failing list controller tests**

Mirror `audit_list_controller_test.dart` with a temp `FiveSCache` and `FakeFiveSApi`:

```dart
test('loads cached schedules before the network', () async {
  await cache.saveSchedules(PageResult(items: [fiveSScheduleSummaryFixture()], page: 1, pageSize: 50, total: 1), append: false);
  final state = await container.read(fiveSListControllerProvider.future);
  expect(state.schedules.single.id, 's1');
  expect(api.listCalls, 0);
});

test('filters tabs locally', () {
  final schedules = [
    fiveSScheduleSummaryFixture(status: 'scheduled'),
    fiveSScheduleSummaryFixture(status: 'in_progress'),
    fiveSScheduleSummaryFixture(status: 'assessment'),
    fiveSScheduleSummaryFixture(status: 'score_calculation'),
    fiveSScheduleSummaryFixture(status: 'completed'),
    fiveSScheduleSummaryFixture(status: 'gap_evaluated'),
  ];
  expect(filterFiveSUpcoming(schedules).map((s) => s.status), ['scheduled']);
  expect(filterFiveSRunning(schedules).map((s) => s.status), ['in_progress', 'assessment', 'score_calculation']);
  expect(filterFiveSDone(schedules).map((s) => s.status), ['completed', 'gap_evaluated']);
});
```

Override `fiveSRepositoryProvider`, `outboxQueueProvider` (real temp queue), `syncControllerProvider` (`FakeSyncController`), and `currentUserIdProvider` (`'user-1'`).

- [ ] **Step 2: Write the failing schedule controller test**

```dart
test('start refreshes the schedule and returns the assessment id', () async {
  api.detailResult = fiveSScheduleFixture(status: 'scheduled');
  api.startResult = fiveSScheduleFixture(status: 'in_progress', assessmentId: 'ae1');
  final state = await container.read(fiveSScheduleControllerProvider('s1').future);
  expect(state.schedule.canStart, isTrue);

  final id = await container.read(fiveSScheduleControllerProvider('s1').notifier).start();

  expect(id, 'ae1');
  expect(api.startCalls, 1);
  expect(container.read(fiveSScheduleControllerProvider('s1')).value!.schedule.status, 'in_progress');
});

test('start keeps the schedule and exposes the failure when offline', () async {
  api.detailResult = fiveSScheduleFixture(status: 'scheduled');
  api.startError = const AppFailure(message: 'offline', isNetwork: true);
  await container.read(fiveSScheduleControllerProvider('s1').future);

  final id = await container.read(fiveSScheduleControllerProvider('s1').notifier).start();

  expect(id, isNull);
  expect(container.read(fiveSScheduleControllerProvider('s1')).value!.startError?.isNetwork, isTrue);
});
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `flutter test test/features/five_s/five_s_list_controller_test.dart test/features/five_s/five_s_schedule_controller_test.dart -v`
Expected: FAIL — controllers do not exist.

- [ ] **Step 4: Implement the controllers**

`FiveSListState`: `schedules`, `total`, `page`, `refreshError`, `hasMore`, `copyWith`.
`FiveSListController.build`: repository + `currentUserIdProvider`; cached first, else `fetchFirstPage(userId)`. `refresh({bool silent = false})`, `loadMore()` mirroring `AuditListController`.
Top-level filters:
```dart
const _upcoming = {'planned', 'scheduled'};
const _running = {'in_progress', 'assessment', 'score_calculation'};
const _done = {'completed', 'gap_evaluated'};
```
`FiveSScheduleState`: `schedule`, `starting`, `startError`, `refreshError`, `copyWith`; `canStart => schedule.canStart`.
`FiveSScheduleController.build`: cached schedule, else refresh. `refresh()`. `start()`:
- set starting; call `repository.start(id)`; `final fresh = await repository.refreshSchedule(id)`; state = fresh; invalidate list; return `fresh.assessment?.id`; on `AppFailure` set startError and return null.

- [ ] **Step 5: Implement the list screen and card**

`FiveSListScreen`: `DefaultTabController(length: 3)`; app bar `5S Saya` with profile action; tabs `Akan datang`, `Berjalan`, `Selesai`; `SyncBanner`; `AsyncView<FiveSListState>`; `RefreshIndicator` calling `syncNow` + `refresh`; `ListView.separated` of filtered cards; empty state per tab:
- `Belum ada jadwal 5S untuk Anda.`
- `Tidak ada jadwal yang sedang berjalan.`
- `Belum ada jadwal yang selesai.`
The area label: `ref.watch(fiveSAreasProvider).value` map `id -> label`; fallback `schedule.title ?? 'Patroli 5S'`.
`FiveSScheduleCard({required FiveSScheduleSummary schedule, required String areaLabel, required VoidCallback onTap})`: left status bar 4dp, area label (labelSmall), title (titleMedium), `formatDate(scheduledStart)` (bodySmall), `StatusBadge`; `InkWell` calls `onTap` (the screen pushes `/five-s/schedules/${schedule.id}`).
Add `test/features/five_s/five_s_schedule_card_test.dart`: pump the card with `fiveSScheduleSummaryFixture(status: 'scheduled')` and area label `Area Produksi A`; expect `Area Produksi A`, the title, and `Dijadwalkan`.

- [ ] **Step 6: Implement the schedule screen**

`FiveSScheduleScreen` (ConsumerStatefulWidget): init refresh + sync; `SyncBanner`; `AsyncView<FiveSScheduleState>`:
- Header card: area label, title, date, status.
- Context card: `Tujuan assessment`, `Kriteria keberhasilan`, `Ekspektasi bukti`, `Konteks risiko` (show `-` when null).
- Patrol/assessment card: patrol no/date; assessment no/status/total; `Buka Penilaian` button if assessment != null.
- Bottom bar: `Mulai Patroli` if `canStart` and no assessment; disabled with message when offline. On tap call `start()`; if id != null push `/five-s/assessments/$id`; on error show inline text.
- If no action and no assessment: show the status label.

Add the route `/five-s/schedules/:id` in `router.dart`.

- [ ] **Step 7: Run the tests and analyze**

Run: `flutter test test/features/five_s/five_s_list_controller_test.dart test/features/five_s/five_s_schedule_controller_test.dart -v && flutter analyze`
Expected: PASS and no issues.

- [ ] **Step 8: Commit**

```bash
git add lib/features/five_s/five_s_list_controller.dart lib/features/five_s/five_s_list_screen.dart lib/features/five_s/five_s_schedule_controller.dart lib/features/five_s/five_s_schedule_screen.dart lib/features/five_s/widgets/five_s_schedule_card.dart lib/app/router.dart test/features/five_s/five_s_list_controller_test.dart test/features/five_s/five_s_schedule_controller_test.dart
git commit -m "feat: add 5S schedule list and detail"
```

---

### Task 7: Assessment observation stage

**Files:**
- Create: `lib/features/five_s/five_s_assessment_controller.dart`
- Create: `lib/features/five_s/five_s_assessment_screen.dart`
- Create: `lib/features/five_s/widgets/domain_rail.dart`
- Create: `lib/features/five_s/widgets/criterion_card.dart`
- Modify: `lib/app/router.dart`
- Test: `test/features/five_s/five_s_assessment_controller_test.dart`
- Test: `test/features/five_s/criterion_card_test.dart`
- Test: `test/features/five_s/domain_rail_test.dart`

**Interfaces:**
- Consumes: `FiveSRepository`, `OutboxQueue`, `syncControllerProvider`, `FiveSItemUpdate`.
- Produces: `FiveSAssessmentController`, `fiveSAssessmentControllerProvider`, `fiveSPendingCount(OutboxQueue?, String)`, `hasObservationData()`, `DomainRail`, `CriterionCard`.

**UI gate:** run the four-skill workflow before the assessment screen, rail, and criterion card. The rail is the one signature element; everything else stays quiet.

- [ ] **Step 1: Write the failing controller tests**

```dart
test('observation saves remarks and queues only observation fields', () async {
  await cache.saveAssessment(fiveSAssessmentFixture(status: 'in_progress'));
  final state = await container.read(fiveSAssessmentControllerProvider('ae1').future);
  expect(state.assessment.status, 'in_progress');

  await container.read(fiveSAssessmentControllerProvider('ae1').notifier)
      .saveItem('i1', FiveSItemUpdate.remarks('Area bersih'));

  final op = queue.operations.single;
  expect(op.kind, OutboxKind.fiveSItem);
  expect(op.module, OutboxModule.fiveS);
  expect(op.payload, {'remarks': 'Area bersih'});
  expect((await cache.loadAssessment('ae1'))!.items.first.remarks, 'Area bersih');
});

test('repeated edits coalesce and a failed op is reset', () async {
  await cache.saveAssessment(fiveSAssessmentFixture(status: 'in_progress'));
  await container.read(fiveSAssessmentControllerProvider('ae1').future);
  final controller = container.read(fiveSAssessmentControllerProvider('ae1').notifier);

  await controller.saveItem('i1', FiveSItemUpdate.remarks('A'));
  await controller.saveItem('i1', FiveSItemUpdate.evidenceSummary('B'));

  expect(queue.pendingCount, 1);
  expect(queue.operations.single.payload, {'remarks': 'A', 'objective_evidence_summary': 'B'});
});
```

- [ ] **Step 2: Write the failing widget test**

```dart
testWidgets('observation hides score and conformity', (tester) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: CriterionCard(
    item: fiveSItemFixture(),
    stage: FiveSStage.observation,
    pending: false, failed: false,
    onChanged: (_) {}, onRetry: () {}, onDiscard: () {},
    evidence: const SizedBox(),
  ))));
  expect(find.text('Catatan pengamatan'), findsOneWidget);
  expect(find.text('Skor'), findsNothing);
  expect(find.text('Hasil kesesuaian'), findsNothing);
});
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `flutter test test/features/five_s/five_s_assessment_controller_test.dart test/features/five_s/criterion_card_test.dart -v`
Expected: FAIL — files do not exist.

- [ ] **Step 4: Implement the controller**

`FiveSAssessmentState`: `assessment`, `refreshError`, `transitionError`, `transitioning`, `copyWith`.
`FiveSAssessmentController`:
- `build`: cached assessment, else refresh.
- `refresh`: repository refresh; keep cached on failure.
- `saveItem`: queue `enqueueFiveSItem(assessmentId, itemId, update.toJson())`; repository `updateLocalItem`; state = updated; `unawaited(syncNow())`.
- `assess`: guard `fiveSPendingCount(ref.read(outboxQueueProvider), assessmentId) > 0` and `fiveSScheduleId != null`; set transitioning; `repository.assess(scheduleId)`; `refreshAssessment`; state = fresh; invalidate schedule/list; return true; on failure set transitionError and return false.
- `pendingCount()` helper uses the queue.
Top-level `int fiveSPendingCount(OutboxQueue? queue, String assessmentId) => queue?.operations.where((o) => o.module == OutboxModule.fiveS && o.executionId == assessmentId).length ?? 0;`.

- [ ] **Step 5: Implement `CriterionCard` (observation fields)**

`enum FiveSStage { observation, scoring, readOnly }`.
`CriterionCard` (StatefulWidget) fields: `item`, `stage`, `pending`, `failed`, `onChanged`, `onRetry`, `onDiscard`, `evidence`.
Layout:
- Header: criterion no (mono), `Wajib`/`Opsional` badge, `Gap` badge when `item.isGap`, `maks <max>` (mono).
- Description (bodyMedium).
- Acceptance box: `Kriteria penerimaan: <text or 'Belum ditentukan'>`.
- Evidence guidance box if `evidenceRequired`: `Bukti wajib: <guidance or 'Lampirkan bukti objektif.'>`.
- Observation: `TextFormField` "Catatan pengamatan" and "Ringkasan bukti objektif"; save on submit/tap outside; `onChanged(FiveSItemUpdate.remarks(text))` / `FiveSItemUpdate.evidenceSummary(text)`.
- Scoring: fields added in Task 8; for now show a placeholder only if `stage == scoring` (the Task 8 tests will fail until then; keep the card compiling with the scoring branch empty or a `SizedBox`).
- Evidence child at the bottom.
- Finding label if `item.finding != null`: icon + `FND-... · status` (no link).
- Pending line: `Menunggu sinkron.` when pending; failed line: `Gagal disinkronkan.` + `Coba lagi`/`Buang`.
- Use `InkWell`/`TextField` labels, 48dp touch targets.

- [ ] **Step 6: Implement `DomainRail` and the assessment screen**

`DomainRail({required List<FiveSDomain> domains, required int activeIndex, required ({int done, int total}) Function(FiveSDomain) progressFor, required ValueChanged<int> onSelected})`; horizontal scroll; each segment shows number, short name, `x/y`; active blue underline; tap calls `onSelected`.
Add `test/features/five_s/domain_rail_test.dart`: pump the rail with five domains; expect `Sort`, `Set in Order`, `Shine`, `Standardize`, `Sustain`; tap `Shine` and expect `onSelected(2)`.

`FiveSAssessmentScreen`:
- `ConsumerStatefulWidget`; `initState` refresh + sync; `ref.listen<SyncState>` refresh when lastStatus becomes done.
- `SyncBanner`; `AsyncView<FiveSAssessmentState>`.
- Header: assessment no, status, and the area label. Watch `fiveSScheduleControllerProvider(assessment.fiveSScheduleId)` and `fiveSAreasProvider`; show the area when available, otherwise omit the area line.
- Stage banner text by status.
- `DomainRail` + domain sections + `CriterionCard`s. Use `GlobalKey` per domain; `scrollToDomain` on rail selection.
- Bottom bar:
  - `in_progress`: `Mulai Penilaian Lima Domain`; enabled when `fiveSPendingCount == 0` and not transitioning. Before calling `assess()`, if `!hasObservationData()`, show an `AlertDialog` `Belum ada catatan atau foto. Tetap lanjut?` with `Batal`/`Lanjut`; only `Lanjut` calls `assess()`.
  - `assessment`: `Hitung Skor` rendered disabled in this task (Task 8 enables it and wires the guard/calculate).
  - `score_calculation`: `Menunggu verifikasi koordinator.`
  - `completed`/`gap_evaluated`: `Penilaian selesai.`
  - If pending > 0: `Sinkronkan dulu sebelum melanjutkan.`
- Add route `/five-s/assessments/:id`.

Add `hasObservationData()` to the controller: true when any item has non-empty remarks, non-empty objective evidence summary, or `evidenceCount > 0`.

- [ ] **Step 7: Run the tests and analyze**

Run: `flutter test test/features/five_s/five_s_assessment_controller_test.dart test/features/five_s/criterion_card_test.dart -v && flutter analyze`
Expected: PASS and no issues.

- [ ] **Step 8: Commit**

```bash
git add lib/features/five_s/five_s_assessment_controller.dart lib/features/five_s/five_s_assessment_screen.dart lib/features/five_s/widgets/domain_rail.dart lib/features/five_s/widgets/criterion_card.dart lib/app/router.dart test/features/five_s/five_s_assessment_controller_test.dart test/features/five_s/criterion_card_test.dart
git commit -m "feat: add 5S assessment observation stage"
```

---

### Task 8: Scoring, calculate guard, and calculate

**Files:**
- Create: `lib/features/five_s/five_s_calculate_guard.dart`
- Modify: `lib/features/five_s/widgets/criterion_card.dart`
- Modify: `lib/features/five_s/five_s_assessment_controller.dart`
- Modify: `lib/features/five_s/five_s_assessment_screen.dart`
- Test: `test/features/five_s/five_s_calculate_guard_test.dart`
- Test: `test/features/five_s/five_s_assessment_controller_test.dart`
- Test: `test/features/five_s/criterion_card_test.dart`

**Interfaces:**
- Produces: `FiveSCalculateIssue`, `calculateIssues(FiveSAssessment)`, `FiveSAssessmentController.calculate()`, `guardIssues()`.

**UI gate:** apply the four-skill workflow to the scoring fields and guard sheet; keep the score/conformity inputs visually subordinate to the criterion text, with inline validation.

- [ ] **Step 1: Write the failing guard tests**

```dart
test('lists every missing required field', () {
  final assessment = fiveSAssessmentFixture(status: 'assessment');
  final item = assessment.items.first;
  final issues = calculateIssues(assessment);
  expect(issues.any((i) => i.message.contains('Skor')), isTrue);
  expect(issues.any((i) => i.message.contains('kesesuaian')), isTrue);
});

test('accepts a complete required item and skips not applicable', () {
  final assessment = fiveSAssessmentFixture(status: 'assessment', complete: true);
  expect(calculateIssues(assessment), isEmpty);
});
```

- [ ] **Step 2: Run the guard test to verify it fails**

Run: `flutter test test/features/five_s/five_s_calculate_guard_test.dart -v`
Expected: FAIL — guard does not exist.

- [ ] **Step 3: Implement the guard**

`FiveSCalculateIssue`: `itemId`, `domainName`, `criterionNo`, `message`.
`calculateIssues` rules in order:
- `criterion.isRequired && conformity != 'not_applicable' && score == null` → `Skor belum diisi`.
- `criterion.isRequired && conformity == null` → `Hasil kesesuaian belum diisi`.
- `conformity == 'not_applicable' && justification.trim().isEmpty` → `Alasan tidak berlaku belum diisi`.
- `conformity` in `partially_conforming`/`nonconforming` && remarks empty → `Catatan pengamatan belum diisi`.
- `criterion.evidenceRequired && conformity != 'not_applicable' && (evidenceCount == 0 || evidenceSummary empty)` → `Bukti foto/ringkasan bukti belum lengkap`.
Map `item.domainId` to the domain name; fallback `5S`.

- [ ] **Step 4: Add scoring fields to `CriterionCard`**

For `stage == FiveSStage.scoring`:
- Score `TextFormField` with label `Skor`, suffix `/ <max>`, number keyboard, save on submit/tap outside; parse `double.tryParse`; show inline error when out of range; call `onChanged(FiveSItemUpdate.score(value))`.
- `DropdownButtonFormField<String>` label `Hasil kesesuaian` with `Sesuai`/`Sebagian sesuai`/`Tidak sesuai`/`Tidak berlaku`; on change `onChanged(FiveSItemUpdate.conformity(value))`.
- If `conformity == 'not_applicable'`, `TextFormField` `Alasan tidak berlaku`; save `applicability`.
- Remarks and evidence summary remain editable.
- `stage == readOnly` disables all fields.

Add tests: scoring shows `Skor` and `Hasil kesesuaian`; `not_applicable` shows the justification field; observation does not.

- [ ] **Step 5: Implement calculate**

`FiveSAssessmentController.calculate()`:
- current; `guardIssues = calculateIssues(current.assessment)`; if non-empty return false.
- pending guard; schedule id; transitioning; `repository.calculate(scheduleId)`; refresh assessment; state = fresh; invalidate schedule/list; return true; on failure set transitionError and return false.
- `guardIssues()` returns `calculateIssues(state.value!.assessment)`.
- Add a controller test: `calculate` with `api.calculateError = const AppFailure(message: 'offline', isNetwork: true)` keeps the assessment status and sets `transitionError`.

`FiveSAssessmentScreen`:
- `Hitung Skor` button enabled when status == `assessment`, `pending == 0`, `!transitioning`.
- On tap: if `guardIssues` non-empty, `showModalBottomSheet` with the list; each tile shows `domainName · criterionNo` + message. The screen keeps `Map<String, GlobalKey> _itemKeys`; each `CriterionCard` is wrapped in `KeyedSubtree(key: _itemKeys[item.id])`. Tapping a tile closes the sheet and calls `scrollToItem(itemId)` using `Scrollable.ensureVisible(..., duration: 250ms, curve: Curves.easeOut)`.
- Else call `calculate()`; on false show `transitionError`.
- Show domain scores/total when `scores` non-empty: a row of chips `Domain: score` + `Total: totalScore`.
- Read-only statuses.

- [ ] **Step 6: Run the tests and analyze**

Run: `flutter test test/features/five_s/five_s_calculate_guard_test.dart test/features/five_s/five_s_assessment_controller_test.dart test/features/five_s/criterion_card_test.dart -v && flutter analyze`
Expected: PASS and no issues.

- [ ] **Step 7: Commit**

```bash
git add lib/features/five_s/five_s_calculate_guard.dart lib/features/five_s/widgets/criterion_card.dart lib/features/five_s/five_s_assessment_controller.dart lib/features/five_s/five_s_assessment_screen.dart test/features/five_s/five_s_calculate_guard_test.dart test/features/five_s/five_s_assessment_controller_test.dart test/features/five_s/criterion_card_test.dart
git commit -m "feat: add 5S scoring and calculate guard"
```

---

### Task 9: 5S photo evidence

**Files:**
- Modify: `lib/data/media/media_storage.dart`
- Create: `lib/data/repositories/five_s_evidence_repository.dart`
- Create: `lib/features/five_s/widgets/five_s_evidence_strip.dart`
- Modify: `lib/app/data_providers.dart`
- Modify: `lib/features/five_s/widgets/criterion_card.dart`
- Modify: `lib/features/five_s/five_s_assessment_screen.dart`
- Test: `test/data/repositories/five_s_evidence_repository_test.dart`
- Test: `test/features/five_s/five_s_evidence_strip_test.dart`

**Interfaces:**
- Consumes: `FiveSEvidenceApi`, `OutboxQueue`, `MediaStorage`, `syncControllerProvider`.
- Produces: `FiveSEvidenceRepository`, `fiveSEvidenceRepositoryProvider`, `FiveSEvidenceStrip`.

**UI gate:** apply the four-skill workflow to the evidence strip and role selector; 48dp chips, clear selected state, no color-only role encoding.

- [ ] **Step 1: Write the failing repository test**

```dart
test('saves a 5S photo and queues module/role', () async {
  final media = MediaStorage(dir);
  final queue = OutboxQueue(OutboxStore(LocalStore(dir)));
  await queue.ensureLoaded();
  final repository = FiveSEvidenceRepository(
    api: FakeFiveSEvidenceApi(), queue: queue, media: media,
  );
  final source = File('${dir.path}/source.jpg')..writeAsBytesSync([1, 2, 3]);

  await repository.pickAndQueue('ae1', 'i1', 'before', source);

  final op = queue.operations.single;
  expect(op.module, OutboxModule.fiveS);
  expect(op.evidenceRole, 'before');
  expect(p.basename(op.mediaPath!), startsWith('five-s-i1-'));
  expect(File(op.mediaPath!).existsSync(), isTrue);
});
```

- [ ] **Step 2: Write the failing strip widget test**

Pump `FiveSEvidenceStrip` with a fake repository and a temp queue; verify the role chips `Sebelum`, `Sesudah`, `Bukti lain`, the empty text `Belum ada foto.`, and the count. A full picker test is not required; the repository test covers the queue.

- [ ] **Step 3: Run the tests to verify they fail**

Run: `flutter test test/data/repositories/five_s_evidence_repository_test.dart test/features/five_s/five_s_evidence_strip_test.dart -v`
Expected: FAIL — files do not exist.

- [ ] **Step 4: Implement**

`MediaStorage.save(File source, {required String itemId, String prefix = 'audit'})`; use `'$prefix-$itemId-<timestamp>.jpg'`. Existing audit calls keep the default.

`FiveSEvidenceRepository`:
```dart
Future<void> pickAndQueue(String assessmentId, String itemId, String role, File source);
Future<List<Attachment>> list(String itemId);
Future<Uint8List> download(String attachmentId);
```
`pickAndQueue` uses `media.save(source, itemId: itemId, prefix: 'five-s')`, then `queue.enqueueEvidence(assessmentId, itemId, mediaPath: saved.path, fileName: p.basename(saved.path), contentType: 'image/jpeg', idempotencyKey: const Uuid().v4(), module: OutboxModule.fiveS, evidenceRole: role)`.

Add `fiveSEvidenceRepositoryProvider` to `data_providers.dart` using `fiveSEvidenceApiProvider`, `outboxQueueProvider`, `mediaStorageProvider`.

- [ ] **Step 5: Implement the strip**

`fiveSEvidenceListProvider = FutureProvider.family<List<Attachment>, String>` watching `fiveSEvidenceRepositoryProvider` and `syncControllerProvider.select((s) => s.lastStatus)`.

`FiveSEvidenceStrip` (ConsumerStatefulWidget): `assessmentId`, `itemId`, `enabled`; role `String _role = 'evidence'`; `SegmentedButton<String>` or `Wrap` of `ChoiceChip` with `Sebelum`/`Sesudah`/`Bukti lain`; pending ops filter `module == fiveS && kind == evidence && entityId == itemId`; server attachments; total count; `_pick(camera)` uses `fiveSEvidenceRepositoryProvider`, `syncNow`; `_openLocal`/`_openRemote`; `_discardLocal` calls `syncControllerProvider.notifier.discard(operation)` (confirm dialog).
Reuse the audit `_Thumb` pattern (copy a small private widget or extract it; keep the strip self-contained).

- [ ] **Step 6: Wire into the card and screen**

`CriterionCard` gets an `evidence` child (already in Task 7); the assessment screen passes:
```dart
FiveSEvidenceStrip(
  assessmentId: assessment.id,
  itemId: item.id,
  enabled: stage != FiveSStage.readOnly,
)
```
The card's evidence area is below the fields.

- [ ] **Step 7: Run the tests and analyze**

Run: `flutter test test/data/repositories/five_s_evidence_repository_test.dart test/features/five_s/five_s_evidence_strip_test.dart -v && flutter analyze`
Expected: PASS and no issues.

- [ ] **Step 8: Commit**

```bash
git add lib/data/media/media_storage.dart lib/data/repositories/five_s_evidence_repository.dart lib/features/five_s/widgets/five_s_evidence_strip.dart lib/app/data_providers.dart lib/features/five_s/widgets/criterion_card.dart lib/features/five_s/five_s_assessment_screen.dart test/data/repositories/five_s_evidence_repository_test.dart test/features/five_s/five_s_evidence_strip_test.dart
git commit -m "feat: add 5S photo evidence"
```

---

### Task 10: Failed-item recovery, hardening, and device E2E

**Files:**
- Modify: `lib/features/five_s/widgets/criterion_card.dart` (failed status/actions)
- Modify: `lib/features/five_s/five_s_assessment_screen.dart` (offline/error/semantics)
- Modify: `lib/features/sync/sync_sheet.dart` (5S label already in Task 4; verify)
- Test: `test/features/five_s/criterion_card_test.dart` (failed state)
- Manual: test data + tablet run

**Interfaces:**
- Consumes: `SyncController.retry`/`discard`, `fiveSRepositoryProvider`, `fiveSAreasProvider`.
- Produces: per-item failed state with `Coba lagi`/`Buang`; final E2E evidence.

- [ ] **Step 1: Write the failing failed-state test**

```dart
testWidgets('a failed item shows retry and discard', (tester) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: CriterionCard(
    item: fiveSItemFixture(), stage: FiveSStage.observation,
    pending: true, failed: true,
    onChanged: (_) {}, onRetry: () {}, onDiscard: () {},
    evidence: const SizedBox(),
  ))));
  expect(find.text('Gagal disinkronkan.'), findsOneWidget);
  expect(find.text('Coba lagi'), findsOneWidget);
  expect(find.text('Buang'), findsOneWidget);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/features/five_s/criterion_card_test.dart -v`
Expected: FAIL — failed state not rendered.

- [ ] **Step 3: Implement the failed state and recovery**

In `CriterionCard`, when `failed`:
- Red status line `Gagal disinkronkan.`
- `TextButton` `Coba lagi` → `onRetry`.
- `TextButton` `Buang` → confirm dialog (`Buang perubahan?` / `Perubahan yang belum tersinkron akan hilang.`) → `onDiscard`.
In `FiveSAssessmentScreen`, find the failed op for the item from `outboxQueueProvider`; pass `failed`, `onRetry: () => syncController.retry(op)`, `onDiscard: () => syncController.discard(op)`. After discard, the controller invalidates the assessment and the screen rebuilds from the server.
Add `Semantics` labels for the domain rail and status badges; ensure 48dp buttons; check text scaling with the tablet.

- [ ] **Step 4: Run the unit/widget suite**

Run: `flutter test && flutter analyze`
Expected: all tests pass; no analyzer issues.

- [ ] **Step 5: Prepare 5S test data (dev only)**

On the backend DB/API:
- Assign `FIVE_S_ASSESSOR` and `FIVE_S_COORDINATOR` to the admin user (`e01bb58d-9cc7-45f5-9b7d-6423a35573f4`) using the same `user_roles` insert pattern as the audit roles.
- Create one master `areas` row and one `five_s_areas` row pointing to the published template version `2256bdcf-435a-4312-9c56-7f7d6c81a2ed`.
- Create one `five_s_schedule` assigned to the admin with `scheduled_start`, `assessment_objective`, `success_criteria`, `evidence_expectation`, `risk_context`.
- Transition `schedule` as coordinator so the status is `scheduled`.
Verify with `GET /five-s-schedules?assessor_user_id=<admin>`.

- [ ] **Step 6: Device E2E**

Build/install the debug APK over the release app only after uninstalling the release build (signature mismatch), or use `flutter run --release`:
```bash
GRADLE_USER_HOME=D:/gradle-home TEMP=D:/tmp TMP=D:/tmp \
flutter run -d c320a869 --release --dart-define=API_BASE_URL=http://192.168.11.2:3200
```
Walk: login → Beranda → 5S → schedule → Mulai Patroli → observation notes + photos → Mulai Penilaian → scores/conformity/justification → Hitung Skor → verify domain/total scores. Repeat part of it offline, then reconnect and check sync. Screenshot each screen; compare with the design doc. Fix only material mismatches.

- [ ] **Step 7: Commit**

```bash
git add lib/features/five_s/widgets/criterion_card.dart lib/features/five_s/five_s_assessment_screen.dart test/features/five_s/criterion_card_test.dart
git commit -m "feat: harden 5S failed-item recovery and E2E"
```

---

## Self-Review Notes

- Spec coverage: hub (Task 5), list/detail/start (Task 6), observation (Task 7), scoring/calculate (Task 8), evidence (Task 9), outbox/recovery (Tasks 3–4, 10), cache/API (Task 2), models/status (Task 1), UI tokens/a11y (Tasks 5–10).
- Type consistency: `FiveSItemUpdate`, `FiveSAssessment.withItem`, `FiveSRepository`, `FiveSApi`, `FiveSEvidenceApi`, `OutboxModule`, `OutboxKind.fiveSItem`, `fiveSPendingCount`, `calculateIssues`, `fiveS*ControllerProvider` are used consistently across tasks.
- Review focus tests: Task 7 (stage payload), Task 4 (module isolation/discard), Task 8 (guard/offline), Task 9 (required evidence).
- Deliberate omission: no finding-detail screen; the finding is an inline label (spec §9.2/§10.6).
- Deliberate omission: no module counts on the hub; the lists carry the counts.
