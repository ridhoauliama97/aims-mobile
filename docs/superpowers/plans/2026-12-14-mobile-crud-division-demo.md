# AIMS Mobile — Permission-Aware CRUD and Division Demo Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add permission-aware create/update and workflow actions to the four mobile modules, one startable demo record per module, and ISO 9001 division demo users with the current warm editorial UI plus header/scroll/interaction polish.

**Architecture:** Keep the existing Flutter architecture (Riverpod, API → repository → controller/screen) and the current theme. Add shared UI primitives, a generic lookup sheet, module forms, and role-based list queries. Add one small NestJS endpoint to activate a QMS profile, then seed ISO 9001/QMS/demo data through the existing admin API.

**Tech Stack:** Flutter/Dart, Riverpod, GoRouter, Dio, Material 3; NestJS + Prisma backend at `Z:\aims\aims`; Node 22 seed script (built-in fetch).

**Spec:** `docs/superpowers/specs/2026-12-14-mobile-crud-division-demo-design.md`

## Global Constraints

- Keep Plus Jakarta Sans, `AimsColors.paper/surface/ink/navy/blue`, 10px radius, and hairline borders. Do not use the OpenCode design system.
- No hard delete; use API transitions and cancel actions only.
- Mobile supports create/edit and comment-only transitions. Verification 5S/P3, CAPA effectiveness/close, and finding assignment stay web-only.
- Audit create is the B2 three-step wizard: plan → team/scope → schedule, ending `scheduled`; `Mulai audit` uses a published checklist picker.
- 5S/P3 create forms perform `schedule` after create so the record is startable.
- Findings are raised by the audit/5S/P3 flows; no manual finding create screen. CAPA becomes “Temuan & CAPA” with two tabs.
- Role-based lists: Audit Manager/Verifier and 5S/P3 Coordinator/Verifier/Leader see all records in scope; Auditor/5S/P3 Assessor see their own.
- Demo data is created in `iams_db` via the API only, with `DEMO_PASSWORD`, a backup before writes, and `SEED_CONFIRM=yes`. The Seed script never deletes.
- Company standard is ISO 9001. The seed creates ISO 9001/QMS/audit checklist data and activates the profile through the new endpoint. Existing ISO 14001 data stays.
- QMS profile activation: `POST /api/v1/qms-profiles/:id/activate`, permission `qms_profiles:update`, active/default, idempotent, clears the previous default.
- Mobile release version `1.0.0+6`.
- Commands use `TEMP=D:/tmp TMP=D:/tmp` on Windows.
- Backend work is committed in `Z:\aims\aims`; mobile work in `D:\Projects\panen\aims_mobile`.

## Review Focus

- A user switches from an auditor/assessor role to a manager/coordinator role: the list must switch from “mine” to all-in-scope, and cached rows must not leak the previous scope.
- The audit wizard creates the plan but a later child call fails: retry must reuse the plan id and must not create a duplicate plan, scope, auditor, or schedule.
- The sticky action bar and scroll cue at 1.3× text scale with the keyboard open: the primary action stays reachable and the body scrolls without nested scroll views.
- A P3 Leader Standard Work without complete QMS context: the form blocks before calling create and names the missing context; it never creates a schedule that cannot be scheduled.
- Re-running the seed against `iams_db`: no duplicate users, scopes, roles, master data, or demo records; an absent activation endpoint stops before any write.

---

### Task 1: QMS profile activation endpoint (backend)

**Files:**
- Modify: `Z:\aims\aims\apps\api\src\modules\qms\qms.controller.ts`
- Modify: `Z:\aims\aims\apps\api\src\modules\qms\qms-governance.service.ts`
- Test: `Z:\aims\aims\apps\api\src\modules\qms\qms-governance.service.spec.ts`
- Test: `Z:\aims\aims\apps\api\test\qms-profile-activation.e2e.spec.ts` (skipped without `TEST_DATABASE_URL`)

**Interfaces:**
- Consumes: existing `Principal`, `AuditTrailService`, `PrismaService`, `requirePermission`.
- Produces: `QmsGovernanceService.activateProfile(principal: Principal, id: string): Promise<QmsProfile>`
- Produces: `POST /api/v1/qms-profiles/:id/activate` returning the updated profile.

- [ ] **Step 1: Write the failing service test**

Add a test with a fake `PrismaService` transaction:

```ts
it('activates a draft profile and clears the previous default', async () => {
  const fake = {
    qms_profiles: {
      findUnique: vi.fn().mockResolvedValue({ id: 'p1', status: 'draft', is_default: false }),
      updateMany: vi.fn().mockResolvedValue({ count: 1 }),
      update: vi.fn().mockResolvedValue({ id: 'p1', status: 'active', is_default: true }),
    },
  };
  const service = new QmsGovernanceService({ $transaction: (fn) => fn(fake) }, audit);
  const result = await service.activateProfile(principal, 'p1');
  expect(fake.qms_profiles.updateMany).toHaveBeenCalledWith({
    where: { is_default: true, id: { not: 'p1' } },
    data: { is_default: false },
  });
  expect(result.status).toBe('active');
  expect(result.is_default).toBe(true);
});

it('is idempotent for an already-active profile', async () => {
  // findUnique returns active; updateMany/update are not called; returns the row.
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `pnpm --filter @aims/api exec vitest run src/modules/qms/qms-governance.service.spec.ts`
Expected: FAIL — `activateProfile` is not a function.

- [ ] **Step 3: Implement `activateProfile`**

In `qms-governance.service.ts`:
- `requirePermission(principal, 'qms_profiles:update')`.
- Load the profile; 404 when missing.
- Return unchanged when `status === 'active'` (idempotent).
- Reject non-draft with 409 `INVALID_TRANSITION`.
- In one `$transaction`: `updateMany({ where: { is_default: true, id: { not: id } }, data: { is_default: false } })`, then `update({ where: { id }, data: { status: 'active', is_default: true, updated_by: principal.userId } })`.
- Record an audit change `qms_profiles.activate` with before/after.

In `qms.controller.ts`:

```ts
@Post('qms-profiles/:id/activate')
@Authenticated()
activateProfile(
  @CurrentPrincipal() principal: Principal,
  @Param('id', ParseUUIDPipe) id: string,
) {
  return this.governance.activateProfile(principal, id);
}
```

- [ ] **Step 4: Run the tests**

Run: `pnpm --filter @aims/api exec vitest run src/modules/qms/qms-governance.service.spec.ts`
Expected: PASS.

- [ ] **Step 5: Commit the backend change**

```bash
git -C Z:/aims/aims add apps/api/src/modules/qms/qms.controller.ts apps/api/src/modules/qms/qms-governance.service.ts apps/api/src/modules/qms/qms-governance.service.spec.ts
git -C Z:/aims/aims commit -m "feat: add qms profile activation"
```

---

### Task 2: Shared visual primitives and header polish

**Files:**
- Create: `lib/core/widgets/mobile_page_header.dart`
- Create: `lib/core/widgets/scrollable_page.dart`
- Create: `lib/core/widgets/sticky_action_bar.dart`
- Test: `test/core/widgets/mobile_page_header_test.dart`
- Test: `test/core/widgets/scrollable_page_test.dart`
- Commit also: `lib/features/home/widgets/home_header.dart` (the user's “Welcome back!, $name” edit)

**Interfaces:**
- `MobilePageHeader({String? eyebrow, required String title, String? description, Widget? action})`
- `ScrollablePage({required Widget child, EdgeInsets padding = const EdgeInsets.all(16), Widget? stickyFooter, ScrollController? controller})`
- `StickyActionBar({required Widget child})`

- [ ] **Step 1: Write the failing header test**

```dart
testWidgets('shows the eyebrow, title, and description at 1.3x', (tester) async {
  tester.platformDispatcher.textScaleFactorTestValue = 1.3;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(const MaterialApp(
    home: Scaffold(
      body: MobilePageHeader(
        eyebrow: 'AUDIT INTERNAL',
        title: 'Audit Internal',
        description: 'Rencana, jadwal, dan tim audit.',
      ),
    ),
  ));
  expect(find.text('AUDIT INTERNAL'), findsOneWidget);
  expect(find.text('Audit Internal'), findsOneWidget);
  expect(tester.takeException(), isNull);
});
```

- [ ] **Step 2: Write the failing scroll test**

```dart
testWidgets('shows the scrollbar and cue only when content overflows', (tester) async {
  await pumpScrollable(tester, child: const SizedBox(height: 200));
  expect(find.byType(Scrollbar), findsNothing);

  await pumpScrollable(tester, child: const SizedBox(height: 1200));
  expect(find.byType(Scrollbar), findsOneWidget);
  expect(find.text('Gulir'), findsOneWidget);

  await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -80));
  await tester.pump();
  expect(find.text('Gulir'), findsNothing);
});
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/core/widgets`
Expected: FAIL — files/functions missing.

- [ ] **Step 4: Implement the primitives**

- `MobilePageHeader` uses the existing `textTheme` (`headlineSmall` title, `bodySmall` description) and IBM Plex Mono for the eyebrow; `Padding` 16–20; no theme change. It is used by the new CRUD forms and the finding/CAPA tabs; the existing Audit/5S/P3 list app bars stay unchanged.
- `ScrollablePage` uses one `ScrollController` (own or provided), a `LayoutBuilder`/`ScrollMetrics` check, `Scrollbar(thumbVisibility: true, thickness: 2, radius: 1)`, top/bottom 12px `ShaderMask`/gradient fades when clipped, and a bottom `AnimatedOpacity` cue labelled `Gulir`. It renders a `Column` with `Expanded(SingleChildScrollView(...))` and the optional sticky footer outside the scroll view; bottom padding 24 + safe area.
- `StickyActionBar` is a white `Container` with a top hairline and `SafeArea(top: false)`.
- Respect `MediaQuery.disableAnimations` for the cue fade.

- [ ] **Step 5: Run the tests**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/core/widgets`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/core/widgets test/core/widgets lib/features/home/widgets/home_header.dart
git commit -m "feat: add shared page header and scroll affordance"
```

---

### Task 3: Permission helper and role-based list scope

**Files:**
- Create: `lib/features/auth/permissions.dart`
- Modify: `lib/features/session/session_controller.dart`
- Modify: `lib/features/home/module_access.dart`
- Modify: `lib/data/api/audit_api.dart`
- Modify: `lib/data/api/five_s_api.dart`
- Modify: `lib/data/api/p3_api.dart`
- Modify: `lib/data/repositories/audit_plan_repository.dart`
- Modify: `lib/data/repositories/five_s_repository.dart`
- Modify: `lib/data/repositories/p3_repository.dart`
- Modify: `lib/features/audits/audit_list_controller.dart`
- Modify: `lib/features/audits/audit_list_screen.dart`
- Modify: `lib/features/five_s/five_s_list_controller.dart`
- Modify: `lib/features/five_s/five_s_list_screen.dart`
- Modify: `lib/features/p3/p3_list_controller.dart`
- Modify: `lib/features/p3/p3_list_screen.dart`
- Test: `test/features/auth/permissions_test.dart`
- Test: `test/features/audits/audit_list_controller_test.dart`, `test/features/five_s/five_s_list_controller_test.dart`, `test/features/p3/p3_list_controller_test.dart`
- Test: update `test/support/fakes.dart`

**Interfaces:**
- `bool can(UserProfile profile, String code)`
- `bool canAny(UserProfile profile, Iterable<String> codes)`
- `bool canAll(UserProfile profile, Iterable<String> codes)`
- `final currentUserProfileProvider = Provider<UserProfile?>((ref) => ...)`
- In `module_access.dart`:
  - `bool auditShowsAll(UserProfile profile)`
  - `bool fiveSShowsAll(UserProfile profile)`
  - `bool p3ShowsAll(UserProfile profile)`
  - `String auditListTitle(UserProfile profile)` etc.
- `AuditPlanApi.listPlans({bool mine = true, int page = 1, int pageSize = 50})`
- `FiveSApi.listSchedules({String? assessorUserId, int page = 1, int pageSize = 50, String? status})`
- `P3Api.listSchedules({String? assessorUserId, int page = 1, int pageSize = 50, String? status})`
- Repositories take the same `mine`/`assessorUserId` argument.

- [ ] **Step 1: Write the failing helper and controller tests**

```dart
test('permission helper checks the exact code', () {
  expect(can(profileWith(['audit_plans:create']), 'audit_plans:create'), isTrue);
  expect(can(profileWith(['audit_plans:read']), 'audit_plans:create'), isFalse);
});

