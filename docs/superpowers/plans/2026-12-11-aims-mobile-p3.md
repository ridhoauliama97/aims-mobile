# AIMS Mobile — P3 (Penilaian Pemimpin) v1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the P3 field module to AIMS Mobile: assigned schedules, schedule detail and start, a three-domain assessment with score/conformity/notes/photo evidence, a submit guard, submit, and offline item/photo sync.

**Architecture:** Flutter/Riverpod/Dio on the existing audit + 5S foundation. A separate P3 vertical slice mirrors 5S: hand-written models, Dio API, per-user JSON cache, repository, controllers/screens, and a P3 outbox module. Transitions (`start`, `submit`) are online-only; item edits and evidence are queued. The app stops after submit; verification/completion stays on web. No backend changes.

**Tech Stack:** Flutter 3.50.2 / Dart 3.14.2, Material 3, flutter_riverpod 3.5, go_router, dio, flutter_secure_storage, connectivity_plus, image_picker, flutter_image_compress, path_provider, path, uuid, intl. Hand-written models; no code generation.

**Spec:** `docs/superpowers/specs/2026-12-11-aims-mobile-p3-design.md`

## Global Constraints

- Android only, portrait only, minSdk 24. No new dependencies.
- API base `${API_BASE_URL}/api/v1`; cookie `aims_session`; no Bearer token, no refresh token.
- Timeouts: connect 10 s, receive 20 s, upload 60 s.
- P3 endpoints: `GET /p3-schedules?assessor_user_id=<me>`, `GET /p3-schedules/:id`, `POST /p3-schedules/:id/transitions/{start|submit}`, `GET /p3-assessments/:id`, `PATCH /p3-assessment-items/:id`, evidence under `/p3-assessment-items/:id/evidence`, lookup `GET /employees?page_size=500`.
- Evidence upload headers: `x-file-name` and `idempotency-key`; query `evidence_role=before|after|evidence`.
- Backend source of truth is `Z:/aims/aims` + the live DB. Do not use `D:/Projects/panen/aims` for contract decisions.
- Assessment items are editable only while the assessment/schedule is `in_progress`. Never send item updates after submit.
- `submit` requires: required criteria scored unless `not_applicable`, required conformity, justification for `not_applicable`, remarks for `partially_conforming`/`nonconforming`, and evidence + objective summary where `evidence_required`.
- The scoring-configuration check is not mirrored locally; show the server 409/400 message.
- Transitions are online-only. Item edits and evidence are outbox operations.
- Per-user storage root: `<app support>/users/<userId>/`. Never flush another user's outbox.
- Photos: camera/gallery, longest edge 1600 px, JPEG quality 80, target < 2 MB.
- UI copy Bahasa Indonesia; dates `id_ID`; light theme only.
- Visual tokens: Barlow, Barlow Semi Condensed, IBM Plex Mono; navy `#1E3A5F`, action blue `#2563EB`, paper `#F8FAFC`, border `#E2E8F0`, green `#16A34A`, red `#DC2626`, amber `#D97706`.
- One accent (blue), one grey family (slate), shape lock: cards/inputs/buttons 12, badges pill. 48dp touch targets, 4.5:1 contrast, labels, TalkBack, safe areas, text scaling.
- UI work uses `frontend-design`, `ui-taste`, `ui-ux-pro-max`, `ui-design`. No Sleek/design-mobile-apps.
- No Metode Pengajaran, no Peserta/Pemahaman, no verification/complete, no coaching/problems/dashboard, no backend changes.
- Page size 50.
- Run tests/builds with `TEMP=D:/tmp TMP=D:/tmp` and `GRADLE_USER_HOME=D:/gradle-home`.

## Review Focus

1. **Submit is attempted with missing required data.** The guard must list the exact domain/criterion before calling the server; a server 400/409 must still be displayed. Test in Task 8.
2. **The item PATCH returns a bare DB row and corrupts the cache.** The sync pass must merge scalars and keep criterion/domain/evidence count. Test in Task 4.
3. **A failed P3 operation blocks audit or 5S uploads.** Modules must flush independently. Test in Task 4.
4. **Discarding a failed P3 item leaves its local values on screen.** Discard must refetch and invalidate the assessment controller. Test in Task 7.
5. **Start or submit is tapped offline or with pending edits.** Disable with a clear message; never queue a transition. Test in Task 6 and Task 8.
6. **Submit succeeds but the assessment refetch fails.** The screen must become read-only, show "Penilaian terkirim. Muat ulang untuk melihat skor.", and not offer submit again. Test in Task 8.
7. **The rail jump to Pengontrolan does nothing.** Mount all cards for one frame, scroll, then return to lazy building. Test in Task 7 (device check in Task 10).
8. **A photo uploaded after a prior sync does not refresh the evidence list or clear the guard.** Invalidate only that item's evidence list and use the cached evidence count as a fallback. Test in Task 9.

---

### Task 1: P3 models and fixtures

**Files:**
- Create: `lib/data/models/p3_schedule.dart`
- Create: `lib/data/models/p3_assessment.dart`
- Create: `lib/data/models/p3_item.dart`
- Modify: `test/support/fixtures.dart`
- Test: `test/data/models/p3_models_test.dart`

**Interfaces:**
- Produces: `P3ScheduleSummary`, `P3ScheduleDetail`, `P3ScheduleAssessmentRef`, `P3Assessment`, `P3Domain`, `P3DomainScore`, `P3Item`, `P3Criterion`, `P3FindingRef`, `P3ItemUpdate`.
- Produces fixtures: `p3ScheduleSummaryFixture`, `p3ScheduleDetailFixture`, `p3AssessmentFixture({String status = 'in_progress', int itemCount = 2, bool complete = false})`, `p3ItemFixture({...})`.

- [ ] **Step 1: Write the failing model tests**

`test/data/models/p3_models_test.dart`:

```dart
test('parses a schedule summary with leader and assessor', () {
  final summary = P3ScheduleSummary.fromJson({
    'id': 's1',
    'title': 'P3 Kepala Shift',
    'status': 'scheduled',
    'leader_employee_id': 'emp-leader',
    'assessor_user_id': 'user-1',
    'scheduled_start': '2026-12-12T01:00:00.000Z',
    'organization_unit_id': 'u1',
    'p3_template_version_id': 'v1',
  });
  expect(summary.title, 'P3 Kepala Shift');
  expect(summary.leaderEmployeeId, 'emp-leader');
  expect(summary.scheduledStart, DateTime.parse('2026-12-12T01:00:00.000Z'));
});

test('parses details with assessment, actions, and context', () {
  final detail = P3ScheduleDetail.fromJson({
    'id': 's1', 'title': 'P3 Kepala Shift', 'status': 'scheduled',
    'leader_employee_id': 'emp-leader', 'assessor_user_id': 'user-1',
    'assessment_objective': 'Menilai pengajaran',
    'success_criteria': 'Standar diterapkan',
    'evidence_expectation': 'Foto sesi',
    'risk_context': 'Lini produksi',
    'assessment': {'id': 'a1', 'assessment_no': 'P3A-1', 'status': 'in_progress'},
    'actions': [{'action_code': 'start', 'name': 'Mulai', 'to_state_code': 'in_progress'}],
  });
  expect(detail.id, 's1');
  expect(detail.assessment?.id, 'a1');
  expect(detail.canStart, isTrue);
});

test('parses assessment items with decimals, evidence, and finding', () {
  final assessment = P3Assessment.fromJson({
    'id': 'a1', 'assessment_no': 'P3A-1', 'status': 'submitted',
    'total_score': '82.5', 'p3_schedule_id': 's1',
    'leader_employee_id': 'emp-leader',
    'domains': [{'id': 'd1', 'code': 'PENGAJARAN', 'name': 'Pengajaran', 'sequence_no': 1}],
    'scores': [{'p3_domain_id': 'd1', 'score': '90'}],
    'items': [{
      'id': 'i1', 'domain_id': 'd1',
      'criterion': {'criterion_no': '1', 'description': 'Kriteria 1',
        'max_score': '5', 'weight': null, 'is_required': true,
        'evidence_required': true, 'acceptance_criteria': 'Ada bukti',
        'evidence_guidance': 'Foto'},
      'score': '4', 'is_gap': false, 'remarks': 'Baik',
      'conformity_result': 'conforming',
      'applicability_justification': null,
      'objective_evidence_summary': 'Foto sesi',
      'evidence_count': 1,
      'finding': {'id': 'f1', 'finding_no': 'FND-1', 'status': 'open'},
    }],
  });
  expect(assessment.totalScore, 82.5);
  expect(assessment.scores.single.score, 90);
  expect(assessment.items.single.criterion.maxScore, 5);
  expect(assessment.items.single.evidenceCount, 1);
  expect(assessment.items.single.finding?.findingNo, 'FND-1');
});

test('mergePatch keeps criterion/domain/evidence and takes scalars', () {
  final cached = p3ItemFixture(evidenceCount: 3);
  final patch = P3Item.fromJson({
    'id': 'i1', 'score': '4', 'is_gap': true, 'remarks': 'Baru',
    'conformity_result': 'nonconforming',
    'applicability_justification': null,
    'objective_evidence_summary': 'Bukti',
  });
  final merged = cached.mergePatch(patch);
  expect(merged.score, 4);
  expect(merged.remarks, 'Baru');
  expect(merged.domainId, 'd1');
  expect(merged.criterion.maxScore, 5);
  expect(merged.evidenceCount, 3);
});

test('p3ItemUpdate merges and applies only provided fields', () {
  final merged = P3ItemUpdate.remarks('A').merge(P3ItemUpdate.score(2));
  final updated = merged.applyTo(p3ItemFixture());
  expect(updated.remarks, 'A');
  expect(updated.score, 2);
  expect(updated.conformityResult, isNull);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/models/p3_models_test.dart -v`
