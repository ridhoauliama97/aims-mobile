# AIMS Mobile — CAPA v1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the CAPA owner field module to AIMS Mobile: CAPA list and detail, plan editing, root causes, due-date changes, evidence photos, and the analyze → plan → implement → submit transitions, with offline plan/photo support.

**Architecture:** Flutter/Riverpod/Dio on the existing field-app foundation. A separate CAPA vertical slice mirrors P3: models → API → per-user cache → repository → controllers/screens, plus `OutboxModule.capa` / `OutboxKind.capaField` and a CAPA flush pass. Transitions, root-cause CRUD, and due-date changes are online-only; plan text and evidence are queued. Verification/closure/create/assignment stay on web. No backend changes.

**Tech Stack:** Flutter 3.50.2 / Dart 3.14.2, Material 3, flutter_riverpod 3.5, go_router, dio, flutter_secure_storage, connectivity_plus, image_picker, flutter_image_compress, path_provider, path, uuid, intl. Hand-written models; no code generation.

**Spec:** `docs/superpowers/specs/2026-12-11-aims-mobile-capa-design.md`

## Global Constraints

- Android only, portrait only, minSdk 24. No new dependencies.
- API base `${API_BASE_URL}/api/v1`; cookie `aims_session`; no Bearer token, no refresh token.
- Timeouts: connect 10 s, receive 20 s, upload 60 s.
- CAPA endpoints: `GET /corrective-actions?page_size=50`, `GET /corrective-actions/:id`,
  `PATCH /corrective-actions/:id`, `POST/DELETE /corrective-actions/:id/root-causes...`,
  `POST /corrective-actions/:id/due-date`,
  `POST /corrective-actions/:id/transitions/{analyze|plan|implement|submit}`,
  evidence under `/corrective-actions/:id/evidence`, user lookup `GET /users?page_size=500`,
  employee lookup `GET /employees?page_size=500`.
- Evidence headers: `x-file-name` and `idempotency-key`; query `evidence_role=before|after|evidence`.
- Backend source of truth is `Z:/aims/aims` + the live DB. Do not use `D:/Projects/panen/aims`.
- CAPA is editable only in `open`, `root_cause_analysis`, `action_planned`, `implementation`,
  `rejected`.
- Owner transitions: `analyze` from `open`; `plan` from `root_cause_analysis` (needs due date
  and primary root cause); `implement` from `action_planned` or `rejected`; `submit` from
  `implementation` (needs at least one evidence link). Verification/close/reject/cancel are
  verifier/manager-only and are not implemented.
- Transition buttons come from the detail's `actions` (server role + permission). Editors
  come from an editable status **and** `corrective_actions:update` in the profile permissions.
- Plan text edits and evidence are outbox operations; root-cause CRUD, due-date changes, and
  transitions are online-only.
- A queued `capaField` PATCH that gets 409/403 is marked failed with the server message; the
  local text remains visible until an explicit discard. No silent auto-drop.
- Per-user storage root: `<app support>/users/<userId>/`. Never flush another user's outbox.
- Photos: camera/gallery, longest edge 1600 px, JPEG quality 80, target < 2 MB.
- UI copy Bahasa Indonesia; dates `id_ID`; light theme only.
- Visual tokens: Barlow, Barlow Semi Condensed, IBM Plex Mono; navy `#1E3A5F`, action blue
  `#2563EB`, paper `#F8FAFC`, border `#E2E8F0`, green `#16A34A`, red `#DC2626`, amber `#D97706`.
- One accent, one grey family, cards/inputs/buttons 12, badges pill. 48dp touch targets,
  4.5:1 contrast, labels, TalkBack, safe areas, text scaling.
- UI work uses `frontend-design`, `ui-taste`, `ui-ux-pro-max`, `ui-design`. No Sleek.
- No CAPA creation, assignee changes, verification/close/reject, effectiveness review, or
  cancellation. No deleting uploaded server evidence; only pending local photos.
- Page size 50. One unfiltered CAPA page stream; tabs are client-side groups.
- Run tests/builds with `TEMP=D:/tmp TMP=D:/tmp` and `GRADLE_USER_HOME=D:/gradle-home`.

## Review Focus

1. **Plan is attempted with a missing due date or primary root cause.** The local guard must list what is missing before the server; a server 400 must still be displayed. Test in Task 7 and Task 9.
2. **Submit is attempted with no evidence.** The guard must block or show the backend message; never queue a transition. Test in Task 9.
3. **A failed CAPA field operation blocks audit/5S/P3 uploads.** Modules must flush independently. Test in Task 4.
4. **A queued plan edit flushes after the CAPA is frozen.** A 409 marks the op failed with the server message; local text stays visible until explicit discard. Test in Task 6.
5. **A read-only verifier sees editors.** Editors must be hidden without `corrective_actions:update`. Test in Task 6.
6. **Root-cause add/delete or due-date change is attempted offline.** It must be disabled with a clear message, never queued. Test in Task 7.
7. **A transition succeeds but the detail refresh fails.** The new status must be shown, edits locked, and no duplicate transition offered. Test in Task 9.
8. **An empty tab hides older CAPAs.** Empty tabs must keep "Muat lebih banyak" so a unit with >50 active CAPAs can reach closed rows. Test in Task 5.

---

### Task 1: CAPA models and fixtures

**Files:**
- Create: `lib/data/models/capa_summary.dart`
- Create: `lib/data/models/capa_detail.dart`
- Modify: `test/support/fixtures.dart`
- Test: `test/data/models/capa_models_test.dart`

**Interfaces:**
- Produces: `CapaSummary`, `CapaDetail`, `CapaFindingRef`, `CapaAssignment`,
  `CapaRootCause`, `CapaVerification`, `CapaEffectivenessReview`, `CapaDueDateChange`,
  `CapaFieldUpdate`.
- Produces fixtures: `capaSummaryFixture`, `capaDetailFixture`, `capaRootCauseFixture`.
- Adds `'corrective_actions:update'` to `profileFixture.permissions` for editor tests.

- [ ] **Step 1: Write the failing model tests**

`test/data/models/capa_models_test.dart`:

```dart
test('parses a CAPA summary', () {
  final summary = CapaSummary.fromJson({
    'id': 'c1', 'action_no': 'CAPA-2026-0001', 'finding_id': 'f1',
    'title': 'Melengkapi log', 'status': 'implementation',
    'action_type': 'corrective', 'planned_start': '2026-12-12',
    'due_date': '2026-12-20', 'completed_at': null,
    'effectiveness_review_required': false,
  });
  expect(summary.actionNo, 'CAPA-2026-0001');
  expect(summary.status, 'implementation');
  expect(summary.dueDate, DateTime.parse('2026-12-20'));
});

test('parses detail with nested records and actions', () {
  final detail = CapaDetail.fromJson({
    'id': 'c1', 'action_no': 'CAPA-2026-0001', 'finding_id': 'f1',
    'title': 'Melengkapi log', 'status': 'root_cause_analysis',
    'due_date': '2026-12-20',
    'finding': {'id': 'f1', 'finding_no': 'FND-1', 'title': 'Log B3', 'status': 'assigned'},
    'assignment': {'assignee_user_id': 'u1', 'assignee_employee_id': null},
    'root_causes': [{'id': 'r1', 'method': '5 Why',
      'cause_description': 'Tidak ada PIC', 'is_primary': true}],
    'verifications': [{'id': 'v1', 'decision': 'rejected', 'comment': 'Kurang bukti',
      'verifier_user_id': 'u2', 'verified_at': '2026-12-10T00:00:00Z'}],
    'effectiveness_reviews': [],
    'due_date_history': [{'id': 'd1', 'previous_due_date': '2026-12-15',
      'new_due_date': '2026-12-20', 'reason': 'Perpanjangan', 'changed_at': '2026-12-10T00:00:00Z'}],
    'actions': [{'action_code': 'plan', 'name': 'Plan', 'to_state_code': 'action_planned'}],
  });
  expect(detail.finding?.findingNo, 'FND-1');
  expect(detail.assignment?.assigneeUserId, 'u1');
  expect(detail.rootCauses.single.isPrimary, isTrue);
  expect(detail.verifications.single.decision, 'rejected');
  expect(detail.dueDateHistory.single.reason, 'Perpanjangan');
  expect(detail.actions.single.actionCode, 'plan');
  expect(detail.isEditable, isTrue);
});

test('CapaFieldUpdate applies only provided fields', () {
  final detail = capaDetailFixture();
  final updated = CapaFieldUpdate.description('Baru').applyTo(detail);
  expect(updated.description, 'Baru');
  expect(updated.title, detail.title);
  expect(CapaFieldUpdate.description('Baru').toJson(), {'description': 'Baru'});
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/models/capa_models_test.dart -v`
Expected: FAIL — CAPA model files do not exist.