test('an audit manager lists all plans, an auditor lists mine', () async {
  final manager = containerWith(profileWithRoles(['AUDIT_MANAGER']));
  final auditor = containerWith(profileWithRoles(['AUDITOR']));
  // FakeAuditPlanApi records `mine`; manager fetchFirstPage -> mine false; auditor -> mine true.
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/auth/permissions_test.dart test/features/audits/audit_list_controller_test.dart`
Expected: FAIL — helpers/methods missing.

- [ ] **Step 3: Implement the role queries**

- Add the current profile provider in `session_controller.dart`.
- Implement the role helpers and titles.
- Change APIs to omit `mine` / `assessor_user_id` when the role sees all.
- Update list controllers to watch `currentUserProfileProvider`, compute the mode, and pass it to repository calls. Keep the existing per-user cache; the same user does not switch modes.
- Update list screen titles from the helpers.
- Update `FakeAuditPlanApi`, `FakeFiveSApi`, `FakeP3Api` to record the argument and return the seeded shared record for both modes.
- Update existing controller tests and any widget tests that expect “Audit Saya”.

- [ ] **Step 4: Run the tests**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/audits test/features/five_s test/features/p3`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/auth/permissions.dart lib/features/session/session_controller.dart lib/features/home/module_access.dart lib/data/api lib/data/repositories lib/features/audits lib/features/five_s lib/features/p3 test/support/fakes.dart test/features/audits test/features/five_s test/features/p3
git commit -m "feat: scope module lists by role"
```

---

### Task 4: Generic lookup API and picker

**Files:**
- Create: `lib/data/models/lookup_option.dart`
- Modify: `lib/data/api/lookup_api.dart`
- Modify: `lib/data/repositories/lookup_repository.dart`
- Create: `lib/core/widgets/lookup_sheet.dart`
- Test: `test/data/api/lookup_api_test.dart`
- Test: `test/core/widgets/lookup_sheet_test.dart`

**Interfaces:**
- `class LookupOption { final String id; final String label; final String? subtitle; final Map<String, dynamic> raw; }`
- `Future<List<LookupOption>> LookupApi.options(String path, {String? query, int pageSize = 50})`
- `Future<List<LookupOption>> LookupRepository.options(String path, {String? query})`
- `Future<LookupOption?> showLookupSheet(BuildContext context, {required String path, required String title, String? query, bool showSearch = true})`
- Keep the existing `organizationUnits()`, `users()`, and `auditPrograms()` methods for compatibility; fix `users()` to read `display_name`.

- [ ] **Step 1: Write the failing API test**

```dart
test('maps users by username and display_name', () async {
  final api = HttpLookupApi(dioReturning({
    'items': [
      {'id': 'u1', 'username': 'demo.audit.head', 'display_name': 'Demo User - Kepala Audit'},
    ],
  }));
  final options = await api.options('/users');
  expect(options.single.label, 'demo.audit.head — Demo User - Kepala Audit');
});
```

- [ ] **Step 2: Write the failing sheet test**

```dart
testWidgets('searches and returns a selection', (tester) async {
  // Pump a host with a button that opens showLookupSheet(path: '/users', title: 'Pilih auditor').
  // Enter 'demo', expect one row, tap it, expect the returned id.
});
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/api/lookup_api_test.dart test/core/widgets/lookup_sheet_test.dart`
Expected: FAIL.

- [ ] **Step 4: Implement the lookup layer**

- `LookupOption` parser with per-path labels:
  - `/users`: `username — display_name`
  - `/employees`: `employee_number — full_name`
  - `/organization-units`: indented `name` (use `depth` when present)
  - `/audit-programs`: `code — name`
  - `/five-s-areas`: `area_code — area_name`
  - `/p3-templates`, `/leader-standard-work`, `/audit-checklist-templates`: `code — name` plus current version when present.
- `options` calls `GET path?page=1&page_size=50&q=...`, maps `items`, and keeps `raw`.
- `showLookupSheet` is a 70%-height modal with `MobilePageHeader`, a debounced search field (300ms), `ScrollablePage` list, loading/error/empty states, and selection haptic.
- Do not use `ListView` nested inside another vertical scrollable; the sheet owns one scroll view.

- [ ] **Step 5: Run the tests**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/api/lookup_api_test.dart test/core/widgets/lookup_sheet_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/data/models/lookup_option.dart lib/data/api/lookup_api.dart lib/data/repositories/lookup_repository.dart lib/core/widgets/lookup_sheet.dart test/data/api/lookup_api_test.dart test/core/widgets/lookup_sheet_test.dart
git commit -m "feat: add reusable lookup picker"
```

---

### Task 5: 5S schedule form

**Files:**
- Modify: `lib/data/models/five_s_schedule.dart`
- Modify: `lib/data/api/five_s_api.dart`
- Modify: `lib/data/repositories/five_s_repository.dart`
- Create: `lib/features/five_s/five_s_schedule_form_screen.dart`
- Modify: `lib/features/five_s/five_s_list_screen.dart`
- Test: `test/features/five_s/five_s_schedule_form_test.dart`
- Test: update `test/support/fakes.dart`

**Interfaces:**
- `class FiveSScheduleDraft { final String areaId; final String? title; final DateTime? scheduledStart; final String? assessorUserId; }`
- `Future<FiveSScheduleSummary> FiveSApi.createSchedule(FiveSScheduleDraft draft)`
- `Future<void> FiveSApi.schedule(String scheduleId)`
- `Future<FiveSScheduleSummary> FiveSRepository.createSchedule(FiveSScheduleDraft draft)` (calls create then schedule, returns the summary).

- [ ] **Step 1: Write the failing form test**

```dart
testWidgets('validates the area and creates then schedules', (tester) async {
  await pumpFiveSForm(tester);
  await tester.tap(find.text('Simpan'));
  expect(find.text('Area wajib dipilih'), findsOneWidget);

  await selectArea(tester, 'AREA-5S-UJI — Area Produksi A');
  await selectAssessor(tester, 'demo.5s.assessor');
  await tester.tap(find.text('Simpan'));
  await tester.pumpAndSettle();

  expect(fake.createCalls, 1);
  expect(fake.scheduleCalls, 1);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/five_s/five_s_schedule_form_test.dart`
Expected: FAIL — screen/API missing.

- [ ] **Step 3: Implement the form**

- Scope: area, title (optional), scheduled start (date/time), assessor.
- Use `MobilePageHeader` (`05 / JADWAL 5S`), `ScrollablePage`, `StickyActionBar` with `Batal` and `Simpan`.
- Area and assessor use `showLookupSheet`; date/time uses `showDatePicker` + `showTimePicker`.
- On submit: validate area and assessor, call `FiveSRepository.createSchedule`, then `schedule`; show a success snackbar and pop.
- Add a FAB on the 5S list when `can(profile, 'five_s_schedules:create')`; refresh the list after success.

- [ ] **Step 4: Run the tests**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/five_s`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/models/five_s_schedule.dart lib/data/api/five_s_api.dart lib/data/repositories/five_s_repository.dart lib/features/five_s test/features/five_s test/support/fakes.dart
git commit -m "feat: add the 5S schedule form"
```

---

### Task 6: P3 schedule form

**Files:**
- Modify: `lib/data/models/p3_schedule.dart`
- Modify: `lib/data/api/p3_api.dart`
- Modify: `lib/data/repositories/p3_repository.dart`
- Create: `lib/features/p3/p3_schedule_form_screen.dart`
- Modify: `lib/features/p3/p3_list_screen.dart`
- Test: `test/features/p3/p3_schedule_form_test.dart`
- Test: update `test/support/fakes.dart`

**Interfaces:**
- `class LeaderStandardWorkRef { final String id; final String code; final String name; final String? employeeId; final String? organizationUnitId; final String? qmsProfileId; final String? qmsOperationalControlId; final String? teachingObjective; final String? successCriteria; final String? evidenceExpectation; }`
- `class P3ScheduleDraft { final String leaderEmployeeId; final String leaderStandardWorkId; final String? title; final DateTime? scheduledStart; final String? assessorUserId; final String templateVersionId; final String? organizationUnitId; final String? qmsProfileId; final String? qmsOperationalControlId; final String? assessmentObjective; final String? successCriteria; final String? evidenceExpectation; }`
- `Future<P3ScheduleSummary> P3Api.createSchedule(P3ScheduleDraft draft)`
- `Future<void> P3Api.schedule(String scheduleId)`
- `Future<LeaderStandardWorkRef> P3Repository.leaderStandardWork(String id)`
- `Future<P3ScheduleSummary> P3Repository.createSchedule(P3ScheduleDraft draft)` (create then schedule).

- [ ] **Step 1: Write the failing form test**

```dart
testWidgets('derives QMS from the LSW and blocks an incomplete LSW', (tester) async {
  await pumpP3Form(tester, lsw: completeLsw);
  await selectLsw(tester, 'DEMO-LSW-P3 — Pemimpin Shift Produksi');
  await selectTemplate(tester, 'P3-MOBILE-772F1E');
  await selectAssessor(tester, 'demo.p3.assessor');
  await tester.tap(find.text('Simpan'));
  expect(fake.created?.qmsProfileId, completeLsw.qmsProfileId);
  expect(fake.scheduleCalls, 1);

  await pumpP3Form(tester, lsw: incompleteLsw);
  expect(find.text('Leader Standard Work belum memiliki konteks QMS lengkap.'), findsOneWidget);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/p3/p3_schedule_form_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement the form**

- `P3Repository.leaderStandardWork` calls `GET /leader-standard-work/:id` and maps the QMS fields.
- Form: LSW, published P3 template version, assessor, optional title, scheduled start.
- Derive leader employee, unit, QMS profile/control, objective, criteria, evidence from the LSW. Block submit with a named missing-field message if any are empty.
- Submit: create then `schedule`; success snackbar; FAB on the P3 list for `p3_schedules:create`; refresh.

- [ ] **Step 4: Run the tests**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/p3`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/models/p3_schedule.dart lib/data/api/p3_api.dart lib/data/repositories/p3_repository.dart lib/features/p3 test/features/p3 test/support/fakes.dart
git commit -m "feat: add the P3 schedule form"
```

---

### Task 7: Audit plan wizard data layer

**Files:**
- Create: `lib/data/models/audit_plan_draft.dart`
- Modify: `lib/data/api/audit_api.dart`
- Modify: `lib/data/repositories/audit_plan_repository.dart`
- Test: `test/data/repositories/audit_plan_create_test.dart`
- Test: update `test/support/fakes.dart`

**Interfaces:**
- `class AuditPlanDraft` mirrors `createAuditPlanSchema`:
  - `auditProgramId`, `title`, `objective`, `auditType`, `organizationUnitId`, `plannedStart`, `plannedEnd`, `leadAuditorUserId`, `riskBasis`, `processImportance`, `previousResultsSummary`, `scopeBasis`, `changesAffectingQms`, `auditCriteria`.
- `class AuditScopeDraft { organizationUnitId; isoStandardVersionId; description; }`
- `class AuditAuditorDraft { userId; employeeId; auditorRole; isLead; independenceConfirmed; independenceStatement; competenceBasis; }`
- `class AuditScheduleDraft { scheduledStart; scheduledEnd; location; }`
- `Future<AuditPlanDetail> AuditPlanApi.createPlan(AuditPlanDraft draft)`
- `Future<void> AuditPlanApi.addScope(String planId, AuditScopeDraft draft)`
- `Future<void> AuditPlanApi.addAuditor(String planId, AuditAuditorDraft draft)`
- `Future<void> AuditPlanApi.addSchedule(String planId, AuditScheduleDraft draft)`
- `Future<void> AuditPlanApi.transitionPlan(String planId, String action, {String? comment})`
- `Future<Map<String, dynamic>> LookupApi.raw(String path, String id)` for the QMS profile.
- `Future<AuditPlanDetail> AuditPlanRepository.createStartable(AuditPlanDraft plan, {required List<AuditScopeDraft> scopes, required List<AuditAuditorDraft> auditors, required AuditScheduleDraft schedule})`:
  - create plan, add scopes/auditors/schedule, transition `plan`, transition `schedule`, fetch detail.
  - Keep the plan id on failure; expose `createPlan`, `addScope`, etc. for retry.

- [ ] **Step 1: Write the failing repository test**

```dart
test('creates a startable plan in order', () async {
  final api = FakeAuditPlanApi();
  await AuditPlanRepository(api, cache).createStartable(plan, scopes: [scope], auditors: [auditor], schedule: schedule);
  expect(api.calls, ['create', 'scope', 'auditor', 'schedule', 'plan', 'schedule', 'detail']);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/repositories/audit_plan_create_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement the data layer**

- Add the API methods with the exact JSON field names from `audit.schema.ts` and `audit-setup.resources.ts`.
- `addScope` requires `iso_standard_version_id`; the wizard gets it from the selected programme's QMS profile (`GET /qms-profiles/:id`).
- `createStartable` runs the calls in order; if a child call fails, rethrow with the created plan id accessible (e.g. `AuditPlanCreateFailure(planId, step, cause)`).
- Add `LookupApi.raw` for QMS profile lookup; manager has `qms_profiles:read`.

- [ ] **Step 4: Run the tests**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/repositories/audit_plan_create_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/models/audit_plan_draft.dart lib/data/api/audit_api.dart lib/data/repositories/audit_plan_repository.dart test/data/repositories/audit_plan_create_test.dart test/support/fakes.dart
git commit -m "feat: add the audit plan creation data layer"
```

---

### Task 8: Audit plan B2 wizard UI

**Files:**
- Create: `lib/features/audits/audit_plan_wizard_screen.dart`
- Modify: `lib/features/audits/audit_list_screen.dart`
- Modify: `lib/features/audits/audit_detail_screen.dart` (only if start action needs a new route)
- Test: `test/features/audits/audit_plan_wizard_test.dart`

**Interfaces:**
- `AuditPlanWizardScreen` is a `ConsumerStatefulWidget` with three steps and local draft state.
- Uses `MobilePageHeader`, `ScrollablePage`, `StickyActionBar`, `showLookupSheet`.
- On success, pops with the created plan id; the list refreshes.

- [ ] **Step 1: Write the failing wizard test**

```dart
testWidgets('requires the three steps and creates a startable plan', (tester) async {
  await pumpWizard(tester);
  expect(find.text('01 / 03'), findsOneWidget);
  // Empty step 1 -> error.
  // Fill plan, tap Lanjut, add auditor/scope, tap Lanjut, fill schedule, tap Simpan.
  expect(fake.createdPlan, isNotNull);
  expect(fake.scopes, hasLength(1));
  expect(fake.auditors, hasLength(2));
  expect(fake.transitions, ['plan', 'schedule']);
});

testWidgets('a failed schedule step retries without a second plan', (tester) async {
  fake.failScheduleOnce = true;
  await fillAndSubmitWizard(tester);
  expect(find.text('Jadwal gagal disimpan. Coba lagi.'), findsOneWidget);
  expect(fake.createdPlans, 1);

  await tester.tap(find.text('Coba lagi'));
  await tester.pumpAndSettle();
  expect(fake.createdPlans, 1);
  expect(fake.schedules, 1);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/audits/audit_plan_wizard_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement the wizard**

- Step 1: programme, title, objective, audit type, unit, planned start/end, lead auditor, risk basis, process importance, previous results summary, scope basis, changes affecting QMS, audit criteria. Validate objective/risk fields ≥20.
- Step 2: auditor rows (user, employee, role, lead flag, independence confirmed/statement, competence basis) and scope rows (unit + description). Add/remove with haptics; derive the ISO version from the selected programme's QMS profile. Require exactly one lead matching the plan lead.
- Step 3: schedule start/end/location, summary, `Simpan`.
- Submit via `createStartable`; disable the button while saving; on partial failure show the step and a `Coba lagi` that reuses the plan id.
- Add a FAB on the audit list when `can(profile, 'audit_plans:create')`; refresh after success.
- Start audit remains the existing `StartAuditSheet` on the detail; do not duplicate the checklist picker.

- [ ] **Step 4: Run the tests**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/audits`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/audits test/features/audits
git commit -m "feat: add the audit plan wizard"
```

---

### Task 9: Findings tab and CAPA creation

**Files:**
- Create: `lib/data/models/finding_detail.dart`
- Create: `lib/data/api/finding_api.dart`
- Create: `lib/data/repositories/finding_repository.dart`
- Modify: `lib/data/api/capa_api.dart` (add `createCapa`)
- Modify: `lib/data/repositories/capa_repository.dart`
- Create: `lib/features/capa/finding_list_view.dart`
- Create: `lib/features/capa/finding_detail_screen.dart`
- Create: `lib/features/capa/capa_create_screen.dart`
- Modify: `lib/features/capa/capa_list_screen.dart` (two tabs)
- Test: `test/features/capa/finding_list_test.dart`
- Test: `test/features/capa/capa_create_test.dart`

**Interfaces:**
- `FindingApi.list({int page, int pageSize, String? status})` → `PageResult<Finding>`
- `FindingApi.myFindings()` → `List<Finding>` from `GET /home/my-work` (`my_tasks` where type `finding`)
- `FindingApi.detail(String id)` → `FindingDetail` with `actions` and description/due date.
- `CapaApi.createCapa(String findingId, Map<String, dynamic> payload)` → `CapaDetail` (or summary).
- `CapaRepository.createCapa(...)`.
- `CapaListScreen` becomes `DefaultTabController(length: 2)` with `Temuan` and `CAPA`.

- [ ] **Step 1: Write the failing finding/CAPA test**

```dart
testWidgets('the owner sees assigned findings and can create a CAPA', (tester) async {
  await pumpCapaTabs(tester, profile: findingOwnerProfile, myFindings: [assignedFinding]);
  await tester.tap(find.text('Temuan'));
  expect(find.text('FND-2026-0001'), findsOneWidget);
  await tester.tap(find.text('FND-2026-0001'));
  await tester.tap(find.text('Buat CAPA'));
  await fillCapa(tester);
  await tester.tap(find.text('Simpan'));
  expect(fake.createCapaFindingId, assignedFinding.id);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `TEMP=D:/tmp TMP:D:/tmp flutter test test/features/capa/finding_list_test.dart test/features/capa/capa_create_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement the findings surface**

- `FindingApi` and repository parse `GET /findings`, `GET /findings/:id`, and `/home/my-work`.
- The Temuan tab chooses the source by role: `FINDING_OWNER` uses `myFindings`; other readers use `GET /findings`.
- Finding detail uses `MobilePageHeader`, `ScrollablePage`, status, description, due date, and `Buat CAPA` gated by `corrective_actions:create` and editable status.
- CAPA create screen: title, action type, planned start, due date, optional root cause; POST then pop/refresh. Use the current theme primitives.
- Keep the CAPA tab's existing list/detail behavior. Existing CAPA edit, root cause, due date, evidence, and comment-only transitions are reused; this task only adds the finding surface and CAPA creation.

- [ ] **Step 4: Run the tests**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/capa`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/models/finding_detail.dart lib/data/api/finding_api.dart lib/data/repositories/finding_repository.dart lib/data/api/capa_api.dart lib/data/repositories/capa_repository.dart lib/features/capa test/features/capa
git commit -m "feat: add findings and CAPA creation"
```

---

### Task 10: Seed script: users, scopes, and master data

**Files:**
- Create: `tool/seed_demo_divisions.mjs`
- Create: `tool/seed_demo_divisions.test.mjs`
- Modify: `.gitignore` (add `tool/.seed-demo-last-run.json`)
- Reference: design doc demo user matrix and master data table

**Interfaces:**
- CLI: `node tool/seed_demo_divisions.mjs --dry-run`, `SEED_CONFIRM=yes node tool/seed_demo_divisions.mjs`
- Env: `AIMS_BASE_URL`, `ADMIN_USERNAME`, `ADMIN_PASSWORD`, `DEMO_PASSWORD`
- Pure exports for tests: `demoUsers`, `demoScopes`, `masterDataPlan`, `demoRecordPlan`, `labelFor`.
- Functions: `login`, `api`, `ensureEmployee`, `ensureUser`, `ensureScope`, `ensureUserRole`, `ensureUserScope`, `ensureIso9001`, `activateProfile`, `ensureAuditChecklist`, `ensureAuditProgramme`, `ensureP3Context`, `ensure5SContext`.

- [ ] **Step 1: Write the failing pure-plan test**

```js
import assert from 'node:assert/strict';
import test from 'node:test';
import { demoUsers, demoScopes, masterDataPlan } from './seed_demo_divisions.mjs';

test('the demo matrix covers every mobile role and division', () => {
  assert.deepEqual(demoUsers.map((u) => u.username), [
    'demo.audit.head', 'demo.audit.member', 'demo.audit.verifier',
    'demo.5s.coordinator', 'demo.5s.assessor',
    'demo.p3.coordinator', 'demo.p3.assessor', 'demo.p3.verifier', 'demo.p3.leader',
    'demo.capa.owner', 'demo.capa.verifier',
  ]);
  assert.equal(demoScopes.length, 5);
  assert.equal(masterDataPlan().find((x) => x.code === 'DEMO-QMS-ISO9001').kind, 'qms-profile');
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `node --test tool/seed_demo_divisions.test.mjs`
Expected: FAIL — file missing.

- [ ] **Step 3: Implement the seed foundation**

- Build a small `api(method, path, body)` with cookie capture; login as admin.
- Find units/roles/scopes by code; create missing employees (`DEMO-*` numbers), users (with `employee_id`), scopes, user-roles, and user-scopes. Update display names on rerun. Do not delete.
- Create the five scopes from the design doc.
- Master data:
  - ISO 9001 standard/version; QMS profile draft + `POST /qms-profiles/:id/activate`; retention class; question bank; checklist template + version + section + item + publish; audit programme; P3 QMS control; P3 LSW; 5S QMS control + area update.
  - Use the exact codes from the design doc. Stop with a clear error if the activation endpoint returns 404.
- `--dry-run` prints every planned create; `SEED_CONFIRM=yes` required for writes; write `tool/.seed-demo-last-run.json` with created IDs.
- Keep the script dependency-free; use `fetch`.
- Add `tool/seed_demo_divisions.test.mjs` for the pure matrix/plan.

- [ ] **Step 4: Run the tests and dry-run**

Run: `node --test tool/seed_demo_divisions.test.mjs`
Expected: PASS.
Run: `node tool/seed_demo_divisions.mjs --dry-run`
Expected: a plan with 11 users, 5 scopes, and the master-data sequence; no writes.

- [ ] **Step 5: Commit**

```bash
git add tool/seed_demo_divisions.mjs tool/seed_demo_divisions.test.mjs .gitignore
git commit -m "feat: add the division demo seed"
```

---

### Task 11: Seed demo records

**Files:**
- Modify: `tool/seed_demo_divisions.mjs`
- Modify: `tool/seed_demo_divisions.test.mjs`

**Interfaces:**
- `demoRecordPlan()` returns the exact checks/titles for:
  - audit plan `DEMO - Audit Internal Produksi Q4 2026` + scope + 2 auditors + schedule + `plan`/`schedule`/`start`;
  - 5S schedule `DEMO - Patroli 5S Produksi A` + `schedule`;
  - P3 schedule `DEMO - P3 Pemimpin Shift Produksi` + `schedule`;
  - finding `DEMO - Temuan CAPA Produksi` + CAPA `DEMO - CAPA Produksi` + placeholder PDF + `submit`.
- `ensureDemoRecords(admin)` logs in as the relevant demo user for each step; checks by title before creating; uploads a tiny placeholder PDF with an `Idempotency-Key`.

- [ ] **Step 1: Write the failing record-plan test**

```js
test('the demo record plan covers all four modules with startable states', () => {
  const plan = demoRecordPlan();
  assert.deepEqual(plan.map((x) => x.module), ['audit', 'five-s', 'p3', 'capa']);
  assert.equal(plan.find((x) => x.module === 'audit').transitions.at(-1), 'start');
  assert.equal(plan.find((x) => x.module === 'capa').evidence, true);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `node --test tool/seed_demo_divisions.test.mjs`
Expected: FAIL — `demoRecordPlan` missing.

- [ ] **Step 3: Implement the demo records**

- Audit: create plan as Audit Head; add scope (Produksi Inject + ISO 9001 version), auditors (Audit Head lead + Audit Member), schedule; transition `plan`, `schedule`; log in as Audit Member and `start` with the published ISO 9001 checklist.
- 5S: create as 5S Coordinator on Area Produksi A with the 5S Assessor; `schedule`.
- P3: create as P3 Coordinator from `DEMO-LSW-P3` with the P3 Assessor and published template; `schedule`.
- CAPA: create a finding as Audit Head (or use the audit finding if available) assigned to CAPA Owner; log in as owner, create CAPA, upload a placeholder PDF, `submit`.
- Idempotency by title/code; do not duplicate on rerun.

- [ ] **Step 4: Run the tests and dry-run**

Run: `node --test tool/seed_demo_divisions.test.mjs`
Expected: PASS.
Run: `node tool/seed_demo_divisions.mjs --dry-run`
Expected: the four-record sequence, no writes.

- [ ] **Step 5: Commit**

```bash
git add tool/seed_demo_divisions.mjs tool/seed_demo_divisions.test.mjs
git commit -m "feat: seed startable demo records"
```

---

### Task 12: Apply the seed, device E2E, version, and release

**Files:**
- Modify: `README.md`
- Modify: `pubspec.yaml` (`1.0.0+6`)
- No code changes unless E2E finds a defect.

- [ ] **Step 1: Back up the database and run the seed**

Take a `pg_dump` backup of `iams_db` (or confirm the platform backup), then:

```bash
SEED_CONFIRM=yes node tool/seed_demo_divisions.mjs
```

Expected: 11 users, 5 scopes, ISO 9001/QMS/audit/P3/5S master data, and four demo records. Run it twice to confirm idempotency.

- [ ] **Step 2: Run the full quality gate**

```bash
TEMP=D:/tmp TMP=D:/tmp flutter analyze
TEMP=D:/tmp TMP=D:/tmp flutter test
```

Expected: clean; all tests pass.

- [ ] **Step 3: Device E2E**

With the 11 users, verify:
- each user lands on the expected module(s) and list scope;
- Audit Head creates a plan, adds team/scope/schedule, starts it; Audit Member fills and submits; Audit Verifier sees all in scope;
- 5S Coordinator creates a schedule; 5S Assessor fills; 5S Coordinator calculates;
- P3 Coordinator creates from the LSW; P3 Assessor submits; P3 Verifier sees all in scope;
- CAPA Owner creates/updates a CAPA from a finding; CAPA Verifier sees the submitted CAPA;
- header/scroll/sticky interactions at 1.3× text scale; no clipped fields;
- a user outside the scope gets 404/empty, not foreign data.

- [ ] **Step 4: Bump the version and build**

Change `pubspec.yaml` to `1.0.0+6`, then:

```bash
GRADLE_USER_HOME=D:/gradle-home TEMP=D:/tmp TMP=D:/tmp bash tool/build_release.sh
D:/platform-tools/adb.exe -s c320a869 install -r build/app/outputs/flutter-apk/aims-mobile-1.0.0+6.apk
```

- [ ] **Step 5: Update the README and commit/push**

Document the CRUD actions, demo users, ISO 9001/QMS seed, role-based lists, header/scroll polish, and version `1.0.0+6`.

```bash
git add README.md pubspec.yaml
git commit -m "docs: document the mobile CRUD demo"
git push origin main
```

---

## Self-Review

- **Spec coverage:** visual primitives/header/scroll (Task 2), permission/role lists (3), lookup (4), 5S (5), P3 (6), audit B2 (7–8), findings/CAPA (9), ISO 9001/QMS/seed (1, 10–11), E2E/release (12).
- **Type consistency:** `FiveSScheduleDraft`, `P3ScheduleDraft`, `AuditPlanDraft`, `AuditScopeDraft`, `AuditAuditorDraft`, `AuditScheduleDraft`, `FindingDetail`, `LookupOption` are defined once and referenced by later tasks.
- **Review Focus tests:** role switch (Task 3), wizard partial failure (Task 7/8), keyboard/scroll (Task 2/5–8), incomplete LSW (Task 6), seed idempotency/activation (Task 10–11).
- **Open builder calls:** audit start uses the existing `StartAuditSheet`; finding creation stays in module flows; P3 QMS is derived from LSW; no OpenCode/global theme change.