Expected: FAIL — P3 model files do not exist.

- [ ] **Step 3: Implement the models**

`P3ScheduleSummary`: `id`, `title` (String?), `status`, `leaderEmployeeId` (String), `assessorUserId` (String?), `scheduledStart` (DateTime?), `organizationUnitId` (String?), `templateVersionId` (String?); `fromJson`, `toJson`.

`P3ScheduleAssessmentRef`: `id`, `assessmentNo` (String?), `status`, `totalScore` (double?); `fromJson`, `toJson`.

`P3ScheduleDetail`: `summary` (`P3ScheduleSummary`), `assessment` (`P3ScheduleAssessmentRef?`), `actions` (`List<WorkflowAction>`), `assessmentObjective`, `successCriteria`, `evidenceExpectation`, `riskContext` (all String?); `id` getter; `canStart` = `summary.status == 'scheduled' && actions.any((a) => a.actionCode == 'start')`; `fromJson` builds `summary` from the same map; `toJson`.

`P3Assessment`: `id`, `assessmentNo`, `status`, `totalScore` (double?), `scheduleId` (String?), `leaderEmployeeId`, `templateVersionId`, `assessedAt`, `submittedAt` (DateTime?), context strings, `domains`, `scores`, `items`; `withItem(P3Item)`, `withEvidenceCount(String itemId, int count)`, `withStatus(String status)`; `fromJson`, `toJson`.

`P3Domain`: `id`, `code`, `name`, `sequenceNo` (int); `fromJson`, `toJson`.
`P3DomainScore`: `domainId` from `p3_domain_id`, `score` (double?); `fromJson`, `toJson`.
`P3Criterion`: `criterionNo`, `description`, `maxScore`, `weight`, `isRequired`, `evidenceRequired`, `acceptanceCriteria`, `evidenceGuidance`; `fromJson`, `toJson`.
`P3FindingRef`: `id`, `findingNo`, `status`; `fromJson`, `toJson`.
`P3Item`: `id`, `domainId`, `criterion`, `score`, `isGap`, `remarks`, `conformityResult`, `applicabilityJustification`, `objectiveEvidenceSummary`, `evidenceCount`, `finding`; `mergePatch(P3Item patch)` keeps `id`/`domainId`/`criterion`/`evidenceCount`/`finding` and takes the patch scalars; `fromJson`, `toJson`.
`P3ItemUpdate`: private fields map; named constructors `score(double?)`, `remarks(String?)`, `conformity(String?)`, `applicability(String?)`, `evidenceSummary(String?)`; `toJson`, `isEmpty`, `merge`, `applyTo(P3Item)`.

Use `double.tryParse('$value')` for Decimal strings. Reuse `WorkflowAction` from `lib/data/models/workflow_action.dart`.

- [ ] **Step 4: Add fixtures**

In `test/support/fixtures.dart`:

```dart
P3ScheduleSummary p3ScheduleSummaryFixture({String status = 'scheduled'}) => P3ScheduleSummary(
  id: 's1', title: 'P3 Kepala Shift', status: status,
  leaderEmployeeId: 'emp-leader', assessorUserId: 'user-1',
  scheduledStart: DateTime.utc(2026, 12, 12, 1),
  organizationUnitId: 'u1', templateVersionId: 'v1',
);

P3Item p3ItemFixture({
  String id = 'i1', double? score, String? remarks, String? conformity,
  String? applicability, String? evidenceSummary, int evidenceCount = 0,
  bool evidenceRequired = false,
}) => P3Item(
  id: id, domainId: 'd1',
  criterion: P3Criterion(
    criterionNo: '1', description: 'Kriteria 1 Pengajaran', maxScore: 5,
    weight: null, isRequired: true, evidenceRequired: evidenceRequired,
    acceptanceCriteria: 'Ada bukti', evidenceGuidance: 'Foto sesi',
  ),
  score: score, isGap: false, remarks: remarks, conformityResult: conformity,
  applicabilityJustification: applicability,
  objectiveEvidenceSummary: evidenceSummary, evidenceCount: evidenceCount,
  finding: null,
);

P3Assessment p3AssessmentFixture({
  String status = 'in_progress', int itemCount = 2, bool complete = false,
}) => P3Assessment(
  id: 'a1', assessmentNo: 'P3A-1', status: status,
  totalScore: complete ? 80 : null, scheduleId: 's1',
  leaderEmployeeId: 'emp-leader', templateVersionId: 'v1',
  assessedAt: DateTime.utc(2026, 12, 12), submittedAt: complete ? DateTime.utc(2026, 12, 12) : null,
  assessmentObjective: 'Menilai pengajaran', successCriteria: 'Standar diterapkan',
  evidenceExpectation: 'Foto sesi', riskContext: 'Lini produksi',
  domains: const [
    P3Domain(id: 'd1', code: 'PENGAJARAN', name: 'Pengajaran', sequenceNo: 1),
    P3Domain(id: 'd2', code: 'PENGAWASAN', name: 'Pengawasan', sequenceNo: 2),
    P3Domain(id: 'd3', code: 'PENGONTROLAN', name: 'Pengontrolan', sequenceNo: 3),
  ],
  scores: complete ? const [P3DomainScore(domainId: 'd1', score: 80)] : const [],
  items: List.generate(itemCount, (index) => p3ItemFixture(
    id: 'i${index + 1}', score: complete ? 4 : null, remarks: complete ? 'OK' : null,
    conformity: complete ? 'conforming' : null, evidenceSummary: complete ? 'Bukti' : null,
  )),
);
```

`p3ScheduleDetailFixture` returns a detail with the summary, context, nullable assessment, and a start action when status is `scheduled`.

- [ ] **Step 5: Run the tests and make sure they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/models/p3_models_test.dart -v`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/data/models/p3_schedule.dart lib/data/models/p3_assessment.dart lib/data/models/p3_item.dart test/support/fixtures.dart test/data/models/p3_models_test.dart
git commit -m "feat: add P3 models and fixtures"
```

---

### Task 2: P3 API, cache, repository, and providers

**Files:**
- Create: `lib/data/api/p3_api.dart`
- Create: `lib/data/cache/p3_cache.dart`
- Create: `lib/data/repositories/p3_repository.dart`
- Modify: `lib/app/data_providers.dart`
- Test: `test/data/api/p3_api_test.dart`
- Test: `test/data/repositories/p3_repository_test.dart`
- Test: `test/support/fakes.dart` (`FakeP3Api`, `FakeP3EvidenceApi`)

**Interfaces:**
- Consumes: models from Task 1; `PageResult`, `Attachment`, `Dio`, `LocalStore`, `mapDioFailure`.
- Produces: `P3Api`, `HttpP3Api`, `P3EvidenceApi`, `HttpP3EvidenceApi`, `P3Cache`, `P3Repository`.
- Produces providers: `p3ApiProvider`, `p3EvidenceApiProvider`, `p3CacheProvider`, `p3RepositoryProvider`, `p3EmployeesProvider`.

- [ ] **Step 1: Write the failing API tests**

`test/data/api/p3_api_test.dart`:

```dart
test('lists schedules with the assessor filter and paging', () async {
  final adapter = FakeAdapter()
    ..respond = ResponseBody.fromString(
      '{"items":[{"id":"s1","title":"P3","status":"scheduled","leader_employee_id":"emp","assessor_user_id":"u1"}],"page":1,"page_size":50,"total":1}',
      200, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  final api = HttpP3Api(Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter);

  final page = await api.listSchedules(assessorUserId: 'u1');

  expect(page.items.single.leaderEmployeeId, 'emp');
  expect(adapter.lastRequest!.queryParameters['assessor_user_id'], 'u1');
  expect(adapter.lastRequest!.path, '/p3-schedules');
});

test('posts start and submit transitions', () async {
  final adapter = FakeAdapter()
    ..respond = ResponseBody.fromString('{"id":"s1","status":"in_progress"}', 200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});
  final api = HttpP3Api(Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter);

  await api.start('s1');
  expect(adapter.lastRequest!.path, '/p3-schedules/s1/transitions/start');
  await api.submit('s1');
  expect(adapter.lastRequest!.path, '/p3-schedules/s1/transitions/submit');
});

test('parses a raw item update row and maps employees', () async {
  final adapter = FakeAdapter()..respondFactory = () => ResponseBody.fromString(
    '{"id":"i1","score":"4","remarks":null,"is_gap":false}', 200,
    headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});
  final api = HttpP3Api(Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter);

  final item = await api.updateItem('i1', {'score': 4});
  expect(item.score, 4);
  expect(adapter.lastRequest!.method, 'PATCH');
  expect(adapter.lastRequest!.path, '/p3-assessment-items/i1');
});

test('uploads P3 evidence with headers and role', () async {
  final file = File('${Directory.systemTemp.path}/p3-evidence.jpg')..writeAsBytesSync([1, 2, 3]);
  final adapter = FakeAdapter()..respond = ResponseBody.fromString(
    '{"attachment_id":"a1","file_name":"p.jpg","content_type":"image/jpeg","size_bytes":3,"created_at":"2026-12-12T00:00:00Z"}',
    200, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});
  final api = HttpP3EvidenceApi(Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter);

  await api.upload('i1', file, idempotencyKey: 'k1', fileName: 'p.jpg',
    contentType: 'image/jpeg', role: 'before');

  expect(adapter.lastRequest!.path, '/p3-assessment-items/i1/evidence');
  expect(adapter.lastRequest!.queryParameters['evidence_role'], 'before');
  expect(adapter.lastRequest!.headers['idempotency-key'], 'k1');
  expect(adapter.lastRequest!.headers['x-file-name'], 'p.jpg');
});
```