- [ ] **Step 3: Implement the models**

`CapaSummary`: `id`, `actionNo`, `findingId`, `title`, `description` (String?),
`status`, `actionType` (String?), `plannedStart` (DateTime?), `dueDate` (DateTime?),
`completedAt` (DateTime?), `effectivenessReviewRequired` (bool); `fromJson`, `toJson`.

`CapaDetail`: the same scalar fields plus `finding` (`CapaFindingRef?`), `assignment`
(`CapaAssignment?`), `rootCauses`, `verifications`, `effectivenessReviews`,
`dueDateHistory`, `actions` (`List<WorkflowAction>`); `mergeSummary(CapaSummary row)` keeps
the nested records and takes the row scalars; `isEditable` = status in
`open/root_cause_analysis/action_planned/implementation/rejected`; `fromJson`, `toJson`.

`CapaFindingRef`: id, findingNo, title, status.
`CapaAssignment`: assigneeUserId, assigneeEmployeeId.
`CapaRootCause`: id, method (String?), causeDescription, isPrimary, sequenceNo (int?).
`CapaVerification`: id, decision (String?), comment (String?), verifierUserId, verifiedAt.
`CapaEffectivenessReview`: id, isEffective (bool?), comment, reviewerUserId, reviewedAt.
`CapaDueDateChange`: id, previousDueDate, newDueDate, reason, changedAt.
`CapaFieldUpdate`: private fields map; named constructors `title`, `description`,
`actionType`, `plannedStart(DateTime?)`; `toJson`, `isEmpty`, `merge`, `applyTo(CapaDetail)`.
Dates: parse with `DateTime.tryParse`; serialize date-only as `YYYY-MM-DD` for
`planned_start`/`due_date`.

- [ ] **Step 4: Add fixtures and the editor permission**

In `test/support/fixtures.dart`, add `'corrective_actions:update'` to
`profileFixture.permissions`, then add:

```dart
CapaSummary capaSummaryFixture({String id = 'c1', String status = 'open'}) => CapaSummary(
  id: id, actionNo: 'CAPA-2026-0001', findingId: 'f1',
  title: 'Melengkapi log pembuangan limbah B3', description: 'Uraian tindakan',
  status: status, actionType: 'corrective', plannedStart: null,
  dueDate: DateTime.utc(2026, 12, 20), completedAt: null,
  effectivenessReviewRequired: false,
);

CapaRootCause capaRootCauseFixture({bool isPrimary = true}) => CapaRootCause(
  id: 'r1', method: '5 Why', causeDescription: 'Tidak ada PIC pencatatan',
  isPrimary: isPrimary, sequenceNo: null,
);

CapaDetail capaDetailFixture({String status = 'open', bool withRootCause = false, bool withDueDate = true}) =>
    CapaDetail(
      id: 'c1', actionNo: 'CAPA-2026-0001', findingId: 'f1',
      title: 'Melengkapi log pembuangan limbah B3', description: 'Uraian tindakan',
      status: status, actionType: 'corrective', plannedStart: null,
      dueDate: withDueDate ? DateTime.utc(2026, 12, 20) : null, completedAt: null,
      effectivenessReviewRequired: false,
      finding: const CapaFindingRef(id: 'f1', findingNo: 'FND-1',
        title: 'Log B3 belum lengkap', status: 'assigned'),
      assignment: const CapaAssignment(assigneeUserId: 'user-1',
        assigneeEmployeeId: null),
      rootCauses: withRootCause ? [capaRootCauseFixture()] : const [],
      verifications: const [],
      effectivenessReviews: const [],
      dueDateHistory: const [],
      actions: switch (status) {
        'open' => const [WorkflowAction(actionCode: 'analyze', name: 'Analyze',
          toStateCode: 'root_cause_analysis', requiresComment: false, requiresEvidence: false)],
        'root_cause_analysis' => const [WorkflowAction(actionCode: 'plan', name: 'Plan',
          toStateCode: 'action_planned', requiresComment: false, requiresEvidence: false)],
        'action_planned' => const [WorkflowAction(actionCode: 'implement', name: 'Implement',
          toStateCode: 'implementation', requiresComment: false, requiresEvidence: false)],
        'implementation' => const [WorkflowAction(actionCode: 'submit', name: 'Submit',
          toStateCode: 'submitted_for_verification', requiresComment: false, requiresEvidence: true)],
        _ => const [],
      },
    );
```

- [ ] **Step 5: Run the tests and make sure they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/models/capa_models_test.dart -v`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/data/models/capa_summary.dart lib/data/models/capa_detail.dart test/support/fixtures.dart test/data/models/capa_models_test.dart
git commit -m "feat: add CAPA models and fixtures"
```

---

### Task 2: CAPA API, cache, repository, and providers

**Files:**
- Create: `lib/data/api/capa_api.dart`
- Create: `lib/data/cache/capa_cache.dart`
- Create: `lib/data/repositories/capa_repository.dart`
- Modify: `lib/app/data_providers.dart`
- Test: `test/data/api/capa_api_test.dart`
- Test: `test/data/repositories/capa_repository_test.dart`
- Test: `test/support/fakes.dart` (`FakeCapaApi`, `FakeCapaEvidenceApi`)

**Interfaces:**
- Consumes: models from Task 1; `PageResult`, `Attachment`, `Dio`, `LocalStore`, `mapDioFailure`.
- Produces: `CapaApi`, `HttpCapaApi`, `CapaEvidenceApi`, `HttpCapaEvidenceApi`, `CapaCache`,
  `CapaRepository`.
- Produces providers: `capaApiProvider`, `capaEvidenceApiProvider`, `capaCacheProvider`,
  `capaRepositoryProvider`, `employeesProvider` (alias of the existing employee lookup).

- [ ] **Step 1: Write the failing API tests**

`test/data/api/capa_api_test.dart`:

```dart
test('lists CAPAs and parses a summary', () async {
  final adapter = FakeAdapter()
    ..respond = ResponseBody.fromString(
      '{"items":[{"id":"c1","action_no":"CAPA-1","finding_id":"f1","title":"Log","status":"open"}],"page":1,"page_size":50,"total":1}',
      200, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});
  final api = HttpCapaApi(Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter);

  final page = await api.list();
  expect(page.items.single.actionNo, 'CAPA-1');
  expect(adapter.lastRequest!.path, '/corrective-actions');
});

test('patches plan fields and posts owner transitions', () async {
  final adapter = FakeAdapter()
    ..respondFactory = () => ResponseBody.fromString(
      '{"id":"c1","action_no":"CAPA-1","finding_id":"f1","title":"Baru","status":"open"}',
      200, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});
  final api = HttpCapaApi(Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter);

  final row = await api.updateFields('c1', {'title': 'Baru'});
  expect(row.title, 'Baru');
  expect(adapter.lastRequest!.method, 'PATCH');
  await api.transition('c1', 'analyze');
  expect(adapter.lastRequest!.path, '/corrective-actions/c1/transitions/analyze');
});

test('adds a root cause, changes the due date, and uses CAPA evidence paths', () async {
  final adapter = FakeAdapter()
    ..respondFactory = () => ResponseBody.fromString(
      '{"id":"r1","cause_description":"Tidak ada PIC","is_primary":true}',
      200, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});
  final api = HttpCapaApi(Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter);

  final root = await api.addRootCause('c1', {'cause_description': 'Tidak ada PIC', 'is_primary': true});
  expect(root.isPrimary, isTrue);
  expect(adapter.lastRequest!.path, '/corrective-actions/c1/root-causes');

  final due = FakeAdapter()
    ..respond = ResponseBody.fromString(
      '{"id":"c1","action_no":"CAPA-1","finding_id":"f1","title":"Log","status":"open","due_date":"2026-12-20"}',
      200, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});
  final dueApi = HttpCapaApi(Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = due);
  await dueApi.changeDueDate('c1', DateTime.utc(2026, 12, 20), 'Perpanjangan');
  expect(due.lastRequest!.path, '/corrective-actions/c1/due-date');
  expect(due.lastRequest!.data, {'due_date': '2026-12-20', 'reason': 'Perpanjangan'});
});

test('uploads CAPA evidence with headers and role', () async {
  final file = File('${Directory.systemTemp.path}/capa.jpg')..writeAsBytesSync([1, 2, 3]);
  final adapter = FakeAdapter()..respond = ResponseBody.fromString(
    '{"attachment_id":"a1","file_name":"p.jpg","content_type":"image/jpeg","size_bytes":3,"created_at":"2026-12-12T00:00:00Z"}',
    200, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});
  final api = HttpCapaEvidenceApi(Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter);

  await api.upload('c1', file, idempotencyKey: 'k1', fileName: 'p.jpg',
    contentType: 'image/jpeg', role: 'before');

  expect(adapter.lastRequest!.path, '/corrective-actions/c1/evidence');
  expect(adapter.lastRequest!.queryParameters['evidence_role'], 'before');
  expect(adapter.lastRequest!.headers['idempotency-key'], 'k1');
  expect(adapter.lastRequest!.headers['x-file-name'], 'p.jpg');
});
```

- [ ] **Step 2: Run the API tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/api/capa_api_test.dart -v`
Expected: FAIL — files do not exist.

- [ ] **Step 3: Implement the API**

`CapaApi`:
```dart
Future<PageResult<CapaSummary>> list({int page = 1, int pageSize = 50, String? status});
Future<CapaDetail> detail(String id);
Future<CapaSummary> updateFields(String id, Map<String, dynamic> payload);
Future<CapaRootCause> addRootCause(String id, Map<String, dynamic> payload);
Future<void> deleteRootCause(String id, String rootCauseId);
Future<CapaSummary> changeDueDate(String id, DateTime dueDate, String reason);
Future<CapaSummary> transition(String id, String action);
```
`CapaEvidenceApi`: `list(String capaId)`, `upload(...)`, `download(String attachmentId)`.

`HttpCapaApi` paths from Global Constraints; `changeDueDate` sends
`{'due_date': _dateOnly(dueDate), 'reason': reason}`; `transition` POSTs `{}`; list/detail
parse like P3. `HttpCapaEvidenceApi` uses `/corrective-actions/:id/evidence` and
`/attachments/:id/download`.

- [ ] **Step 4: Write the failing cache/repository tests**

`test/data/repositories/capa_repository_test.dart`:

```dart
test('caches list and detail, and updates plan fields locally', () async {
  final cache = CapaCache(LocalStore(dir));
  final api = FakeCapaApi()
    ..firstPage = PageResult(items: [capaSummaryFixture()], page: 1, pageSize: 50, total: 1)
    ..detailResult = capaDetailFixture();
  final repository = CapaRepository(api, cache);

  final page = await repository.fetchFirstPage();
  expect(page.items.single.id, 'c1');
  expect((await repository.cachedList())!.total, 1);

  final detail = await repository.refreshDetail('c1');
  expect(detail.id, 'c1');
  expect((await repository.cachedDetail('c1'))!.id, 'c1');

  final updated = await repository.updateLocalFields(
    'c1',
    CapaFieldUpdate.description('Baru'),
  );
  expect(updated.description, 'Baru');
  expect((await cache.loadDetail('c1'))!.description, 'Baru');
});

test('merges a PATCH row into the cached detail without losing nested records', () async {
  final cache = CapaCache(LocalStore(dir));
  await cache.saveDetail(capaDetailFixture(withRootCause: true));
  final api = FakeCapaApi()
    ..updateResult = capaSummaryFixture(status: 'root_cause_analysis');
  final repository = CapaRepository(api, cache);

  final row = await repository.updateFields('c1', {'title': 'Baru'});
  final merged = (await cache.loadDetail('c1'))!.mergeSummary(row);

  expect(merged.title, 'Baru');
  expect(merged.rootCauses, isNotEmpty);
  expect(merged.finding?.findingNo, 'FND-1');
});
```

- [ ] **Step 5: Run the repository tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/repositories/capa_repository_test.dart -v`
Expected: FAIL — cache/repository do not exist.

- [ ] **Step 6: Implement the cache and repository**

`CapaCache`: `capa/list.json`, `capa/capas/<id>.json`; `saveList`/`loadList` (append +
dedupe by id), `saveDetail`/`loadDetail`.

`CapaRepository`:
- Constructor: `CapaRepository(this._api, this._cache, {CapaEvidenceApi? evidenceApi})`.
- `cachedList`, `fetchFirstPage()` (save append false), `fetchNextPage(page)` (append true).
- `cachedDetail`, `refreshDetail`, `cacheDetail`.
- `updateFields(id, payload)` calls the API and merges the returned row into the cached
  detail (if cached) before returning the row.
- `updateLocalFields(id, update)` loads cached detail, applies, saves, returns.
- `addRootCause`, `deleteRootCause`, `changeDueDate`, `transition` via `mapDioFailure`.
- `evidenceList(id)` calls the optional `CapaEvidenceApi.list` (returns empty when no
  evidence API is wired; production always wires it).

- [ ] **Step 7: Add fakes and providers**

`FakeCapaApi` mirrors `FakeP3Api`: firstPage/nextPage, detailResult, updateResult,
transitionResult, rootCauseResult, assessment errors (`error`, `detailError`, `updateError`,
`rootCauseError`, `dueDateError`, `transitionError`), counters (`listCalls`, `detailCalls`,
`updateCalls`, `rootCauseCalls`, `dueDateCalls`, `transitionCalls`), lastUpdate/lastTransition.
`FakeCapaEvidenceApi` mirrors the P3 evidence fake.

In `lib/app/data_providers.dart`:
```dart
final capaApiProvider = Provider<CapaApi>((ref) => HttpCapaApi(ref.watch(apiClientProvider).dio));
final capaEvidenceApiProvider = Provider<CapaEvidenceApi>(
  (ref) => HttpCapaEvidenceApi(ref.watch(apiClientProvider).dio),
);
final capaCacheProvider = Provider<CapaCache?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  return CapaCache(ref.watch(userStorageProvider).forUser(userId));
});
final capaRepositoryProvider = Provider<CapaRepository?>((ref) {
  final cache = ref.watch(capaCacheProvider);
  if (cache == null) return null;
  return CapaRepository(
    ref.watch(capaApiProvider),
    cache,
    evidenceApi: ref.watch(capaEvidenceApiProvider),
  );
});
final employeesProvider = p3EmployeesProvider; // existing generic employee lookup
```
Add the imports. Wire `syncEngineProvider` in Task 4.

- [ ] **Step 8: Run all Task 2 tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/api/capa_api_test.dart test/data/repositories/capa_repository_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 9: Commit**

```bash
git add lib/data/api/capa_api.dart lib/data/cache/capa_cache.dart lib/data/repositories/capa_repository.dart lib/app/data_providers.dart test/data/api/capa_api_test.dart test/data/repositories/capa_repository_test.dart test/support/fakes.dart
git commit -m "feat: add CAPA API, cache, repository, and providers"
```

---

### Task 3: Extend the outbox for CAPA fields