- [ ] **Step 2: Run the API tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/api/p3_api_test.dart -v`
Expected: FAIL — files do not exist.

- [ ] **Step 3: Implement the API**

`P3Api`:
```dart
Future<PageResult<P3ScheduleSummary>> listSchedules({
  required String assessorUserId, int page = 1, int pageSize = 50, String? status,
});
Future<P3ScheduleDetail> schedule(String scheduleId);
Future<void> start(String scheduleId);
Future<void> submit(String scheduleId);
Future<P3Assessment> assessment(String assessmentId);
Future<P3Item> updateItem(String itemId, Map<String, dynamic> payload);
Future<Map<String, String>> employees();
```

`HttpP3Api`: endpoints from Global Constraints; `start`/`submit` POST with `data: const {}`; `employees` reads `items`, maps `id` → `full_name`; list parses `PageResult` like `HttpFiveSApi`.

`P3EvidenceApi` and `HttpP3EvidenceApi`: copy `FiveSEvidenceApi`/`HttpFiveSEvidenceApi`, replacing the path prefix with `/p3-assessment-items/...` and keeping `/attachments/:id/download`.

- [ ] **Step 4: Write the failing cache/repository tests**

`test/data/repositories/p3_repository_test.dart`:

```dart
test('caches list, schedule, assessment, and employees', () async {
  final cache = P3Cache(LocalStore(dir));
  final api = FakeP3Api()
    ..firstPage = PageResult(items: [p3ScheduleSummaryFixture()], page: 1, pageSize: 50, total: 1)
    ..detailResult = p3ScheduleDetailFixture()
    ..assessmentResult = p3AssessmentFixture()
    ..employeesResult = {'emp-leader': 'Budi'};
  final repository = P3Repository(api, cache);

  final page = await repository.fetchFirstPage('u1');
  expect(page.items.single.id, 's1');
  expect((await repository.cachedSchedules())!.total, 1);

  final detail = await repository.refreshSchedule('s1');
  expect(detail.canStart, isTrue);
  expect((await repository.cachedSchedule('s1'))!.id, 's1');

  final assessment = await repository.refreshAssessment('a1');
  expect(assessment.id, 'a1');
  expect((await repository.cachedAssessment('a1'))!.id, 'a1');

  expect((await repository.employees())['emp-leader'], 'Budi');
});

test('updates a cached item locally', () async {
  final cache = P3Cache(LocalStore(dir));
  await cache.saveAssessment(p3AssessmentFixture());
  final repository = P3Repository(FakeP3Api(), cache);

  final updated = await repository.updateLocalItem('a1', 'i1', P3ItemUpdate.score(4));

  expect(updated.items.first.score, 4);
  expect((await cache.loadAssessment('a1'))!.items.first.score, 4);
});
```

- [ ] **Step 5: Run the repository tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/repositories/p3_repository_test.dart -v`
Expected: FAIL — `P3Cache`/`P3Repository` do not exist.

- [ ] **Step 6: Implement the cache and repository**

`P3Cache` paths: `p3/schedules.json`, `p3/schedules/<id>.json`, `p3/assessments/<id>.json`, `p3/employees.json`. Methods listed in the design. `saveSchedules` merges when `append` is true, deduping by id. `saveEmployees`/`loadEmployees` store `{items: {id: name}}`.

`P3Repository`:
- `cachedSchedules`, `fetchFirstPage(assessorUserId)` (save append false), `fetchNextPage(assessorUserId, page)` (save append true).
- `cachedSchedule`, `refreshSchedule` (save).
- `cachedAssessment`, `refreshAssessment` (save).
- `cacheAssessment(P3Assessment assessment)` (save without a network call; used by the optimistic submit).
- `updateLocalItem(assessmentId, itemId, update)` (load cached; throw `StateError` if missing; apply; save; return).
- `start(scheduleId)` and `submit(scheduleId)` via `mapDioFailure`.
- `employees()`: return cached if present, otherwise fetch and cache.

- [ ] **Step 7: Add fakes and providers**

In `test/support/fakes.dart`, add `FakeP3Api implements P3Api` and `FakeP3EvidenceApi implements P3EvidenceApi` mirroring `FakeFiveSApi`/`FakeFiveSEvidenceApi`, with counters and error hooks.

In `lib/app/data_providers.dart`:
```dart
final p3ApiProvider = Provider<P3Api>((ref) => HttpP3Api(ref.watch(apiClientProvider).dio));
final p3EvidenceApiProvider = Provider<P3EvidenceApi>((ref) => HttpP3EvidenceApi(ref.watch(apiClientProvider).dio));
final p3CacheProvider = Provider<P3Cache?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  return P3Cache(ref.watch(userStorageProvider).forUser(userId));
});
final p3RepositoryProvider = Provider<P3Repository?>((ref) {
  final cache = ref.watch(p3CacheProvider);
  if (cache == null) return null;
  return P3Repository(ref.watch(p3ApiProvider), cache);
});
final p3EmployeesProvider = FutureProvider<Map<String, String>>((ref) async {
  final repository = ref.watch(p3RepositoryProvider);
  if (repository == null) return const {};
  return repository.employees();
});
```
Add the imports. Wire `syncEngineProvider` later in Task 4.

- [ ] **Step 8: Run all Task 2 tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/api/p3_api_test.dart test/data/repositories/p3_repository_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 9: Commit**

```bash
git add lib/data/api/p3_api.dart lib/data/cache/p3_cache.dart lib/data/repositories/p3_repository.dart lib/app/data_providers.dart test/data/api/p3_api_test.dart test/data/repositories/p3_repository_test.dart test/support/fakes.dart
git commit -m "feat: add P3 API, cache, repository, and providers"
```

---

### Task 3: Extend the outbox for P3 items

**Files:**
- Modify: `lib/data/outbox/outbox_operation.dart`
- Modify: `lib/data/outbox/outbox_queue.dart`
- Modify: `lib/data/outbox/sync_engine.dart` (compile-safe `p3Item` cases in the audit/5S switches)
- Modify: `lib/features/sync/sync_sheet.dart` (P3 label)
- Test: `test/data/outbox/p3_outbox_test.dart`

**Interfaces:**
- Consumes: `OutboxOperation`, `OutboxQueue`.
- Produces: `OutboxModule.p3`, `OutboxKind.p3Item`, `OutboxQueue.enqueueP3Item(String assessmentId, String itemId, Map<String, dynamic> payload)`.

- [ ] **Step 1: Write the failing outbox tests**

`test/data/outbox/p3_outbox_test.dart`:

```dart
test('enqueues a P3 item with module p3', () async {
  await queue.enqueueP3Item('a1', 'i1', {'score': 4});
  final operation = queue.operations.single;
  expect(operation.module, OutboxModule.p3);
  expect(operation.kind, OutboxKind.p3Item);
  expect(operation.executionId, 'a1');
  expect(operation.entityId, 'i1');
  expect(operation.payload, {'score': 4});
});

test('coalesces edits and clears a failed flag', () async {
  await queue.enqueueP3Item('a1', 'i1', {'score': 3});
  await queue.markFailed(queue.operations.single.id, 'boom');
  await queue.enqueueP3Item('a1', 'i1', {'remarks': 'Baru'});

  final operation = queue.operations.single;
  expect(operation.payload, {'score': 3, 'remarks': 'Baru'});
  expect(operation.failed, isFalse);
  expect(operation.lastError, isNull);
});

test('round-trips p3Item through JSON', () {
  final operation = OutboxOperation(
    id: 'o1', kind: OutboxKind.p3Item, module: OutboxModule.p3,
    executionId: 'a1', entityId: 'i1', payload: {'score': 4},
    createdAt: DateTime.utc(2026, 12, 12),
  );
  final again = OutboxOperation.fromJson(operation.toJson());
  expect(again.module, OutboxModule.p3);
  expect(again.kind, OutboxKind.p3Item);
  expect(again.payload, {'score': 4});
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/outbox/p3_outbox_test.dart -v`
Expected: FAIL — `p3`/`p3Item` do not exist.

- [ ] **Step 3: Implement**

- `enum OutboxModule { audit, fiveS, p3 }`
- `enum OutboxKind { respond, evidence, finding, fiveSItem, p3Item }`
- `enqueueP3Item`: copy `enqueueFiveSItem`, matching `kind == OutboxKind.p3Item && entityId == itemId`; set `module: OutboxModule.p3`.
- To keep the tree compiling before the P3 sync pass exists, add `case OutboxKind.p3Item: continue;` to `_flushAudit` and `_flushFiveS` (their module filters make it unreachable), and add `OutboxKind.p3Item => 'Penilaian P3'` to `sync_sheet.dart`'s label switch.

- [ ] **Step 4: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/outbox/p3_outbox_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 5: Commit**

```bash
git add lib/data/outbox/outbox_operation.dart lib/data/outbox/outbox_queue.dart lib/data/outbox/sync_engine.dart lib/features/sync/sync_sheet.dart test/data/outbox/p3_outbox_test.dart
git commit -m "feat: add P3 item outbox operation"
```

---

### Task 4: P3 sync pass and pending state

**Files:**
- Modify: `lib/data/outbox/sync_engine.dart`
- Modify: `lib/features/sync/sync_controller.dart`
- Modify: `lib/features/sync/sync_sheet.dart`
- Modify: `lib/app/data_providers.dart` (`syncEngineProvider`)
- Test: `test/data/outbox/p3_sync_test.dart`
- Test: `test/features/sync/sync_controller_test.dart`

**Interfaces:**
- Consumes: `P3Api`, `P3EvidenceApi`, `P3Cache` (Task 2); `OutboxModule.p3`/`p3Item` (Task 3).
- Produces: `SyncOutcome.changedP3AssessmentIds`; `SyncState.pendingP3ItemIds`; the P3 branch in `SyncEngine._flushP3`.

- [ ] **Step 1: Write the failing sync tests**

`test/data/outbox/p3_sync_test.dart`:

```dart
test('merges the raw PATCH row into the cached P3 item', () async {
  final api = FakeP3Api()
    ..updateResult = P3Item.fromJson({
      'id': 'i1', 'score': '4', 'is_gap': false, 'remarks': 'Baru',
      'conformity_result': null, 'applicability_justification': null,
      'objective_evidence_summary': null,
    });
  final engine = SyncEngine(
    queue: queue, executionApi: FakeAuditExecutionApi(), cache: cache,
    p3Api: api, p3EvidenceApi: FakeP3EvidenceApi(), p3Cache: p3Cache,
  );
  await p3Cache.saveAssessment(p3AssessmentFixture().withEvidenceCount('i1', 2));
  await queue.enqueueP3Item('a1', 'i1', {'score': 4, 'remarks': 'Baru'});

  final outcome = await engine.flush();

  expect(outcome.status, SyncStatus.done);
  expect(outcome.changedP3AssessmentIds, contains('a1'));
  final item = (await p3Cache.loadAssessment('a1'))!.items.first;
  expect(item.score, 4);
  expect(item.remarks, 'Baru');
  expect(item.domainId, 'd1');
  expect(item.criterion.maxScore, 5);
  expect(item.evidenceCount, 2);
});

test('uploads P3 evidence with the persisted role', () async {
  final evidence = FakeP3EvidenceApi();
  final engine = SyncEngine(
    queue: queue, executionApi: FakeAuditExecutionApi(), cache: cache,
    mediaStorage: MediaStorage(dir), p3Api: FakeP3Api(),
    p3EvidenceApi: evidence, p3Cache: p3Cache,
  );
  await p3Cache.saveAssessment(p3AssessmentFixture());
  await queue.enqueueEvidence('a1', 'i1', mediaPath: photo.path,
    fileName: 'p.jpg', contentType: 'image/jpeg', idempotencyKey: 'k1',
    module: OutboxModule.p3, evidenceRole: 'before');

  final outcome = await engine.flush();

  expect(outcome.status, SyncStatus.done);
  expect(evidence.roles, ['before']);
  expect((await p3Cache.loadAssessment('a1'))!.items.first.evidenceCount, 1);
});

test('a failed P3 operation does not block an audit operation', () async {
  final auditApi = FakeAuditExecutionApi()
    ..respondResult = const AuditResponse(id: 'r1', response: 'comply', remarks: null, respondedAt: null);
  final p3Api = FakeP3Api()
    ..updateError = const AppFailure(message: 'bad', statusCode: 400);
  final engine = SyncEngine(
    queue: queue, executionApi: auditApi, cache: cache,
    p3Api: p3Api, p3EvidenceApi: FakeP3EvidenceApi(), p3Cache: p3Cache,
  );
  await cache.saveExecution(executionFixture());
  await p3Cache.saveAssessment(p3AssessmentFixture());
  await queue.enqueueP3Item('a1', 'i1', {'score': 9});
  await queue.enqueueRespond('e1', 'i1', 'comply', null);

  final outcome = await engine.flush();

  expect(outcome.status, SyncStatus.failed);
  expect(auditApi.respondCalls, 1);
  expect(queue.operations.where((o) => o.module == OutboxModule.audit), isEmpty);
  expect(queue.operations.where((o) => o.kind == OutboxKind.p3Item).single.failed, isTrue);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/outbox/p3_sync_test.dart -v`
Expected: FAIL — `SyncEngine` has no P3 fields.

- [ ] **Step 3: Implement the P3 sync pass**

In `SyncOutcome`, add `changedP3AssessmentIds` (default `const {}`). In `_merge`, union the sets. In `flush`, call `_flushP3(alive)` and merge.

`SyncEngine` constructor fields: `P3Api? p3Api`, `P3EvidenceApi? p3EvidenceApi`, `P3Cache? p3Cache`.

`_flushP3` copies `_flushFiveS`:
- operations filtered by `OutboxModule.p3`; failed head stops the module.
- `OutboxKind.p3Item`: call `p3Api.updateItem`, load cached assessment, find the cached item (or fallback to the patch), save `assessment.withItem(cachedItem.mergePatch(item))`, add the assessment id to `changedP3AssessmentIds`.
- `OutboxKind.evidence`: upload with `media.file(path)`, role, key; increment the cached item's evidence count; delete the media; add the assessment id.
- `OutboxKind.respond`/`finding`/`fiveSItem`: mark failed "Operasi P3 tidak dikenal."
- Include the `changedP3AssessmentIds` set in every early return, like 5S.

In `data_providers.dart` `syncEngineProvider`, pass:
```dart
p3Api: ref.watch(p3ApiProvider),
p3EvidenceApi: ref.watch(p3EvidenceApiProvider),
p3Cache: ref.watch(p3CacheProvider),
```

In `SyncState`, add `pendingP3ItemIds` (default `const {}`), include it in `copyWith`, and set it from `_itemIds(queue, OutboxKind.p3Item)` in `build`/`syncNow`/`_load`. In `sync_sheet.dart`, add `OutboxModule.p3` labels: item "Perubahan penilaian P3", evidence "Foto bukti P3".

Do not add the P3 assessment-controller invalidation yet; Task 7 wires it.

- [ ] **Step 4: Extend the sync controller tests**

In `test/features/sync/sync_controller_test.dart`, add:

```dart
test('publishes pending P3 item ids', () async {
  final engine = _BlockingEngine(
    queue: queue, executionApi: FakeAuditExecutionApi(), cache: cache,
  );
  final container = containerWith(engine);
  await queue.enqueueP3Item('a1', 'i1', {'score': 4});

  final flush = container.read(syncControllerProvider.notifier).syncNow();
  await Future<void>.delayed(Duration.zero);

  expect(container.read(syncControllerProvider).pendingP3ItemIds, {'i1'});
  engine.completer.complete();
  await flush;
});
```

Add P3 overrides to `containerWith` (`p3ApiProvider`, `p3EvidenceApiProvider`, `p3CacheProvider`, `p3RepositoryProvider`) so the sync controller can build. Use `FakeP3Api`, `FakeP3EvidenceApi`, `P3Cache`.

- [ ] **Step 5: Run the sync tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/outbox/p3_sync_test.dart test/features/sync/sync_controller_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 6: Commit**

```bash
git add lib/data/outbox/sync_engine.dart lib/features/sync/sync_controller.dart lib/features/sync/sync_sheet.dart lib/app/data_providers.dart test/data/outbox/p3_sync_test.dart test/features/sync/sync_controller_test.dart
git commit -m "feat: add P3 sync pass and pending state"
```

---

### Task 5: Module hub, routes, and P3 list

**Files:**
- Modify: `lib/features/home/home_screen.dart`
- Modify: `lib/app/router.dart`
- Create: `lib/features/p3/p3_list_controller.dart`
- Create: `lib/features/p3/p3_list_screen.dart`
- Create: `lib/features/p3/widgets/p3_schedule_card.dart`
- Test: `test/features/p3/p3_list_controller_test.dart`

**Interfaces:**
- Consumes: `P3Repository`, `p3EmployeesProvider`, `outboxQueueProvider`, `syncControllerProvider`.
- Produces: `P3ListState`, `P3ListController`, `p3ListControllerProvider`, `filterP3Upcoming/Running/Done`, `P3ListScreen`, `P3ScheduleCard`.

- [ ] **Step 1: Write the failing list controller tests**

`test/features/p3/p3_list_controller_test.dart`:

```dart
test('groups statuses into the three tabs', () {
  expect(filterP3Upcoming([p3ScheduleSummaryFixture(status: 'scheduled')]), hasLength(1));
  expect(filterP3Upcoming([p3ScheduleSummaryFixture(status: 'planned')]), hasLength(1));
  expect(filterP3Running([p3ScheduleSummaryFixture(status: 'in_progress')]), hasLength(1));
  expect(filterP3Running([p3ScheduleSummaryFixture(status: 'submitted')]), hasLength(1));
  expect(filterP3Running([p3ScheduleSummaryFixture(status: 'verification')]), hasLength(1));
  expect(filterP3Done([p3ScheduleSummaryFixture(status: 'completed')]), hasLength(1));
  expect(filterP3Done([p3ScheduleSummaryFixture(status: 'submitted')]), isEmpty);
});

test('uses the cache first and refreshes from the API', () async {
  final cache = P3Cache(LocalStore(dir));
  await cache.saveSchedules(PageResult(
    items: [p3ScheduleSummaryFixture(status: 'scheduled')],
    page: 1, pageSize: 50, total: 1,
  ), append: false);
  final api = FakeP3Api()
    ..firstPage = PageResult(items: [p3ScheduleSummaryFixture(status: 'completed')],
      page: 1, pageSize: 50, total: 1);
  final repository = P3Repository(api, cache);
  final container = ProviderContainer(overrides: [
    p3RepositoryProvider.overrideWithValue(repository),
    currentUserIdProvider.overrideWithValue('user-1'),
  ]);
  addTearDown(container.dispose);

  final state = await container.read(p3ListControllerProvider.future);
  expect(state.schedules.single.status, 'scheduled');

  await container.read(p3ListControllerProvider.notifier).refresh();
  expect(container.read(p3ListControllerProvider).value!.schedules.single.status, 'completed');
});

test('loads the next page without duplicates', () async {
  final cache = P3Cache(LocalStore(dir));
  final api = FakeP3Api()
    ..firstPage = PageResult(items: [p3ScheduleSummaryFixture()], page: 1, pageSize: 50, total: 2)
    ..nextPage = PageResult(items: [p3ScheduleSummaryFixture()], page: 2, pageSize: 50, total: 2);
  final repository = P3Repository(api, cache);
  final container = ProviderContainer(overrides: [
    p3RepositoryProvider.overrideWithValue(repository),
    currentUserIdProvider.overrideWithValue('user-1'),
  ]);
  addTearDown(container.dispose);

  await container.read(p3ListControllerProvider.future);
  await container.read(p3ListControllerProvider.notifier).loadMore();

  expect(container.read(p3ListControllerProvider).value!.schedules, hasLength(1));
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/p3/p3_list_controller_test.dart -v`
Expected: FAIL — controller does not exist.

- [ ] **Step 3: Implement the list controller and filters**

Copy `FiveSListController`/`FiveSListState`, replacing models and provider names. Status sets:
```dart
const _upcomingStatuses = {'planned', 'scheduled'};
const _runningStatuses = {'in_progress', 'submitted', 'verification'};
const _doneStatuses = {'completed'};
```
Use `p3RepositoryProvider` and `currentUserIdProvider`.

- [ ] **Step 4: Implement the list screen and schedule card**

Copy the 5S list screen structure:
- AppBar "P3 Saya" + profile action; tabs "Akan datang", "Berjalan", "Selesai".
- `AsyncView`, `SyncBanner`, offline banner, refresh error banner with "Coba", RefreshIndicator, empty states.
- `labelFor`: `employees[schedule.leaderEmployeeId] ?? schedule.title ?? 'Penilaian P3'`.
- `P3ScheduleCard`: leader name, title (subtitle if different), formatted date, `StatusBadge`; tap opens `/p3/schedules/:id` and, after the pushed route returns, calls `refresh(silent: true)` on the list controller so start/submit changes are visible.
- Watch `p3EmployeesProvider`; its error/loading falls back to no labels.
- On init: `refresh(silent: true)` then `syncNow()`.

- [ ] **Step 5: Enable the hub card and add the route**

In `home_screen.dart`, P3 card: `enabled: true`, remove `badge`, `onTap: () => context.push('/p3')`, description "Penilaian pemimpin lapangan".

In `router.dart`, add a top-level route:
```dart
GoRoute(
  path: '/p3',
  builder: (context, state) => const P3ListScreen(),
),
```
(Child routes are added in Tasks 6 and 7.)

- [ ] **Step 6: Add a widget test for the list tabs**

In `test/features/p3/p3_list_screen_test.dart`, pump `P3ListScreen` inside a `GoRouter` with `sessionControllerProvider`, `p3RepositoryProvider`, `p3EmployeesProvider` and `syncControllerProvider` overrides; assert the three tab labels and one leader name. Keep the fixture one `scheduled` schedule.

- [ ] **Step 7: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/p3/p3_list_controller_test.dart test/features/p3/p3_list_screen_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 8: Commit**

```bash
git add lib/features/home/home_screen.dart lib/app/router.dart lib/features/p3/p3_list_controller.dart lib/features/p3/p3_list_screen.dart lib/features/p3/widgets/p3_schedule_card.dart test/features/p3/p3_list_controller_test.dart test/features/p3/p3_list_screen_test.dart
git commit -m "feat: add P3 module hub and schedule list"
```

---

### Task 6: P3 schedule detail and start

**Files:**
- Create: `lib/features/p3/p3_schedule_controller.dart`
- Create: `lib/features/p3/p3_schedule_screen.dart`
- Modify: `lib/app/router.dart`
- Test: `test/features/p3/p3_schedule_controller_test.dart`

**Interfaces:**
- Consumes: `P3Repository`, `p3EmployeesProvider`, `connectivityOnlineProvider`, `syncControllerProvider`.
- Produces: `P3ScheduleState`, `P3ScheduleController`, `p3ScheduleControllerProvider`, `P3ScheduleScreen`.

- [ ] **Step 1: Write the failing controller tests**

`test/features/p3/p3_schedule_controller_test.dart`:

```dart
test('start refreshes the schedule and returns the assessment id', () async {
  final cache = P3Cache(LocalStore(dir));
  final api = FakeP3Api()
    ..detailResult = p3ScheduleDetailFixture(status: 'scheduled')
    ..startResult = p3ScheduleDetailFixture(status: 'in_progress', assessmentId: 'a1');
  final repository = P3Repository(api, cache);
  final container = ProviderContainer(overrides: [
    p3RepositoryProvider.overrideWithValue(repository),
  ]);
  addTearDown(container.dispose);

  final id = await container.read(p3ScheduleControllerProvider('s1').notifier).start();

  expect(id, 'a1');
  expect(api.startCalls, 1);
});

test('start failure keeps the schedule and sets an error', () async {
  final cache = P3Cache(LocalStore(dir));
  final api = FakeP3Api()
    ..detailResult = p3ScheduleDetailFixture(status: 'scheduled')
    ..startError = const AppFailure(message: 'Tidak berhak');
  final repository = P3Repository(api, cache);
  final container = ProviderContainer(overrides: [
    p3RepositoryProvider.overrideWithValue(repository),
  ]);
  addTearDown(container.dispose);

  final id = await container.read(p3ScheduleControllerProvider('s1').notifier).start();

  expect(id, isNull);
  expect(container.read(p3ScheduleControllerProvider('s1')).value!.startError!.message, 'Tidak berhak');
});

test('canStart only when scheduled and the start action exists', () {
  expect(p3ScheduleDetailFixture(status: 'scheduled').canStart, isTrue);
  expect(p3ScheduleDetailFixture(status: 'in_progress').canStart, isFalse);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/p3/p3_schedule_controller_test.dart -v`
Expected: FAIL — controller does not exist.

- [ ] **Step 3: Implement the controller**

Mirror `FiveSScheduleController`:
- `build`: cached detail first, else `refreshSchedule`.
- `refresh`: network, keep cached on failure with `refreshError`.
- `start`: guard `schedule.canStart`; set `starting`; call `repository.start`; then fetch `repository.refreshSchedule` to obtain `assessment?.id`; on success return the id. On `AppFailure`, set `startError`; if the start call succeeded but the refresh failed, set the error to `'Penilaian dimulai. Muat ulang detail.'` and return null. On success, invalidate the list controller and call `p3ListControllerProvider.notifier.refresh(silent: true)`; import `p3_list_controller.dart`.

- [ ] **Step 4: Implement the screen**

Copy the 5S schedule screen structure:
- AppBar "Detail Jadwal P3"; `AsyncView`, `SyncBanner`.
- Header card: leader name (employees), title, date, `StatusBadge`.
- Info card: "Tujuan assessment", "Kriteria keberhasilan", "Ekspektasi bukti", "Konteks risiko" (`-` when null).
- Assessment card when `assessment != null`: assessment no, status, total score, "Buka Penilaian".
- Bottom bar: "Mulai Penilaian" when `canStart`; disabled when offline or starting; message "Butuh koneksi untuk memulai."; `startError` displayed.
- `start()` navigates to `/p3/assessments/<id>` and refreshes on return.

Add the routes:
```dart
GoRoute(path: '/p3/schedules/:id', builder: (_, state) => P3ScheduleScreen(scheduleId: state.pathParameters['id']!)),
GoRoute(path: '/p3/assessments/:id', builder: (_, state) => P3AssessmentScreen(assessmentId: state.pathParameters['id']!)),
```
The assessment screen import is added in Task 7; in this task only add the schedule route.

- [ ] **Step 5: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/p3/p3_schedule_controller_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 6: Commit**

```bash
git add lib/features/p3/p3_schedule_controller.dart lib/features/p3/p3_schedule_screen.dart lib/app/router.dart test/features/p3/p3_schedule_controller_test.dart
git commit -m "feat: add P3 schedule detail and start"
```

---

### Task 7: P3 assessment screen, card, rail, and sync invalidation

**Files:**
- Create: `lib/features/p3/p3_assessment_controller.dart`
- Create: `lib/features/p3/p3_assessment_screen.dart`
- Create: `lib/features/p3/widgets/p3_domain_rail.dart`
- Create: `lib/features/p3/widgets/p3_criterion_card.dart`
- Modify: `lib/features/sync/sync_controller.dart`
- Modify: `lib/app/router.dart`
- Test: `test/features/p3/p3_assessment_controller_test.dart`
- Test: `test/features/p3/p3_criterion_card_test.dart`