**Files:**
- Modify: `lib/data/outbox/outbox_operation.dart`
- Modify: `lib/data/outbox/outbox_queue.dart`
- Modify: `lib/data/outbox/sync_engine.dart` (compile-safe `capaField` cases)
- Modify: `lib/features/sync/sync_sheet.dart` (CAPA label)
- Test: `test/data/outbox/capa_outbox_test.dart`

**Interfaces:**
- Produces: `OutboxModule.capa`, `OutboxKind.capaField`,
  `OutboxQueue.enqueueCapaField(String capaId, Map<String, dynamic> payload)`.

- [ ] **Step 1: Write the failing outbox tests**

`test/data/outbox/capa_outbox_test.dart`:

```dart
test('enqueues a CAPA field with module capa', () async {
  await queue.enqueueCapaField('c1', {'description': 'Baru'});
  final op = queue.operations.single;
  expect(op.module, OutboxModule.capa);
  expect(op.kind, OutboxKind.capaField);
  expect(op.executionId, 'c1');
  expect(op.entityId, 'c1');
  expect(op.payload, {'description': 'Baru'});
});

test('coalesces plan edits and clears a failed flag', () async {
  await queue.enqueueCapaField('c1', {'description': 'A'});
  await queue.markFailed(queue.operations.single.id, 'boom');
  await queue.enqueueCapaField('c1', {'title': 'B'});

  final op = queue.operations.single;
  expect(op.payload, {'description': 'A', 'title': 'B'});
  expect(op.failed, isFalse);
  expect(op.lastError, isNull);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/outbox/capa_outbox_test.dart -v`
Expected: FAIL — `capa`/`capaField` do not exist.

- [ ] **Step 3: Implement**

- `enum OutboxModule { audit, fiveS, p3, capa }`
- `enum OutboxKind { respond, evidence, finding, fiveSItem, p3Item, capaField }`
- `enqueueCapaField`: copy `enqueueP3Item`, matching `kind == OutboxKind.capaField &&
  entityId == capaId`; `module: OutboxModule.capa`; `executionId`/`entityId` = capaId.
- Add `case OutboxKind.capaField: continue;` to the audit/5S/P3 flush switches (their module
  filters make it unreachable), and `OutboxKind.capaField => 'Tindak lanjut CAPA'` to
  `sync_sheet.dart`.

- [ ] **Step 4: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/outbox/capa_outbox_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 5: Commit**

```bash
git add lib/data/outbox/outbox_operation.dart lib/data/outbox/outbox_queue.dart lib/data/outbox/sync_engine.dart lib/features/sync/sync_sheet.dart test/data/outbox/capa_outbox_test.dart
git commit -m "feat: add CAPA field outbox operation"
```

---

### Task 4: CAPA sync pass and pending state

**Files:**
- Modify: `lib/data/outbox/sync_engine.dart`
- Modify: `lib/features/sync/sync_controller.dart`
- Modify: `lib/app/data_providers.dart` (`syncEngineProvider`)
- Test: `test/data/outbox/capa_sync_test.dart`
- Test: `test/features/sync/sync_controller_test.dart`

**Interfaces:**
- Produces: `SyncOutcome.changedCapaIds`; `SyncState.pendingCapaIds`; `_flushCapa`.

- [ ] **Step 1: Write the failing sync tests**

`test/data/outbox/capa_sync_test.dart`:

```dart
test('merges the CAPA PATCH row into the cached detail', () async {
  final api = FakeCapaApi()
    ..updateResult = capaSummaryFixture(status: 'root_cause_analysis');
  final engine = SyncEngine(
    queue: queue, executionApi: FakeAuditExecutionApi(), cache: cache,
    capaApi: api, capaEvidenceApi: FakeCapaEvidenceApi(), capaCache: capaCache,
  );
  await capaCache.saveDetail(capaDetailFixture(withRootCause: true));
  await queue.enqueueCapaField('c1', {'title': 'Baru'});

  final outcome = await engine.flush();

  expect(outcome.status, SyncStatus.done);
  expect(outcome.changedCapaIds, contains('c1'));
  final detail = (await capaCache.loadDetail('c1'))!;
  expect(detail.title, 'Baru');
  expect(detail.status, 'root_cause_analysis');
  expect(detail.rootCauses, isNotEmpty);
  expect(detail.finding?.findingNo, 'FND-1');
});

test('uploads CAPA evidence and deletes the local file', () async {
  final evidence = FakeCapaEvidenceApi();
  final engine = SyncEngine(
    queue: queue, executionApi: FakeAuditExecutionApi(), cache: cache,
    mediaStorage: MediaStorage(dir), capaApi: FakeCapaApi(),
    capaEvidenceApi: evidence, capaCache: capaCache,
  );
  await capaCache.saveDetail(capaDetailFixture());
  await queue.enqueueEvidence('c1', 'c1', mediaPath: photo.path,
    fileName: 'p.jpg', contentType: 'image/jpeg', idempotencyKey: 'k1',
    module: OutboxModule.capa, evidenceRole: 'before');

  final outcome = await engine.flush();

  expect(outcome.status, SyncStatus.done);
  expect(evidence.roles, ['before']);
  expect(File(photo.path).existsSync(), isFalse);
});

test('a failed CAPA operation does not block an audit operation', () async {
  final auditApi = FakeAuditExecutionApi()
    ..respondResult = const AuditResponse(id: 'r1', response: 'comply', remarks: null, respondedAt: null);
  final capaApi = FakeCapaApi()
    ..updateError = const AppFailure(message: 'frozen', statusCode: 409);
  final engine = SyncEngine(
    queue: queue, executionApi: auditApi, cache: cache,
    capaApi: capaApi, capaEvidenceApi: FakeCapaEvidenceApi(), capaCache: capaCache,
  );
  await cache.saveExecution(executionFixture());
  await capaCache.saveDetail(capaDetailFixture());
  await queue.enqueueCapaField('c1', {'title': 'Baru'});
  await queue.enqueueRespond('e1', 'i1', 'comply', null);

  final outcome = await engine.flush();

  expect(outcome.status, SyncStatus.failed);
  expect(auditApi.respondCalls, 1);
  expect(queue.operations.where((o) => o.module == OutboxModule.audit), isEmpty);
  expect(queue.operations.where((o) => o.kind == OutboxKind.capaField).single.failed, isTrue);
  expect(queue.operations.where((o) => o.kind == OutboxKind.capaField).single.lastError,
    contains('frozen'));
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/outbox/capa_sync_test.dart -v`
Expected: FAIL — `SyncEngine` has no CAPA fields.

- [ ] **Step 3: Implement**

- Add `changedCapaIds` to `SyncOutcome` and `_merge`.
- `SyncEngine` fields: `capaApi`, `capaEvidenceApi`, `capaCache`; `flush` calls `_flushCapa`
  and merges.
- `_flushCapa` copies `_flushP3`:
  - `capaField`: `capaApi.updateFields(operation.entityId, operation.payload)`; load cached
    detail; save `detail.mergeSummary(row)`; add the id to `changedCapaIds`.
  - `evidence`: upload via `capaEvidenceApi`, delete the media, add the id.
  - other kinds: mark failed "Operasi CAPA tidak dikenal."
- Wire `capaApi`, `capaEvidenceApi`, `capaCache` in `syncEngineProvider`.
- `SyncState.pendingCapaIds` from `_itemIds(queue, OutboxKind.capaField)` in build/syncNow/_load.
- Do not add the detail-controller invalidation yet; Task 6 wires it.

- [ ] **Step 4: Extend the sync controller tests**

In `test/features/sync/sync_controller_test.dart`, add `capaApiProvider`,
`capaEvidenceApiProvider`, `capaCacheProvider`, `capaRepositoryProvider` overrides to
`containerWith` (FakeCapaApi/FakeCapaEvidenceApi/CapaCache) and a test:

```dart
test('publishes pending CAPA ids', () async {
  final engine = _BlockingEngine(queue: queue, executionApi: FakeAuditExecutionApi(), cache: cache);
  final container = containerWith(engine);
  await queue.enqueueCapaField('c1', {'title': 'Baru'});

  final flush = container.read(syncControllerProvider.notifier).syncNow();
  await Future<void>.delayed(Duration.zero);

  expect(container.read(syncControllerProvider).pendingCapaIds, {'c1'});
  engine.completer.complete();
  await flush;
});
```

- [ ] **Step 5: Run the sync tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/outbox/capa_sync_test.dart test/features/sync/sync_controller_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 6: Commit**

```bash
git add lib/data/outbox/sync_engine.dart lib/features/sync/sync_controller.dart lib/app/data_providers.dart test/data/outbox/capa_sync_test.dart test/features/sync/sync_controller_test.dart
git commit -m "feat: add CAPA sync pass and pending state"
```

---

### Task 5: Hub, routes, and CAPA list

**Files:**
- Modify: `lib/features/home/home_screen.dart`
- Modify: `lib/app/router.dart`
- Create: `lib/features/capa/capa_list_controller.dart`
- Create: `lib/features/capa/capa_list_screen.dart`
- Create: `lib/features/capa/widgets/capa_card.dart`
- Test: `test/features/capa/capa_list_controller_test.dart`
- Test: `test/features/capa/capa_list_screen_test.dart`

**Interfaces:**
- Produces: `CapaListState`, `CapaListController`, `capaListControllerProvider`,
  `filterCapaActive`, `filterCapaVerification`, `filterCapaDone`, `CapaListScreen`,
  `CapaCard`.

- [ ] **Step 1: Write the failing list controller tests**

`test/features/capa/capa_list_controller_test.dart`:

```dart
test('groups CAPA statuses into tabs', () {
  expect(filterCapaActive([capaSummaryFixture(status: 'open')]), hasLength(1));
  expect(filterCapaActive([capaSummaryFixture(status: 'rejected')]), hasLength(1));
  expect(filterCapaVerification([capaSummaryFixture(status: 'submitted_for_verification')]), hasLength(1));
  expect(filterCapaVerification([capaSummaryFixture(status: 'verification')]), hasLength(1));
  expect(filterCapaDone([capaSummaryFixture(status: 'closed')]), hasLength(1));
  expect(filterCapaDone([capaSummaryFixture(status: 'cancelled')]), hasLength(1));
  expect(filterCapaDone([capaSummaryFixture(status: 'open')]), isEmpty);
});

test('uses the cache first and refreshes', () async {
  final cache = CapaCache(LocalStore(dir));
  await cache.saveList(PageResult(items: [capaSummaryFixture(status: 'open')],
    page: 1, pageSize: 50, total: 1), append: false);
  final api = FakeCapaApi()
    ..firstPage = PageResult(items: [capaSummaryFixture(status: 'closed')],
      page: 1, pageSize: 50, total: 1);
  final container = ProviderContainer(overrides: [
    capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
  ]);
  addTearDown(container.dispose);

  final state = await container.read(capaListControllerProvider.future);
  expect(state.items.single.status, 'open');
  await container.read(capaListControllerProvider.notifier).refresh();
  expect(container.read(capaListControllerProvider).value!.items.single.status, 'closed');
});

test('loads page 2 and appends distinct rows', () async {
  final cache = CapaCache(LocalStore(dir));
  final api = FakeCapaApi()
    ..firstPage = PageResult(items: [capaSummaryFixture()], page: 1, pageSize: 50, total: 2)
    ..nextPage = PageResult(items: [capaSummaryFixture(id: 'c2')], page: 2, pageSize: 50, total: 2);
  final container = ProviderContainer(overrides: [
    capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
  ]);
  addTearDown(container.dispose);

  await container.read(capaListControllerProvider.future);
  await container.read(capaListControllerProvider.notifier).loadMore();
  expect(container.read(capaListControllerProvider).value!.items, hasLength(2));
});
```

`capaSummaryFixture` needs an `id` parameter (same change pattern as P3).

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/capa/capa_list_controller_test.dart -v`
Expected: FAIL — controller does not exist.

- [ ] **Step 3: Implement the list controller**

Copy `P3ListController`; no user id needed (`p3RepositoryProvider` replaced by
`capaRepositoryProvider`). Filters:
```dart
const _activeStatuses = {'open', 'root_cause_analysis', 'action_planned', 'implementation', 'rejected'};
const _verificationStatuses = {'submitted_for_verification', 'verification'};
const _doneStatuses = {'closed', 'cancelled'};
```
Cache first, refresh, loadMore with dedupe.

- [ ] **Step 4: Implement the list screen and card**

- AppBar "CAPA" + profile; tabs "Aktif", "Verifikasi", "Selesai".
- `AsyncView`, `SyncBanner`, offline banner, refresh error banner, RefreshIndicator,
  empty state with `if (hasMore) TextButton('Muat lebih banyak')`.
- `CapaCard`: action no, title, due date (`formatDate`), `StatusBadge`; tap opens
  `/capa/:id`. On return refresh the list.
- Load more button in both list and empty states.

- [ ] **Step 5: Enable the hub card and add the route**

Home CAPA card: `enabled: true`, remove `badge`, description "Tindak lanjut temuan",
`onTap: () => context.push('/capa')`. Add `/capa` to `router.dart`.

- [ ] **Step 6: Add a list screen widget test**

`test/features/capa/capa_list_screen_test.dart`: fake list controller with one open CAPA;
assert tabs and action no; and an empty paged fake + tap "Muat lebih banyak" calls loadMore.
Use a local fake controller like the P3 list screen test.

- [ ] **Step 7: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/capa/capa_list_controller_test.dart test/features/capa/capa_list_screen_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 8: Commit**

```bash
git add lib/features/home/home_screen.dart lib/app/router.dart lib/features/capa/capa_list_controller.dart lib/features/capa/capa_list_screen.dart lib/features/capa/widgets/capa_card.dart test/features/capa/capa_list_controller_test.dart test/features/capa/capa_list_screen_test.dart
git commit -m "feat: add CAPA hub and list"
```

---

### Task 6: CAPA detail, owner gate, and plan editing

**Files:**
- Create: `lib/features/capa/capa_detail_controller.dart`
- Create: `lib/features/capa/capa_detail_screen.dart`
- Create: `lib/features/capa/widgets/capa_plan_form.dart`
- Modify: `lib/features/sync/sync_controller.dart` (CAPA invalidation + discard)
- Modify: `lib/app/router.dart`
- Test: `test/features/capa/capa_detail_controller_test.dart`
- Test: `test/features/capa/capa_plan_form_test.dart`

**Interfaces:**
- Produces: `CapaDetailState`, `CapaDetailController`, `capaDetailControllerProvider`,
  `capaPendingCount(OutboxQueue?, String)`, `capaCanUpdate(SessionState)`.
- Wires: `SyncController.syncNow` invalidates `capaDetailControllerProvider` for
  `changedCapaIds`; discard handles `OutboxModule.capa`.

- [ ] **Step 1: Write the failing controller tests**

`test/features/capa/capa_detail_controller_test.dart`:

```dart
test('saveField updates visible state, queues, and caches', () async {
  final cache = CapaCache(LocalStore(dir));
  await cache.saveDetail(capaDetailFixture());
  final queue = OutboxQueue(OutboxStore(LocalStore(dir)));
  final container = ProviderContainer(overrides: [
    capaRepositoryProvider.overrideWithValue(CapaRepository(FakeCapaApi(), cache)),
    outboxQueueProvider.overrideWithValue(queue),
    syncControllerProvider.overrideWith(FakeSyncController.new),
  ]);
  addTearDown(container.dispose);
  await container.read(capaDetailControllerProvider('c1').future);

  await container.read(capaDetailControllerProvider('c1').notifier)
      .saveField(CapaFieldUpdate.description('Baru'));

  final state = container.read(capaDetailControllerProvider('c1')).value!;
  expect(state.detail.description, 'Baru');
  final op = queue.operations.single;
  expect(op.module, OutboxModule.capa);
  expect(op.payload, {'description': 'Baru'});
  expect((await cache.loadDetail('c1'))!.description, 'Baru');
});