**Interfaces:**
- Consumes: `P3Repository`, `P3ItemUpdate`, `OutboxQueue`, `syncControllerProvider`, `p3EmployeesProvider`, `connectivityOnlineProvider`.
- Produces: `P3AssessmentState`, `P3AssessmentController`, `p3AssessmentControllerProvider`, `p3PendingCount(OutboxQueue?, String)`, `P3AssessmentScreen`, `P3DomainRail`, `P3CriterionCard`.
- Wires: `SyncController.syncNow` invalidates `p3AssessmentControllerProvider` for `changedP3AssessmentIds`; `discard` handles `OutboxModule.p3` like 5S.

**UI gate:** run the four UI skills before the assessment screen, rail, and card.

- [ ] **Step 1: Write the failing controller tests**

`test/features/p3/p3_assessment_controller_test.dart`:

```dart
test('saveItem updates the visible state, queues, and caches', () async {
  final cache = P3Cache(LocalStore(dir));
  await cache.saveAssessment(p3AssessmentFixture());
  final queue = OutboxQueue(OutboxStore(LocalStore(dir)));
  final container = ProviderContainer(overrides: [
    p3RepositoryProvider.overrideWithValue(P3Repository(FakeP3Api(), cache)),
    outboxQueueProvider.overrideWithValue(queue),
    syncControllerProvider.overrideWith(FakeSyncController.new),
  ]);
  addTearDown(container.dispose);
  final controller = container.read(p3AssessmentControllerProvider('a1').notifier);
  await container.read(p3AssessmentControllerProvider('a1').future);

  await controller.saveItem('i1', P3ItemUpdate.score(4));

  final state = container.read(p3AssessmentControllerProvider('a1')).value!;
  expect(state.assessment.items.first.score, 4);
  final op = queue.operations.single;
  expect(op.module, OutboxModule.p3);
  expect(op.payload, {'score': 4});
  expect((await cache.loadAssessment('a1'))!.items.first.score, 4);
});

test('refresh keeps local values while the outbox is pending', () async {
  final cache = P3Cache(LocalStore(dir));
  await cache.saveAssessment(p3AssessmentFixture().withItem(p3ItemFixture(score: 4)));
  final queue = OutboxQueue(OutboxStore(LocalStore(dir)));
  await queue.enqueueP3Item('a1', 'i1', {'score': 4});
  final api = FakeP3Api()..assessmentResult = p3AssessmentFixture();
  final container = ProviderContainer(overrides: [
    p3RepositoryProvider.overrideWithValue(P3Repository(api, cache)),
    outboxQueueProvider.overrideWithValue(queue),
    syncControllerProvider.overrideWith(FakeSyncController.new),
  ]);
  addTearDown(container.dispose);
  await container.read(p3AssessmentControllerProvider('a1').future);

  await container.read(p3AssessmentControllerProvider('a1').notifier).refresh();

  expect(container.read(p3AssessmentControllerProvider('a1')).value!.assessment.items.first.score, 4);
  expect(api.assessmentCalls, 0);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/p3/p3_assessment_controller_test.dart -v`
Expected: FAIL — controller does not exist.

- [ ] **Step 3: Implement the controller**

Mirror the hardened 5S controller without stages:
- `P3AssessmentState`: `assessment`, `refreshError`, `submitError`, `submitRefreshError`, `submitting`, `submitUnknown`.
- `build`: `repository.cachedAssessment` first, else `refreshAssessment`.
- `refresh()`: load the queue, return early while `p3PendingCount > 0` and a state exists; fetch and replace; on `AppFailure` keep cached + `refreshError`.
- `saveItem(itemId, update)`: find the item in state (return if absent); update state optimistically; enqueue `enqueueP3Item`; `repository.updateLocalItem`; on failure restore the previous assessment + `submitError` "Gagal menyimpan perubahan lokal."; then `unawaited(syncNow())`.
- `pendingCount()` uses `p3PendingCount`.
- `guardIssues()` and `submit()` come in Task 8; declare the getter returning `const []` and `submit()` returning `false` as placeholders so the screen compiles? Better: implement only after Task 8; the screen in this task has no submit button. Do not declare placeholders unless needed. The screen bottom bar in this task shows only the status text; Task 8 adds submit.

`p3PendingCount`:
```dart
int p3PendingCount(OutboxQueue? queue, String assessmentId) =>
    queue?.operations.where((o) => o.module == OutboxModule.p3 && o.executionId == assessmentId).length ?? 0;
```

- [ ] **Step 4: Wire invalidation and discard**

In `sync_controller.dart`:
- add `import '../p3/p3_assessment_controller.dart';`
- in `syncNow`, after the 5S loop:
```dart
for (final assessmentId in outcome.changedP3AssessmentIds) {
  ref.invalidate(p3AssessmentControllerProvider(assessmentId));
}
```
- in `discard`, add a `OutboxModule.p3` branch before the audit branches:
```dart
if (operation.module == OutboxModule.p3) {
  if (operation.kind == OutboxKind.evidence && operation.mediaPath != null) {
    await media?.delete(operation.mediaPath!);
  }
  await queue.discard(operation.id);
  var refetchFailed = false;
  final repository = ref.read(p3RepositoryProvider);
  if (repository != null) {
    try { await repository.refreshAssessment(operation.executionId); }
    catch (_) { refetchFailed = true; }
  }
  ref.invalidate(p3AssessmentControllerProvider(operation.executionId));
  await syncNow();
  if (refetchFailed) {
    state = state.copyWith(failure: const AppFailure(message: 'Perubahan dibuang, tetapi data P3 gagal dimuat ulang.'));
  }
  return;
}
```
Add a sync-controller test that a failed P3 item's discard restores the cached value and refreshes the controller state (mirror the 5S discard test).

- [ ] **Step 5: Implement the domain rail and criterion card**

`P3DomainRail`: copy `five_s/widgets/domain_rail.dart`, replace `FiveSDomain` with `P3Domain`; same layout, semantics, and progress label. Returns `SizedBox(height: 76)` with a horizontal ListView.

`P3CriterionCard`:
- Constructor: `item`, `editable`, `pending`, `failed`, `onChanged`, `onRetry`, `onDiscard`, `evidence`, optional `onInvalidChanged`.
- State: controllers for score/remarks/evidence/applicability; `_conformity`; `_scoreError`; a 500 ms debounce over all controllers; save on blur and debounce; cancel the timer in `dispose`.
- Always render score and conformity; `enabled: editable`.
- Score validation: parse decimal, `0..max`; invalid sets an inline error and calls `onInvalidChanged(true)`; valid clears it.
- Conformity dropdown values: `conforming`/`partially_conforming`/`nonconforming`/`not_applicable` with the same labels as 5S.
- Applicability field when `not_applicable`.
- Remarks and evidence summary text fields.
- Criterion acceptance box and "Bukti wajib" guidance when `evidenceRequired`.
- Finding badge when `item.finding != null` ("Temuan {no} · {status}").
- Pending/failed rows with retry/discard (copy 5S).
- `evidence` slot below the fields.

- [ ] **Step 6: Implement the assessment screen**

Copy the 5S assessment screen and remove stages:
- Header card: assessment no, status, leader name (employees), stage message:
  - `in_progress`: "Isi skor dan hasil kesesuaian tiap kriteria."
  - `submitted`/`verification`: "Menunggu verifikasi koordinator."
  - `completed`: "Penilaian selesai."
- Score panel when `scores`/`totalScore` exist (domain chips + total), same formatting as 5S.
- Domain rail and domain sections with progress `done/total` where done = score != null || conformity != null.
- `P3CriterionCard` per item; `editable: status == 'in_progress'`; pass pending from `sync.pendingP3ItemIds.contains(item.id)`, failed from `_itemOperation(queue, item.id)?.failed`, retry/discard via the sync controller.
- `evidence: const SizedBox()` for now; Task 9 swaps in `P3EvidenceStrip`.
- Invalid score set; `P3AssessmentScreen` has no submit bar in this task; the bottom bar shows the stage message only.
- On-demand rail/issue jumps: `_revealAndScroll` sets `ScrollCacheExtent.pixels(100000)`, waits `endOfFrame`, `Scrollable.ensureVisible`, then restores null. Guard `target.mounted`.
- Init: refresh then `syncNow`.
- Show `refreshError` inline.

Add the assessment route in `router.dart`.

- [ ] **Step 7: Write the widget tests**

`test/features/p3/p3_criterion_card_test.dart`:
- `editable: false` disables score/conformity/remarks/evidence.
- typing remarks saves after 600 ms without blur (one `P3ItemUpdate` with `remarks`).
- score 9 with max 5 shows "Skor harus 0–5." and calls `onInvalidChanged(true)`.
- failed item shows "Gagal disinkronkan." with "Coba lagi"/"Buang".

- [ ] **Step 8: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/p3/p3_assessment_controller_test.dart test/features/p3/p3_criterion_card_test.dart test/features/sync/sync_controller_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 9: Commit**

```bash
git add lib/features/p3/p3_assessment_controller.dart lib/features/p3/p3_assessment_screen.dart lib/features/p3/widgets/p3_domain_rail.dart lib/features/p3/widgets/p3_criterion_card.dart lib/features/sync/sync_controller.dart lib/app/router.dart test/features/p3/p3_assessment_controller_test.dart test/features/p3/p3_criterion_card_test.dart test/features/sync/sync_controller_test.dart
git commit -m "feat: add P3 assessment editing screen"
```

---

### Task 8: P3 submit guard, submit, and scores

**Files:**
- Create: `lib/features/p3/p3_submit_guard.dart`
- Modify: `lib/features/p3/p3_assessment_controller.dart`
- Modify: `lib/features/p3/p3_assessment_screen.dart`
- Modify: `lib/features/p3/widgets/p3_criterion_card.dart` (only if the invalid callback needs wiring)
- Test: `test/features/p3/p3_submit_guard_test.dart`
- Test: `test/features/p3/p3_assessment_controller_test.dart`
- Test: `test/features/p3/p3_assessment_screen_test.dart`

**Interfaces:**
- Produces: `P3SubmitIssue`, `p3SubmitIssues(P3Assessment)`, `P3AssessmentController.guardIssues()`, `P3AssessmentController.submit()`.
- Consumes: `P3Repository.submit`.

- [ ] **Step 1: Write the failing guard tests**

`test/features/p3/p3_submit_guard_test.dart`:

```dart
test('lists missing scores, conformity, justification, remarks, and evidence', () {
  final assessment = p3AssessmentFixture(itemCount: 1).withItem(
    p3ItemFixture(evidenceRequired: true),
  );
  final issues = p3SubmitIssues(assessment);
  expect(issues.map((i) => i.message), containsAll([
    'Skor belum diisi.',
    'Hasil kesesuaian belum dipilih.',
  ]));
});

test('a complete item has no issues', () {
  final assessment = p3AssessmentFixture(itemCount: 1).withItem(
    p3ItemFixture(score: 4, conformity: 'conforming', remarks: 'OK'),
  );
  expect(p3SubmitIssues(assessment), isEmpty);
});

test('not applicable needs a justification and skips score/evidence', () {
  final missing = p3AssessmentFixture(itemCount: 1).withItem(
    p3ItemFixture(conformity: 'not_applicable'),
  );
  expect(p3SubmitIssues(missing).single.message, 'Alasan tidak berlaku belum diisi.');

  final complete = p3AssessmentFixture(itemCount: 1).withItem(
    p3ItemFixture(conformity: 'not_applicable', applicability: 'Tidak relevan'),
  );
  expect(p3SubmitIssues(complete), isEmpty);
});

test('partial/nonconforming needs remarks; evidence needs photo and summary', () {
  final partial = p3AssessmentFixture(itemCount: 1).withItem(
    p3ItemFixture(score: 3, conformity: 'partially_conforming'),
  );
  expect(p3SubmitIssues(partial).single.message,
    'Catatan untuk hasil sebagian/tidak sesuai belum diisi.');

  final evidence = p3AssessmentFixture(itemCount: 1)
      .withItem(p3ItemFixture(score: 4, conformity: 'conforming', evidenceRequired: true));
  expect(p3SubmitIssues(evidence).single.message,
    'Bukti foto/ringkasan bukti belum lengkap.');
});
```

- [ ] **Step 2: Run the guard tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/p3/p3_submit_guard_test.dart -v`
Expected: FAIL — guard does not exist.

- [ ] **Step 3: Implement the guard**

```dart
class P3SubmitIssue {
  const P3SubmitIssue({required this.itemId, required this.domainName,
    required this.criterionNo, required this.message});
  final String itemId;
  final String domainName;
  final String? criterionNo;
  final String message;
}

List<P3SubmitIssue> p3SubmitIssues(P3Assessment assessment) { ... }
```

Rules exactly as Global Constraints. Domain name from `assessment.domains` by `item.domainId` (fallback `'-'`). Skip items whose criterion is missing. Message strings exactly as the tests.

- [ ] **Step 4: Add controller submit tests**

In `test/features/p3/p3_assessment_controller_test.dart`:

```dart
test('submit succeeds, marks submitted, and refreshes scores', () async {
  final cache = P3Cache(LocalStore(dir));
  await cache.saveAssessment(p3AssessmentFixture(complete: true));
  final api = FakeP3Api()
    ..assessmentResult = p3AssessmentFixture(status: 'submitted', complete: true);
  final container = ProviderContainer(overrides: [
    p3RepositoryProvider.overrideWithValue(P3Repository(api, cache)),
    outboxQueueProvider.overrideWithValue(OutboxQueue(OutboxStore(LocalStore(dir)))),
  ]);
  addTearDown(container.dispose);
  await container.read(p3AssessmentControllerProvider('a1').future);

  final ok = await container.read(p3AssessmentControllerProvider('a1').notifier).submit();

  expect(ok, isTrue);
  expect(api.submitCalls, 1);
  expect(container.read(p3AssessmentControllerProvider('a1')).value!.assessment.status, 'submitted');
});

test('submit is refused while items are incomplete', () async {
  final cache = P3Cache(LocalStore(dir));
  await cache.saveAssessment(p3AssessmentFixture());
  final container = ProviderContainer(overrides: [
    p3RepositoryProvider.overrideWithValue(P3Repository(FakeP3Api(), cache)),
    outboxQueueProvider.overrideWithValue(OutboxQueue(OutboxStore(LocalStore(dir)))),
  ]);
  addTearDown(container.dispose);
  await container.read(p3AssessmentControllerProvider('a1').future);

  final ok = await container.read(p3AssessmentControllerProvider('a1').notifier).submit();

  expect(ok, isFalse);
});

test('submit server error is displayed', () async {
  final cache = P3Cache(LocalStore(dir));
  await cache.saveAssessment(p3AssessmentFixture(complete: true));
  final api = FakeP3Api()
    ..submitError = const AppFailure(message: 'Scoring is not configured', statusCode: 409);
  final container = ProviderContainer(overrides: [
    p3RepositoryProvider.overrideWithValue(P3Repository(api, cache)),
    outboxQueueProvider.overrideWithValue(OutboxQueue(OutboxStore(LocalStore(dir)))),
  ]);
  addTearDown(container.dispose);
  await container.read(p3AssessmentControllerProvider('a1').future);

  final ok = await container.read(p3AssessmentControllerProvider('a1').notifier).submit();

  expect(ok, isFalse);
  expect(container.read(p3AssessmentControllerProvider('a1')).value!.submitError!.message,
    'Scoring is not configured');
});
```

- [ ] **Step 5: Implement submit in the controller**

`submit()`:
1. Read state and repository; return false if missing.
2. If `guardIssues().isNotEmpty` → false.
3. If `pendingCount() > 0` → set `submitError` "Sinkronkan dulu sebelum mengirim." and return false.
4. Set `submitting: true`, clear errors.
5. Call `repository.submit(scheduleId)`.
6. On success: set the assessment `withStatus('submitted')` immediately and persist it with `repository.cacheAssessment(optimistic)`; try `repository.refreshAssessment`; if it succeeds, replace state and clear submitting; if it fails, keep the optimistic status and set `submitRefreshError` "Penilaian terkirim. Muat ulang untuk melihat skor." Invalidate the schedule controller and call `p3ListControllerProvider.notifier.refresh(silent: true)` so the list reflects `submitted` from the network instead of the stale cache. Return true.
7. On `AppFailure`: attempt a refresh. If the refreshed status is not `in_progress`, treat as submitted (replace state, return true). If still `in_progress`, set `submitError` and `submitting: false`, return false. If the refresh throws, set `submitUnknown: true` + `submitError` "Status pengiriman tidak diketahui. Muat ulang." and return false.

- [ ] **Step 6: Add the submit bar and guard sheet to the screen**

- Track `_invalidItems` like 5S; block submit with a snackbar "Ada skor yang tidak valid. Perbaiki dulu."
- Bottom bar:
  - `in_progress`: FilledButton "Kirim Penilaian"; disabled when `pending > 0 || submitting || !online || submitUnknown`; messages "Sinkronkan dulu sebelum mengirim.", "Butuh koneksi untuk mengirim.", "Status pengiriman tidak diketahui. Muat ulang.".
  - `submitted`/`verification`: "Menunggu verifikasi koordinator."
  - `completed`: "Penilaian selesai."
- On tap: flush focus, reject invalid scores, compute `p3SubmitIssues`; if any, show a bottom sheet titled "Lengkapi sebelum kirim" listing `'${domainName} · ${criterionNo}'` + message; tapping a row closes, sets the active domain, and scrolls to the item. If none, show a confirmation dialog "Kirim penilaian? Penilaian tidak dapat diubah setelah dikirim." then `controller.submit()`.
- Show `submitError` and `submitRefreshError` under the bar.
- After submit, the header/status and score chips update from the state.

- [ ] **Step 7: Add a screen widget test**

`test/features/p3/p3_assessment_screen_test.dart`: pump the screen with a cached incomplete assessment; tap "Kirim Penilaian"; expect the guard sheet and a message; assert the API submit was not called. Use a fake repository/api.

- [ ] **Step 8: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/p3/p3_submit_guard_test.dart test/features/p3/p3_assessment_controller_test.dart test/features/p3/p3_assessment_screen_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 9: Commit**

```bash
git add lib/features/p3/p3_submit_guard.dart lib/features/p3/p3_assessment_controller.dart lib/features/p3/p3_assessment_screen.dart lib/features/p3/widgets/p3_criterion_card.dart test/features/p3/p3_submit_guard_test.dart test/features/p3/p3_assessment_controller_test.dart test/features/p3/p3_assessment_screen_test.dart
git commit -m "feat: add P3 submit guard and submit"
```

---

### Task 9: P3 photo evidence

**Files:**
- Create: `lib/data/repositories/p3_evidence_repository.dart`
- Create: `lib/features/p3/widgets/p3_evidence_strip.dart`
- Modify: `lib/app/data_providers.dart` (`p3EvidenceRepositoryProvider`)
- Modify: `lib/features/p3/p3_assessment_screen.dart` (pass the strip into the card)
- Modify: `lib/features/sync/sync_controller.dart` (scoped evidence invalidation)
- Test: `test/data/repositories/p3_evidence_repository_test.dart`
- Test: `test/features/p3/p3_evidence_strip_test.dart`

**Interfaces:**
- Consumes: `P3EvidenceApi`, `OutboxQueue`, `MediaStorage`, `MediaPicker`.
- Produces: `P3EvidenceRepository` (`pickAndQueue`, `list`, `download`), `p3EvidenceRepositoryProvider`, `p3EvidenceListProvider`, `p3EvidenceAttachmentBytesProvider`, `P3EvidenceStrip`.

- [ ] **Step 1: Write the failing repository test**

`test/data/repositories/p3_evidence_repository_test.dart`:

```dart
test('queues evidence with the P3 module and role', () async {
  final queue = OutboxQueue(OutboxStore(LocalStore(dir)));
  final repository = P3EvidenceRepository(
    api: FakeP3EvidenceApi(), queue: queue, media: MediaStorage(dir),
  );
  final source = File('${dir.path}/source.jpg')..writeAsBytesSync([1, 2, 3]);

  await repository.pickAndQueue('a1', 'i1', 'before', source);

  final op = queue.operations.single;
  expect(op.module, OutboxModule.p3);
  expect(op.kind, OutboxKind.evidence);
  expect(op.evidenceRole, 'before');
  expect(op.idempotencyKey, isNotEmpty);
  expect(op.mediaPath, isNotNull);
});