test('refresh skips while a CAPA edit is pending', () async {
  final cache = CapaCache(LocalStore(dir));
  await cache.saveDetail(capaDetailFixture());
  final queue = OutboxQueue(OutboxStore(LocalStore(dir)));
  await queue.enqueueCapaField('c1', {'description': 'Baru'});
  final api = FakeCapaApi()..detailResult = capaDetailFixture();
  final container = ProviderContainer(overrides: [
    capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
    outboxQueueProvider.overrideWithValue(queue),
    syncControllerProvider.overrideWith(FakeSyncController.new),
  ]);
  addTearDown(container.dispose);
  await container.read(capaDetailControllerProvider('c1').future);

  await container.read(capaDetailControllerProvider('c1').notifier).refresh();

  expect(api.detailCalls, 0);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/capa/capa_detail_controller_test.dart -v`
Expected: FAIL — controller does not exist.

- [ ] **Step 3: Implement the controller and gate helper**

`CapaDetailState`: `detail`, `refreshError`, `actionError`, `actionRefreshError`,
`transitioning`, `actionUnknown`.

`CapaDetailController`:
- `build`: cached detail first, else `refreshDetail`.
- `refresh`: load queue; return early while `capaPendingCount > 0` and a state exists; fetch;
  keep cached + error on failure.
- `saveField(CapaFieldUpdate update)`: update state optimistically; enqueue
  `enqueueCapaField`; `repository.updateLocalFields`; on failure restore previous detail +
  `actionError` "Gagal menyimpan perubahan lokal."; then `unawaited(syncNow())`.
- `pendingCount()` via `capaPendingCount`.
- `capaCanUpdate(SessionState session)` returns true only for `SessionAuthenticated` whose
  `profile.permissions` contains `corrective_actions:update`.

`capaPendingCount` mirrors `p3PendingCount` with `OutboxModule.capa`.

- [ ] **Step 4: Wire CAPA invalidation and discard**

In `sync_controller.dart`:
- import the CAPA detail controller.
- after the P3 invalidation loop: `for (final capaId in outcome.changedCapaIds)
  ref.invalidate(capaDetailControllerProvider(capaId));`
- discard: add a `OutboxModule.capa` branch like P3: delete pending evidence media, discard
  the op, refetch the detail, invalidate the controller, sync, and surface a refetch failure
  ("Perubahan dibuang, tetapi data CAPA gagal dimuat ulang.").
Add a discard regression test mirroring the P3 one.

- [ ] **Step 5: Implement the plan form**

`CapaPlanForm`:
- Fields: title (required), description, action type, planned start (date picker).
- `editable` bool; save after 500 ms debounce and on blur; `onChanged(CapaFieldUpdate)`.
- Title empty: show "Judul wajib diisi." and don't emit; a valid title emits.
- Planned start uses `showDatePicker`; display `formatDate`.
- Does not manage the outbox; the detail controller does.

- [ ] **Step 6: Implement the detail screen (read-only + plan)**

`CapaDetailScreen`:
- AppBar with action no; `AsyncView`, `SyncBanner`.
- Header card: title, status, action no.
- Finding card: finding no/title/status (read-only).
- Owner card: assignee name (usersProvider/employeesProvider), due date, effectiveness review
  requirement. Due-date action is added in Task 7.
- Plan card: `CapaPlanForm` with `editable = detail.isEditable && canUpdate`; onChanged →
  controller.saveField.
- Verification/effectiveness read-only list (decisions/comments) when present.
- Bottom bar placeholder showing the status label and pending count message; Task 9 replaces
  it with actions.
- Show `refreshError`/`actionError` inline.
- Init: refresh then syncNow.

Add `/capa/:id` route and import.

- [ ] **Step 7: Write the plan form / permission widget tests**

`test/features/capa/capa_plan_form_test.dart`:
- typing description saves after 600 ms with `{'description': 'Baru'}`;
- empty title shows "Judul wajib diisi." and emits nothing;
- `editable: false` disables fields.

Add a screen test (or extend the plan form test with a `CapaDetailScreen` fake controller)
that the plan card is absent/disabled when `capaCanUpdate` is false and present when true.

- [ ] **Step 8: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/capa/capa_detail_controller_test.dart test/features/capa/capa_plan_form_test.dart test/features/sync/sync_controller_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 9: Commit**

```bash
git add lib/features/capa/capa_detail_controller.dart lib/features/capa/capa_detail_screen.dart lib/features/capa/widgets/capa_plan_form.dart lib/features/sync/sync_controller.dart lib/app/router.dart test/features/capa/capa_detail_controller_test.dart test/features/capa/capa_plan_form_test.dart test/features/sync/sync_controller_test.dart
git commit -m "feat: add CAPA detail and plan editing"
```

---

### Task 7: Root causes and due-date changes

**Files:**
- Create: `lib/features/capa/widgets/capa_root_causes_card.dart`
- Create: `lib/features/capa/widgets/capa_due_date_dialog.dart`
- Modify: `lib/features/capa/capa_detail_controller.dart`
- Modify: `lib/features/capa/capa_detail_screen.dart`
- Test: `test/features/capa/capa_root_cause_test.dart`
- Test: `test/features/capa/capa_due_date_test.dart`

**Interfaces:**
- Produces: `CapaDetailController.addRootCause`, `deleteRootCause`, `changeDueDate`;
  `CapaRootCausesCard`; `CapaDueDateDialog`.

- [ ] **Step 1: Write the failing controller tests**

`test/features/capa/capa_root_cause_test.dart`:

```dart
test('addRootCause calls the API and refreshes the detail', () async {
  final cache = CapaCache(LocalStore(dir));
  await cache.saveDetail(capaDetailFixture());
  final api = FakeCapaApi()
    ..detailResult = capaDetailFixture(withRootCause: true)
    ..rootCauseResult = capaRootCauseFixture();
  final container = ProviderContainer(overrides: [
    capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
    outboxQueueProvider.overrideWithValue(OutboxQueue(OutboxStore(LocalStore(dir)))),
  ]);
  addTearDown(container.dispose);
  await container.read(capaDetailControllerProvider('c1').future);

  final ok = await container.read(capaDetailControllerProvider('c1').notifier)
      .addRootCause('Tidak ada PIC', method: '5 Why', isPrimary: true);

  expect(ok, isTrue);
  expect(api.rootCauseCalls, 1);
  expect(container.read(capaDetailControllerProvider('c1')).value!.detail.rootCauses, isNotEmpty);
});
```

`test/features/capa/capa_due_date_test.dart`: controller `changeDueDate` calls the API and
refreshes; a failure sets `actionError` with the message.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/capa/capa_root_cause_test.dart test/features/capa/capa_due_date_test.dart -v`
Expected: FAIL — methods do not exist.

- [ ] **Step 3: Implement the controller methods**

- `addRootCause(String description, {String? method, bool isPrimary = false})`: call
  `repository.addRootCause`; on success `await refresh()` and return true; on `AppFailure`
  set `actionError`, return false. Root-cause CRUD is online-only; the UI handles offline.
- `deleteRootCause(String rootCauseId)`: call repository, refresh; errors.
- `changeDueDate(DateTime date, String reason)`: call repository, refresh; errors.
- No outbox for these.

- [ ] **Step 4: Implement the root cause card and due date dialog**

`CapaRootCausesCard`:
- List rows: cause description, method, "Utama" tag when `isPrimary`; delete button (48dp)
  for editable rows; add button.
- Add dialog: `cause_description` required, `method` optional, "Penyebab utama" checkbox;
  on submit calls `onAdd`.
- Delete confirmation.
- `enabled` = detail.isEditable && canUpdate && online; show "Butuh koneksi untuk mengubah
  akar masalah." when offline.

`CapaDueDateDialog`:
- Date picker + reason field; both required; on submit calls `onChange(date, reason)`.
- Show history rows when present (previous → new · reason · changedAt).
- Online-only; the button is disabled with a message when offline.

- [ ] **Step 5: Wire the sections into the screen**

Owner card gets "Ubah jatuh tempo" (online/editable) and the due-date history. Root causes
card between plan and evidence. `canUpdate` gate applies.

- [ ] **Step 6: Add widget tests**

- Root cause dialog: empty description shows an error; a valid submit calls `onAdd` with the
  values; delete shows a confirmation.
- Due date dialog: empty reason blocks; a valid date/reason calls `onChange`.
- Offline: buttons disabled with the message (use `connectivityOnlineProvider` override).

- [ ] **Step 7: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/capa/capa_root_cause_test.dart test/features/capa/capa_due_date_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 8: Commit**

```bash
git add lib/features/capa/widgets/capa_root_causes_card.dart lib/features/capa/widgets/capa_due_date_dialog.dart lib/features/capa/capa_detail_controller.dart lib/features/capa/capa_detail_screen.dart test/features/capa/capa_root_cause_test.dart test/features/capa/capa_due_date_test.dart
git commit -m "feat: add CAPA root causes and due-date changes"
```

---

### Task 8: CAPA photo evidence

**Files:**
- Create: `lib/data/repositories/capa_evidence_repository.dart`
- Create: `lib/features/capa/widgets/capa_evidence_strip.dart`
- Modify: `lib/app/data_providers.dart` (`capaEvidenceRepositoryProvider`)
- Modify: `lib/features/capa/capa_detail_screen.dart` (wire the strip)
- Modify: `lib/features/sync/sync_controller.dart` (scoped CAPA evidence invalidation)
- Test: `test/data/repositories/capa_evidence_repository_test.dart`
- Test: `test/features/capa/capa_evidence_strip_test.dart`

**Interfaces:**
- Produces: `CapaEvidenceRepository`, `capaEvidenceRepositoryProvider`,
  `capaEvidenceListProvider`, `capaEvidenceAttachmentBytesProvider`, `CapaEvidenceStrip`.

- [ ] **Step 1: Write the failing repository test**

Copy the P3 evidence repository test, with `CapaEvidenceRepository`, path prefix `capa`, module
`capa`, and `/corrective-actions/:id/evidence`; assert the queued op module/kind/role/key and
`list`/`download` calls.

- [ ] **Step 2: Run it to verify it fails**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/repositories/capa_evidence_repository_test.dart -v`
Expected: FAIL — repository does not exist.

- [ ] **Step 3: Implement the repository and provider**

Copy `P3EvidenceRepository`: `pickAndQueue(capaId, role, source)` uses
`media.save(source, itemId: capaId, prefix: 'capa')` and
`queue.enqueueEvidence(capaId, capaId, module: OutboxModule.capa, ...)`; `list`, `download`.
Add `capaEvidenceRepositoryProvider` in data_providers.

- [ ] **Step 4: Implement the evidence strip**

Copy `p3_evidence_strip.dart`; providers:
```dart
final capaEvidenceListProvider =
    FutureProvider.autoDispose.family<List<Attachment>, String>((ref, capaId) async {
  final repository = ref.watch(capaEvidenceRepositoryProvider);
  if (repository == null) return const [];
  return repository.list(capaId);
});
final capaEvidenceAttachmentBytesProvider =
    FutureProvider.autoDispose.family<Uint8List, String>((ref, attachmentId) async { ... });
```
Use roles before/after/evidence, pending thumbnails, 48dp delete, camera/gallery; enabled =
detail editable && canUpdate.

- [ ] **Step 5: Wire the strip into the detail screen**

Add an "Bukti implementasi" card with `CapaEvidenceStrip(capaId: detail.id, enabled: ...)`.

- [ ] **Step 6: Scope evidence invalidation**

In `SyncController.syncNow`, capture CAPA evidence ids:
```dart
final capaEvidenceIds = queue.operations
    .where((o) => o.module == OutboxModule.capa && o.kind == OutboxKind.evidence)
    .map((o) => o.entityId)
    .toSet();
```
After the flush, invalidate `capaEvidenceListProvider(id)` for ids with no remaining CAPA
evidence op. Import the strip provider. Add a sync-controller test mirroring the P3 evidence
test (fake `FakeCapaEvidenceApi.listCalls` increments after a flush).

- [ ] **Step 7: Write the strip widget test**

Override `capaEvidenceListProvider` empty + a fake queue; expect role chips, "Belum ada foto.",
and "0". Add a test with one fake attachment count if the count parameter exists (CAPA has no
cached count; the count is pending + server).

- [ ] **Step 8: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/repositories/capa_evidence_repository_test.dart test/features/capa/capa_evidence_strip_test.dart test/features/sync/sync_controller_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 9: Commit**

```bash
git add lib/data/repositories/capa_evidence_repository.dart lib/features/capa/widgets/capa_evidence_strip.dart lib/app/data_providers.dart lib/features/capa/capa_detail_screen.dart lib/features/sync/sync_controller.dart test/data/repositories/capa_evidence_repository_test.dart test/features/capa/capa_evidence_strip_test.dart test/features/sync/sync_controller_test.dart
git commit -m "feat: add CAPA photo evidence"
```

---

### Task 9: Owner transitions, guards, and verification display

**Files:**
- Create: `lib/features/capa/capa_transition_guard.dart`
- Modify: `lib/features/capa/capa_detail_controller.dart`
- Modify: `lib/features/capa/capa_detail_screen.dart`
- Test: `test/features/capa/capa_transition_guard_test.dart`
- Test: `test/features/capa/capa_transition_test.dart`
- Test: `test/features/capa/capa_detail_screen_test.dart`

**Interfaces:**
- Produces: `CapaPlanIssue`, `capaPlanIssues(CapaDetail)`, `CapaDetailController.transition`,
  the owner action bar, and verification/effectiveness results.

- [ ] **Step 1: Write the failing guard tests**

`test/features/capa/capa_transition_guard_test.dart`:

```dart
test('plan lists a missing due date and primary root cause', () {
  final detail = capaDetailFixture(status: 'root_cause_analysis', withDueDate: false);
  final issues = capaPlanIssues(detail);
  expect(issues.map((i) => i.message), containsAll([
    'Jatuh tempo belum ditetapkan.',
    'Penyebab utama belum ditentukan.',
  ]));
});

test('plan passes with due date and a primary root cause', () {
  final detail = capaDetailFixture(status: 'root_cause_analysis', withRootCause: true);
  expect(capaPlanIssues(detail), isEmpty);
});
```

`CapaDetail.copyWith` is added for this test (`dueDate`, `rootCauses`).

- [ ] **Step 2: Run the guard tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/capa/capa_transition_guard_test.dart -v`
Expected: FAIL — guard does not exist.

- [ ] **Step 3: Implement the guard**

```dart
class CapaPlanIssue { const CapaPlanIssue({required this.message}); final String message; }
List<CapaPlanIssue> capaPlanIssues(CapaDetail detail) {
  final issues = <CapaPlanIssue>[];
  if (detail.dueDate == null) issues.add(const CapaPlanIssue(message: 'Jatuh tempo belum ditetapkan.'));
  if (!detail.rootCauses.any((cause) => cause.isPrimary)) {
    issues.add(const CapaPlanIssue(message: 'Penyebab utama belum ditentukan.'));
  }
  return issues;
}
```

- [ ] **Step 4: Add transition tests**

`test/features/capa/capa_transition_test.dart`:

```dart
test('analyze merges the new status and refreshes the detail', () async {
  final cache = CapaCache(LocalStore(dir));
  await cache.saveDetail(capaDetailFixture());
  final api = FakeCapaApi()
    ..transitionResult = capaSummaryFixture(status: 'root_cause_analysis')
    ..detailResult = capaDetailFixture(status: 'root_cause_analysis');
  final container = ProviderContainer(overrides: [
    capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
    outboxQueueProvider.overrideWithValue(OutboxQueue(OutboxStore(LocalStore(dir)))),
  ]);
  addTearDown(container.dispose);
  await container.read(capaDetailControllerProvider('c1').future);

  final ok = await container.read(capaDetailControllerProvider('c1').notifier).transition('analyze');

  expect(ok, isTrue);
  expect(api.transitionCalls, 1);
  expect(container.read(capaDetailControllerProvider('c1')).value!.detail.status, 'root_cause_analysis');
});

test('a transition server error is displayed', () async { ... transitionError 400 ... });

test('a transition that succeeds with a failed refetch keeps the new status', () async {
  ... transitionResult submitted, detailError after transition ...
  expect(state.detail.status, 'submitted_for_verification');
  expect(state.actionRefreshError!.message, 'Perubahan tersimpan. Muat ulang detail.');
});
```

- [ ] **Step 5: Implement the controller transition**

`transition(String action)`:
1. state/repository; return false if missing.
2. If pending CAPA count > 0 → `actionError` "Sinkronkan dulu sebelum melanjutkan."; false.
3. Set `transitioning: true`, clear errors.
4. `repository.transition(capaId, action)` → `CapaSummary row`.
5. Merge row into the current detail; set state (transitioning false); try
   `repository.refreshDetail`; on failure keep the merged detail + `actionRefreshError`
   "Perubahan tersimpan. Muat ulang detail.".
6. Refresh the list controller network.
7. On `AppFailure`: try a detail refresh; if the status changed from the starting status,
   treat as success (state fresh, return true); if refresh fails, set `actionUnknown: true` +
   `actionError` "Status tidak diketahui. Muat ulang."; otherwise set `actionError` with the
   server failure. Return false.

- [ ] **Step 6: Implement the action bar and verification display**

- Determine the owner next action from the status and `detail.actions`:
  - `open` + analyze → "Mulai Analisis";
  - `root_cause_analysis` + plan → "Tetapkan Rencana" (guard `capaPlanIssues`; if issues,
    show a dialog listing them and return);
  - `action_planned`/`rejected` + implement → "Mulai Implementasi";
  - `implementation` + submit → "Ajukan Verifikasi" (guard evidence: pending evidence ops
    or `await repository.evidenceList(id)` non-empty; if none, show "Tambahkan minimal satu
    bukti" and return);
  - `submitted_for_verification`/`verification` → "Menunggu verifikasi.";
  - `closed`/`cancelled` → terminal text.
- The submit-guard test must construct the repository with
  `evidenceApi: FakeCapaEvidenceApi()..listResult = [attachment]` to prove the pass branch,
  and with an empty list to prove the block.
- Buttons disabled when offline/pending/transitioning/actionUnknown/actionRefreshError;
  messages "Sinkronkan dulu sebelum melanjutkan.", "Butuh koneksi untuk melanjutkan.",
  "Status tidak diketahui. Muat ulang."
- When `actionUnknown` or `actionRefreshError` is set, show a "Muat ulang" TextButton under
  the bar that calls `controller.refresh()`.
- Confirmation dialog before the transition ("Lanjutkan aksi?").
- Show `actionError` and `actionRefreshError` under the bar.
- Verification results card: decision, comment, verifier, timestamp; effectiveness reviews;
  hide when empty.

- [ ] **Step 7: Add screen tests**

`test/features/capa/capa_detail_screen_test.dart`:
- open detail + no update permission → no plan editors/root-cause add;
- open detail + update permission → editors;
- offline → action disabled + connection message;
- plan guard: root_cause_analysis without primary root cause → dialog, no API transition;
- verification results rendered when present.

Use a fake detail controller like the P3 screen test, with `sessionControllerProvider`
overridden to a profile with `corrective_actions:update`.

- [ ] **Step 8: Run the tests and analyze**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/capa/capa_transition_guard_test.dart test/features/capa/capa_transition_test.dart test/features/capa/capa_detail_screen_test.dart -v && TEMP=D:/tmp TMP=D:/tmp flutter analyze`
Expected: PASS; no issues.

- [ ] **Step 9: Commit**

```bash
git add lib/features/capa/capa_transition_guard.dart lib/features/capa/capa_detail_controller.dart lib/features/capa/capa_detail_screen.dart test/features/capa/capa_transition_guard_test.dart test/features/capa/capa_transition_test.dart test/features/capa/capa_detail_screen_test.dart
git commit -m "feat: add CAPA owner transitions and guards"
```

---

### Task 10: Failed-edit recovery, hardening, and device E2E

**Files:**
- Test: `test/features/capa/capa_plan_form_test.dart` (failed op state)
- Build: `build/app/outputs/flutter-apk/app-release.apk`
- Ledger: `.superpowers/sdd/2026-12-11-aims-mobile-capa/progress.md`

- [ ] **Step 1: Confirm failed plan-edit recovery**

Add a regression test: a queued plan edit whose PATCH fails with 409 keeps the typed text in
the cached detail/controller state until discard; discard refetches and restores the server
text. If the UI hides the text, fix the pending/discard wiring and assert the controller
state, not just the cache.

- [ ] **Step 2: Create CAPA test data through the real API**

Using the admin cookie and the assigned finding `b4902323-50f8-4022-96dd-6f5d28eff94e`:
- `POST /findings/b490.../corrective-actions` with title "Melengkapi log limbah B3 (uji
  mobile)", description, `due_date` in the near future, `assignee_user_id = admin`.
- The CAPA starts `open`; verify `GET /corrective-actions?page_size=50` includes it.
- Record a ledger ruling: test data via the real API, no DB bypass; admin has AUDIT_MANAGER
  so the owner workflow roles are satisfied.

- [ ] **Step 3: Run the full suite and analyze**

```bash
TEMP=D:/tmp TMP=D:/tmp flutter analyze
TEMP=D:/tmp TMP=D:/tmp flutter test
```
Expected: analyze clean; all tests pass.

- [ ] **Step 4: Build and install the release APK**

```bash
GRADLE_USER_HOME=D:/gradle-home TEMP=D:/tmp TMP=D:/tmp flutter build apk --release --dart-define=API_BASE_URL=http://192.168.11.2:3200
D:/platform-tools/adb.exe -s c320a869 install -r build/app/outputs/flutter-apk/app-release.apk
```
Verify the AIMS icon, admin login, and the CAPA hub card.

- [ ] **Step 5: Run the device E2E**

1. Hub → CAPA → Aktif → the new CAPA detail.
2. Analyze; confirm the status changes to `root_cause_analysis`.
3. Add a primary root cause ("Tidak ada PIC pencatatan", method 5 Why).
4. Plan; confirm the due date/primary guard passes and the status becomes `action_planned`.
5. Edit the plan description; confirm it saves (or queue offline).
6. Implement; add one photo; submit; confirm `submitted_for_verification`.
7. Partial offline before submit: edit the description with WiFi off, see the pending state,
   reconnect, and verify the server text.
8. Open the existing closed CAPA and confirm read-only.
9. Verify the server: the new CAPA status is `submitted_for_verification`, the root cause is
   primary, and evidence has one attachment.

- [ ] **Step 6: Commit, ledger, and push**

Record the test-data and E2E rulings in the ledger. Commit the remaining test changes and:
```bash
git push origin main
```
Confirm `git status -sb` is clean and `main` matches `origin/main`.

---

## Self-Review

- **Spec coverage:** models/API/cache (Tasks 1–2), offline plan/photo (Tasks 3–4 and 8), list/detail (Tasks 5–6), root causes/due date (Task 7), transitions/guards/verification (Task 9), E2E (Task 10). Home/route in Task 5. Permission gate in Task 6. No backend changes.
- **Step scan:** each step names a file/signature/test assertion; the frozen-edit 409 behavior is pinned in Task 4/10; no "handle edge cases" placeholders.
- **Type consistency:** `CapaFieldUpdate`, `CapaDetail.mergeSummary`, `CapaRepository.updateLocalFields`, `capaDetailControllerProvider`, `capaPendingCount`, `capaPlanIssues`, and `CapaEvidenceStrip(capaId:)` are used consistently.
- **Review Focus:** each of the 8 lines points to a test in its owning task; the empty-tab paging and permission gate are included.