test('lists and downloads through the P3 evidence API', () async {
  final api = FakeP3EvidenceApi()
    ..listResult = const [Attachment(attachmentId: 'at1', fileName: 'p.jpg',
      contentType: 'image/jpeg', sizeBytes: 3, createdAt: '2026-12-12')];
  final repository = P3EvidenceRepository(
    api: api, queue: OutboxQueue(OutboxStore(LocalStore(dir))), media: MediaStorage(dir),
  );
  expect((await repository.list('i1')).single.attachmentId, 'at1');
  await repository.download('at1');
  expect(api.downloadCalls, 1);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/repositories/p3_evidence_repository_test.dart -v`
Expected: FAIL — repository does not exist.

- [ ] **Step 3: Implement the repository and providers**

Copy `FiveSEvidenceRepository`: compress the source into `MediaStorage` (`pickAndQueue` generates a UUID idempotency key, stores the file, and enqueues `enqueueEvidence(..., module: OutboxModule.p3, evidenceRole: role)`), `list`, `download`. Add `p3EvidenceRepositoryProvider` in `data_providers.dart` mirroring the 5S provider.

- [ ] **Step 4: Implement the evidence strip**

Copy `five_s_evidence_strip.dart` and replace the 5S providers with:
```dart
final p3EvidenceListProvider =
    FutureProvider.autoDispose.family<List<Attachment>, String>((ref, itemId) async {
  final repository = ref.watch(p3EvidenceRepositoryProvider);
  if (repository == null) return const [];
  return repository.list(itemId);
});
final p3EvidenceAttachmentBytesProvider =
    FutureProvider.autoDispose.family<Uint8List, String>((ref, attachmentId) async {
  ... repository.download(attachmentId) ...
});
```
Keep the role chips (Sebelum/Sesudah/Bukti lain), pending local thumbnails, 48dp delete target with a 48dp hit box, `cachedCount` fallback, camera/gallery buttons, and disabled state.

- [ ] **Step 5: Wire the strip into the assessment card**

In `p3_assessment_screen.dart`, replace the placeholder:
```dart
evidence: P3EvidenceStrip(
  assessmentId: assessment.id,
  itemId: item.id,
  enabled: assessment.status == 'in_progress',
  cachedCount: item.evidenceCount,
),
```
`P3CriterionCard` requires no signature change because `evidence` is already a `Widget`.

- [ ] **Step 6: Scope evidence invalidation**

In `SyncController.syncNow`, capture the P3 evidence item ids from the queue before the flush:
```dart
final p3EvidenceItems = queue.operations
    .where((o) => o.module == OutboxModule.p3 && o.kind == OutboxKind.evidence)
    .map((o) => o.entityId)
    .toSet();
```
After the flush, for each id with no remaining P3 evidence operation, `ref.invalidate(p3EvidenceListProvider(itemId));`. Import the strip provider.

Add a sync-controller test mirroring the 5S evidence test: keep a listener on `p3EvidenceListProvider('i1')`, enqueue an evidence op, flush with an engine that removes operations, and assert the fake `listCalls` increments.

- [ ] **Step 7: Write the strip widget test**

`test/features/p3/p3_evidence_strip_test.dart`: override `p3EvidenceListProvider` to return an empty list and a fake queue; pump `P3EvidenceStrip`; expect the three role chips, "Belum ada foto.", and "0". Add a test with `cachedCount: 2` expecting "2".

- [ ] **Step 8: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/repositories/p3_evidence_repository_test.dart test/features/p3/p3_evidence_strip_test.dart test/features/sync/sync_controller_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 9: Commit**

```bash
git add lib/data/repositories/p3_evidence_repository.dart lib/features/p3/widgets/p3_evidence_strip.dart lib/app/data_providers.dart lib/features/p3/p3_assessment_screen.dart lib/features/sync/sync_controller.dart test/data/repositories/p3_evidence_repository_test.dart test/features/p3/p3_evidence_strip_test.dart test/features/sync/sync_controller_test.dart
git commit -m "feat: add P3 photo evidence"
```

---

### Task 10: Failed-item recovery, hardening, and device E2E

**Files:**
- Test: `test/features/p3/p3_criterion_card_test.dart` (failed state, if not already covered)
- Modify: `.superpowers/sdd/2026-12-11-aims-mobile-p3/progress.md` (ledger)
- Build: `build/app/outputs/flutter-apk/app-release.apk`

**Interfaces:**
- Consumes: the complete P3 feature.

- [ ] **Step 1: Confirm failed-item recovery**

If the Task 7 card already shows "Gagal disinkronkan." with "Coba lagi"/"Buang", add a regression widget test rather than new production code. If a failed discard still shows local values, fix the discard invalidation and assert the controller state, not just the cache.

- [ ] **Step 2: Prepare P3 test data (test-only)**

Using the dev DB (record a ledger ruling):
- Assign admin `e01bb58d-9cc7-45f5-9b7d-6423a35573f4` the `P3_ASSESSOR` role if missing.
- Reuse schedule `9b1aee72-7814-4fd9-a8b8-875d72dbf898` or create one: set title `P3 Uji Mobile`, `assessor_user_id = admin`, `p3_template_version_id = d725c474-0e84-43d0-a012-064062ee7bc4`, `scheduled_start` in the near future, and a leader/unit whose employee is not linked to the admin user (otherwise self-assessment is refused).
- Move the workflow instance to the P3 `scheduled` state and set `p3_schedules.status = 'scheduled'`. Both are required; otherwise `start` returns 409.
- Verify `GET /p3-schedules?assessor_user_id=<admin>` returns it and the detail's `actions` contains `start`.

- [ ] **Step 3: Run the full suite and analyze**

Run:
```bash
TEMP=D:/tmp TMP=D:/tmp flutter analyze
TEMP=D:/tmp TMP=D:/tmp flutter test
```
Expected: analyze clean; all tests pass (140 existing + P3 tests).

- [ ] **Step 4: Build and install the release APK**

```bash
GRADLE_USER_HOME=D:/gradle-home TEMP=D:/tmp TMP=D:/tmp flutter build apk --release --dart-define=API_BASE_URL=http://192.168.11.2:3200
D:/platform-tools/adb.exe -s c320a869 install -r build/app/outputs/flutter-apk/app-release.apk
```

Verify the AIMS launcher icon and the admin login still work.

- [ ] **Step 5: Run the device E2E**

1. Hub → P3 → Akan datang → schedule detail.
2. Start; confirm the assessment opens.
3. Fill all 6 criteria (score, conformity, remarks). Add one photo.
4. Partial offline before submit: edit one criterion, disable WiFi, confirm the pending badge, re-enable WiFi, and verify the server item value changed. Then sync is clean.
5. Clear one required score; tap "Kirim Penilaian"; confirm the guard lists the criterion and submit is not called.
6. Complete the missing field; submit; confirm the confirmation dialog, `submitted` status, domain/total score chips, and read-only fields.
7. Verify the server: `GET /p3-assessments/:id` shows `status=submitted` and the scores; the schedule is `submitted`.
8. Screenshot each major state.

- [ ] **Step 6: Commit, ledger, and push**

Record the test-data bypass and E2E rulings in the ledger. Commit the remaining test changes, then:
```bash
git push origin main
```
Confirm `git status -sb` shows `main...origin/main` with no ahead commits.

---

## Self-Review

- **Spec coverage:** goals map to Tasks 1–9 (models, API/cache, list, detail/start, assessment, submit, evidence); home/route to Task 5; offline sync to Tasks 3–4 and 9; test data and device E2E to Task 10.
- **Step scan:** each step names a file/signature/test assertion; no "handle edge cases" placeholders. The submit recovery contract is pinned in Task 8.
- **Type consistency:** `P3ItemUpdate` constructors, `P3Assessment.withStatus/withItem/withEvidenceCount`, `P3Repository` method names, `p3AssessmentControllerProvider`, `p3PendingCount`, and `P3EvidenceStrip` parameters are used consistently across tasks.
- **Review Focus:** each of the 8 lines points to a test in its owning task; the rail jump is device-checked in Task 10.
