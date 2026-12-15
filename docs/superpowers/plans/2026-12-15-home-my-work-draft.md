# Audit Home + Audit Plan Draft Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn Beranda into an actionable Audit work surface for single-module Audit users and persist/restore the audit plan wizard draft locally.

**Architecture:** Extend `GET /home/my-work` with a backward-compatible `audit` block built from existing audit tables. The mobile Home renders that block for single-module audit users, keeping the legacy module hub for everyone else. The wizard serializes its existing state into a per-user `LocalStore` file and restores it on open; submission remains online.

**Tech Stack:** NestJS + Prisma + Vitest (API); Flutter + Riverpod + go_router (mobile).

**Spec:** `docs/superpowers/specs/2026-12-15-home-my-work-draft-design.md`

## Global Constraints

- Audit only. No 5S/P3/CAPA/admin multi-module Home in this phase.
- Home does not display or depend on a Lead/Anggota concept; assignment is `audit_auditors` membership.
- `GET /home/my-work` existing fields must stay unchanged; only add the `audit` key.
- No database migration, no new dependency, no offline submit/approval.
- No new Lead field or wizard validation change; the draft snapshot only preserves existing wizard state.
- Do not stage or revert unrelated existing modifications in `D:/Projects/panen/aims` or `D:/Projects/panen/aims_mobile`. Stage only files named in each task.
- Mobile commands run in `D:/Projects/panen/aims_mobile`; API commands run in `D:/Projects/panen/aims`.
- Keep the warm editorial theme and existing widgets (`StatusBadge`, `formatDate`, cards).

## Review Focus

1. A manager's own submitted audit is excluded from waiting completion when `verification.allow_self_verification` is false, and included when true.
2. An auditor only gets assigned `scheduled`/`in_progress` audits; a manager only gets audits in organization scope; no query uses a lead field.
3. `Semua` and `Terlambat` never duplicate an item; filtered lists and empty states match the counts.
4. Unknown draft version, missing file, or corrupt JSON returns `null`; an untouched empty wizard writes no draft.
5. Successful create clears the draft and `dispose` cannot rewrite it; failed submit keeps it; discard resets the form.

---

### Task 1: Add the Audit block to `/home/my-work`

**Files:**
- Create: `apps/api/src/modules/home/audit-home.ts`
- Create: `apps/api/src/modules/home/audit-home.spec.ts`
- Modify: `apps/api/src/modules/home/home.service.ts`

**Interfaces:**
- Produces in `audit-home.ts`:
  - `AuditHomeBucket = 'todo' | 'waiting'`
  - `AuditHomeItem { id: string; code: string; title: string; status: string; due_date: string | null; overdue: boolean; next_action: string; bucket: AuditHomeBucket; href: string }`
  - `AuditHomeSummary { todo: number; waiting: number; overdue: number; total: number }`
  - `AuditHome { summary: AuditHomeSummary; items: AuditHomeItem[] }`
  - `AuditHomePlanRow { id: string; plan_no: string; title: string; status: string; planned_end: Date | null; organization_unit_id: string | null; submitted_by: string | null }`
  - `AuditHomeOptions { canManage: boolean; canVerify: boolean; canClose: boolean; userId: string; allowSelfVerification: (unitId: string | null) => boolean }`
  - `EMPTY_AUDIT_HOME: AuditHome`
  - `buildAuditHome(rows: AuditHomePlanRow[], today: string, options: AuditHomeOptions): AuditHome`
- Produces in `HomeService.myWork`: response adds `audit: AuditHome`.

- [ ] **Step 1: Write failing tests** in `apps/api/src/modules/home/audit-home.spec.ts`

```ts
import { describe, expect, it, vi } from 'vitest';
import { ConfigService } from '../configuration/config.service';
import { PrismaService } from '../../platform/database/prisma.service';
import type { Principal } from '../authorization/principal';
import { HomeService } from './home.service';
import { buildAuditHome } from './audit-home';

const today = '2026-12-15';
const rows = [
  { id: 'a1', plan_no: 'AP-1', title: 'Draft', status: 'draft', planned_end: null, organization_unit_id: 'u1', submitted_by: null },
  { id: 'a2', plan_no: 'AP-2', title: 'Done', status: 'completed', planned_end: new Date('2026-12-10'), organization_unit_id: 'u1', submitted_by: null },
  { id: 'a3', plan_no: 'AP-3', title: 'Scheduled', status: 'scheduled', planned_end: new Date('2026-12-20'), organization_unit_id: 'u1', submitted_by: null },
  { id: 'a4', plan_no: 'AP-4', title: 'Waiting', status: 'submitted', planned_end: new Date('2026-12-14'), organization_unit_id: 'u1', submitted_by: 'member-1' },
  { id: 'a5', plan_no: 'AP-5', title: 'Own', status: 'submitted', planned_end: null, organization_unit_id: 'u1', submitted_by: 'manager-1' },
];

describe('buildAuditHome', () => {
  it('splits buckets, maps next actions, applies SoD, overdue and sorting', () => {
    const result = buildAuditHome(rows, today, {
      canManage: true, canVerify: true, canClose: true, userId: 'manager-1',
      allowSelfVerification: () => false,
    });
    expect(result.items.map((item) => [item.code, item.bucket, item.next_action, item.overdue])).toEqual([
      ['AP-4', 'waiting', 'Selesaikan', true],
      ['AP-3', 'todo', 'Submit', false],
      ['AP-1', 'todo', 'Lengkapi rencana', false],
      ['AP-2', 'todo', 'Tutup audit', false],
    ]);
    expect(result.summary).toEqual({ todo: 3, waiting: 1, overdue: 1, total: 4 });
  });

  it('includes own submission only when self verification is allowed', () => {
    const result = buildAuditHome(rows, today, {
      canManage: true, canVerify: true, canClose: true, userId: 'manager-1',
      allowSelfVerification: () => true,
    });
    expect(result.items.map((item) => item.code)).toContain('AP-5');
    expect(result.summary.waiting).toBe(2);
  });
});

describe('HomeService audit work', () => {
  it('returns an auditor audit block and scopes the query to assigned plans', async () => {
    const prisma = {
      corrective_actions: { findMany: vi.fn().mockResolvedValue([]) },
      findings: { findMany: vi.fn().mockResolvedValue([]) },
      audit_plans: {
        findMany: vi.fn().mockResolvedValue([
          { id: 'a3', plan_no: 'AP-3', title: 'Scheduled', status: 'scheduled', planned_end: new Date('2026-12-20'), organization_unit_id: 'u1', audit_executions: null },
        ]),
      },
    } as unknown as PrismaService;
    const config = {
      get: vi.fn(async (key: string) => {
        if (key === 'home.critical_classification_codes') return '';
        if (key === 'verification.allow_self_verification') return false;
        return 7;
      }),
    } as unknown as ConfigService;
    const service = new HomeService(prisma, config, {} as never, {} as never);
    const principal: Principal = {
      userId: 'member-1', username: 'member', sessionId: 's1',
      roleCodes: ['AUDITOR'], permissions: new Set(['audit_plans:read']),
      scope: { kind: 'all' },
    };
    const result = (await service.myWork(principal)) as { audit?: { summary: unknown; items: unknown[] } };
    expect(result.audit?.summary).toEqual({ todo: 1, waiting: 0, overdue: 0, total: 1 });
    expect(result.audit?.items).toHaveLength(1);
    const call = (prisma.audit_plans.findMany as ReturnType<typeof vi.fn>).mock.calls[0][0];
    expect(call.where.AND[1].OR).toEqual([
      { status: { in: ['scheduled', 'in_progress'] }, audit_auditors: { some: { user_id: 'member-1' } } },
    ]);
  });
});
```

- [ ] **Step 2: Run the test and confirm failure**

Run: `pnpm --filter @aims/api test -- src/modules/home/audit-home.spec.ts`
Expected: FAIL — `./audit-home` module or `buildAuditHome` is missing.

- [ ] **Step 3: Implement `audit-home.ts` and wire `HomeService`**

In `audit-home.ts`, implement `buildAuditHome(rows, today, options)`:
- waiting (`submitted`, `verification`): include only when `canVerify`, and `submitted_by !== options.userId || options.allowSelfVerification(organization_unit_id)`; next action `Selesaikan`.
- manager todo: `draft`/`planned`/`rescheduled` only when `canManage`; `completed` only when `canClose`; map actions per spec.
- assigned todo: `scheduled` → `Submit`, `in_progress` → `Lanjutkan checklist`.
- `overdue` is `planned_end` date-only `< today` when status is not `completed`/`closed`/`cancelled`.
- `href = /audit/plans/${id}`; sort overdue first, then `due_date` ascending with null last, then `code`; compute summary from returned items.

In `HomeService`:
- Add `private async auditWork(principal, today)`.
- Return `EMPTY_AUDIT_HOME` when the principal lacks `audit_plans:read`.
- Compute `canManage = permission audit_plans:update`, `canVerify = permission audit_executions:verify`, `canClose = permission audit_plans:close` using `hasPermission(principal, permissionCode(...))`.
- Query `audit_plans` with `AND: [scopeUnitFilter(principal, 'organization_unit_id'), { OR: branches }]`:
  - `canManage`: `{ status: { in: ['draft','planned','rescheduled','scheduled','in_progress', ...(canClose ? ['completed'] : [])] } }`
  - else: `{ status: { in: ['scheduled','in_progress'] }, audit_auditors: { some: { user_id: principal.userId } } }`
  - `canVerify`: add `{ status: { in: ['submitted','verification'] } }`
  - If no branch is possible, return `EMPTY_AUDIT_HOME`.
  - Select `id, plan_no, title, status, planned_end, organization_unit_id, audit_executions: { select: { submitted_by: true } }`; take 100.
- Precompute `allowSelfVerification` for units of waiting rows whose `submitted_by === principal.userId` using `this.config.get('verification.allow_self_verification', unitId)`.
- Flatten rows to `AuditHomePlanRow`; call `buildAuditHome(rows, today.toISOString().slice(0, 10), options)`.
- In `myWork`, add `const audit = await this.auditWork(principal, today);` and return `audit` alongside existing fields. Do not modify existing fields or controller/schema.

- [ ] **Step 4: Run the test and typecheck**

Run: `pnpm --filter @aims/api test -- src/modules/home/audit-home.spec.ts`
Expected: PASS.
Run: `pnpm --filter @aims/api typecheck`
Expected: exit 0.

- [ ] **Step 5: Commit**

```bash
git add apps/api/src/modules/home/audit-home.ts apps/api/src/modules/home/audit-home.spec.ts apps/api/src/modules/home/home.service.ts
git commit -m "feat(api): add audit work block to home my-work"
```

---

### Task 2: Mobile Audit Home model, API, repository and provider

**Files:**
- Create: `lib/data/models/audit_home.dart`
- Modify: `lib/data/api/home_api.dart`
- Modify: `lib/data/repositories/home_repository.dart`
- Modify: `lib/features/home/home_providers.dart`
- Modify: `test/support/fakes.dart`
- Test: `test/data/models/audit_home_test.dart`, `test/data/repositories/home_repository_test.dart`

**Interfaces:**
- Produces:
  - `AuditHomeBucket { todo, waiting }`
  - `AuditHomeItem { id, code, title, status, dueDate, overdue, nextAction, bucket, href }` with `factory AuditHomeItem.fromJson(Map<String, dynamic>)`
  - `AuditHomeSummary { todo, waiting, overdue, total }` with `factory AuditHomeSummary.fromJson(Map<String, dynamic>)`
  - `AuditHome { summary, items }`; `factory AuditHome.fromJson(Map<String, dynamic>)`, `static const empty`, `List<AuditHomeItem> get sortedItems`
  - `HomeApi.myWork() → Future<Map<String, dynamic>>`
  - `HomeRepository.fetchAuditHome() → Future<AuditHome>`
  - `auditHomeProvider = FutureProvider<AuditHome>`
- Test fake: `FakeHomeApi` gains `myWorkResult`, `myWorkError`, `myWorkCalls`.

- [ ] **Step 1: Write failing model and repository tests**

`test/data/models/audit_home_test.dart`:

```dart
test('parses summary, buckets and sorts overdue first', () {
  final work = AuditHome.fromJson({
    'summary': {'todo': 1, 'waiting': 1, 'overdue': 1, 'total': 2},
    'items': [
      {
        'id': 'a1', 'code': 'AP-1', 'title': 'Audit Produksi', 'status': 'scheduled',
        'due_date': '2026-12-20', 'overdue': false, 'next_action': 'Submit',
        'bucket': 'todo', 'href': '/audit/plans/a1',
      },
      {
        'id': 'a2', 'code': 'AP-2', 'title': 'Audit QC', 'status': 'submitted',
        'due_date': '2026-12-14', 'overdue': true, 'next_action': 'Selesaikan',
        'bucket': 'waiting', 'href': '/audit/plans/a2',
      },
    ],
  });
  expect(work.summary.waiting, 1);
  expect(work.items.first.bucket, AuditHomeBucket.todo);
  expect(work.sortedItems.first.code, 'AP-2');
});
```

Add to `test/data/repositories/home_repository_test.dart`:

```dart
test('fetchAuditHome parses the audit block', () async {
  final api = FakeHomeApi()
    ..myWorkResult = {
      'audit': {
        'summary': {'todo': 1, 'waiting': 0, 'overdue': 0, 'total': 1},
        'items': [
          {
            'id': 'a1', 'code': 'AP-1', 'title': 'Audit', 'status': 'scheduled',
            'due_date': null, 'overdue': false, 'next_action': 'Submit',
            'bucket': 'todo', 'href': '/audit/plans/a1',
          },
        ],
      },
    };
  final work = await HomeRepository(api).fetchAuditHome();
  expect(api.myWorkCalls, 1);
  expect(work.items.single.code, 'AP-1');
});
```

- [ ] **Step 2: Run the tests and confirm failure**

Run: `C:/flutter/bin/flutter test test/data/models/audit_home_test.dart test/data/repositories/home_repository_test.dart`
Expected: FAIL — model/API/repository missing.

- [ ] **Step 3: Implement model, API, repository, provider and fake**

- Add `myWork()` to `HomeApi`; `HttpHomeApi.myWork` calls `GET /home/my-work` and returns `response.data ?? const {}`.
- Add `fetchAuditHome()` to `HomeRepository` using `mapDioFailure`; parse `json['audit']` via `AuditHome.fromJson`, returning `AuditHome.empty` when absent.
- Add `auditHomeProvider` in `home_providers.dart` reading `homeRepositoryProvider`.
- Extend `FakeHomeApi` with `Map<String, dynamic> myWorkResult = {'audit': {'summary': {'todo': 0, 'waiting': 0, 'overdue': 0, 'total': 0}, 'items': []}}; Object? myWorkError; int myWorkCalls = 0;`.

- [ ] **Step 4: Run the tests**

Run: `C:/flutter/bin/flutter test test/data/models/audit_home_test.dart test/data/repositories/home_repository_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/models/audit_home.dart lib/data/api/home_api.dart lib/data/repositories/home_repository.dart lib/features/home/home_providers.dart test/support/fakes.dart test/data/models/audit_home_test.dart test/data/repositories/home_repository_test.dart
git commit -m "feat(mobile): load audit home work payload"
```

---

### Task 3: Versioned audit plan draft store and providers

**Files:**
- Create: `lib/features/audits/audit_plan_draft_store.dart`
- Modify: `lib/app/data_providers.dart`
- Test: `test/features/audits/audit_plan_draft_store_test.dart`

**Interfaces:**
- Produces:
  - `AuditPlanDraftAuditor { AuditAuditorDraft draft; String userLabel; String employeeLabel; }` with `toJson`/`fromJson`.
  - `AuditPlanDraftScope { AuditScopeDraft draft; String unitLabel; }` with `toJson`/`fromJson`.
  - `AuditPlanDraftSnapshot` with `version = 1` in JSON; fields `step`, all existing wizard text fields (`title`, `objective`, `auditType`, `riskBasis`, `processImportance`, `previousResults`, `scopeBasis`, `changesAffectingQms`, `auditCriteria`, `location`, `findingTitle`, `findingDescription`), existing lookup selections (`programme`, `unit`, `lead` as `LookupOption?`), `isoVersionId`, `plannedStart`, `plannedEnd`, `scheduleStart`, `scheduleEnd`, `findingDueDate`, `auditors`, `scopes`, `savedAt`; `toJson()`, `static AuditPlanDraftSnapshot? fromJson(Map<String, dynamic>)`.
  - `AuditPlanDraftStore(LocalStore)` with `static const relativePath = 'drafts/audit-plan.json'`, `Future<void> save(AuditPlanDraftSnapshot)`, `Future<AuditPlanDraftSnapshot?> load()`, `Future<void> clear()`.
  - `auditPlanDraftStoreProvider` (`Provider<AuditPlanDraftStore?>`, per current user) and `auditPlanDraftProvider` (`FutureProvider<AuditPlanDraftSnapshot?>`) in `data_providers.dart`.

- [ ] **Step 1: Write failing store tests** in `test/features/audits/audit_plan_draft_store_test.dart`

```dart
test('saves, loads and clears a draft per store', () async {
  final dir = Directory.systemTemp.createTempSync('aims-draft-store');
  addTearDown(() => dir.delete(recursive: true));
  final store = AuditPlanDraftStore(LocalStore(dir));
  await store.save(AuditPlanDraftSnapshot(
    step: 2,
    title: 'Draft audit',
    objective: 'Tujuan',
    auditType: 'internal',
    riskBasis: 'Risiko',
    processImportance: 'Penting',
    previousResults: 'Sebelumnya',
    scopeBasis: 'Scope',
    changesAffectingQms: 'Perubahan',
    auditCriteria: 'Kriteria',
    location: 'Ruang',
    findingTitle: '',
    findingDescription: '',
    programme: const LookupOption(id: 'prg-1', label: 'Programme', raw: {'qms_profile_id': 'qms-1'}),
    unit: null,
    lead: null,
    isoVersionId: 'iso-1',
    plannedStart: DateTime(2026, 12, 16),
    plannedEnd: DateTime(2026, 12, 20),
    scheduleStart: DateTime(2026, 12, 16, 8),
    scheduleEnd: DateTime(2026, 12, 16, 12),
    findingDueDate: null,
    auditors: const [],
    scopes: const [],
  ));
  final loaded = await store.load();
  expect(loaded?.title, 'Draft audit');
  expect(loaded?.step, 2);
  expect(loaded?.programme?.raw['qms_profile_id'], 'qms-1');
  await store.clear();
  expect(await store.load(), isNull);
});

test('returns null for unknown version or malformed JSON', () async {
  final dir = Directory.systemTemp.createTempSync('aims-draft-version');
  addTearDown(() => dir.delete(recursive: true));
  final local = LocalStore(dir);
  final store = AuditPlanDraftStore(local);
  await local.writeJson(AuditPlanDraftStore.relativePath, {'version': 99});
  expect(await store.load(), isNull);
  await local.writeJson(AuditPlanDraftStore.relativePath, {'version': 1, 'step': 'x'});
  expect(await store.load(), isNull);
});
```

- [ ] **Step 2: Run and confirm failure**

Run: `C:/flutter/bin/flutter test test/features/audits/audit_plan_draft_store_test.dart`
Expected: FAIL — store missing.

- [ ] **Step 3: Implement the store and providers**

- Use `LocalStore.writeJson/readJson/delete`; save/load catch all errors and `load()` returns `null` for missing file, unknown version, or parse/shape errors.
- Save writes `{...snapshot.toJson(), 'saved_at': DateTime.now().toUtc().toIso8601String()}`.
- Serialize `LookupOption` as `{id, label, subtitle, raw}` and dates as ISO strings; rebuild `AuditAuditorDraft`/`AuditScopeDraft` with labels.
- Providers:
  ```dart
  final auditPlanDraftStoreProvider = Provider<AuditPlanDraftStore?>((ref) {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return null;
    return AuditPlanDraftStore(ref.watch(userStorageProvider).forUser(userId));
  });
  final auditPlanDraftProvider = FutureProvider<AuditPlanDraftSnapshot?>((ref) async {
    final store = ref.watch(auditPlanDraftStoreProvider);
    return store == null ? null : store.load();
  });
  ```

- [ ] **Step 4: Run the tests**

Run: `C:/flutter/bin/flutter test test/features/audits/audit_plan_draft_store_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/audits/audit_plan_draft_store.dart lib/app/data_providers.dart test/features/audits/audit_plan_draft_store_test.dart
git commit -m "feat(mobile): add audit plan draft store"
```

---

### Task 4: Audit Home screen for single-module Audit users

**Files:**
- Create: `lib/features/home/audit_home_screen.dart`
- Modify: `lib/features/home/home_screen.dart`
- Test: `test/features/home/home_screen_test.dart`

**Interfaces:**
- Consumes: `auditHomeProvider`, `auditPlanDraftProvider`, `auditPlanDraftStoreProvider`, `can(profile, 'audit_plans:create')`.
- Produces: `class AuditHomeScreen extends ConsumerStatefulWidget`; `HomeScreen` returns `const AuditHomeScreen()` only when `accessibleModulesProvider` is exactly `[MobileModule.audit]`; other users keep existing hub.

- [ ] **Step 1: Write failing widget tests** in `test/features/home/home_screen_test.dart`

Extend `pumpHome` with optional `AuditHome? auditHome`, `AuditPlanDraftStore? draftStore`, and routes `/audits/new` (`Text('wizard')`). Override `auditHomeProvider` with `(ref) async => auditHome ?? AuditHome.empty()` and `auditPlanDraftStoreProvider` with value when provided. In the test file, add local helpers `auditItemFixture(...)`, `auditHomeFixture(...)`, an `auditorProfile` (`roles: ['AUDITOR']`, `permissions: ['audit_plans:read']`), and give `auditManagerProfile` permission `audit_plans:create` so the create FAB is testable. Add tests:

```dart
testWidgets('manager sees audit summary, filters and create action', (tester) async {
  await pumpHome(
    tester,
    session: SessionAuthenticated(profile: auditManagerProfile),
    auditHome: auditHomeFixture(
      todo: 2, waiting: 1, overdue: 1,
      items: [
        auditItemFixture(id: 'a1', code: 'AP-4', bucket: AuditHomeBucket.todo, status: 'scheduled'),
        auditItemFixture(id: 'a2', code: 'AP-3', bucket: AuditHomeBucket.waiting, status: 'submitted'),
        auditItemFixture(id: 'a3', code: 'AP-2', bucket: AuditHomeBucket.todo, status: 'in_progress', overdue: true),
      ],
    ),
  );
  expect(find.text('Audit Internal'), findsOneWidget);
  expect(find.text('Perlu dikerjakan (2)'), findsOneWidget);
  expect(find.text('Menunggu diselesaikan (1)'), findsOneWidget);
  expect(find.text('Terlambat (1)'), findsOneWidget);
  expect(find.text('Rencana baru'), findsOneWidget);
  expect(find.text('AP-4'), findsOneWidget);
  await tester.tap(find.text('Terlambat (1)'));
  await tester.pumpAndSettle();
  expect(find.text('AP-2'), findsOneWidget);
  expect(find.text('AP-4'), findsNothing);
  await tester.tap(find.text('Menunggu diselesaikan (1)'));
  await tester.pumpAndSettle();
  expect(find.text('AP-3'), findsOneWidget);
  expect(find.text('AP-2'), findsNothing);
});

testWidgets('auditor has no create FAB and can open all audits', (tester) async {
  await pumpHome(
    tester,
    session: SessionAuthenticated(profile: auditorProfile),
    auditHome: auditHomeFixture(
      todo: 1,
      items: [auditItemFixture(id: 'a1', code: 'AP-1', status: 'scheduled')],
    ),
  );
  expect(find.text('Rencana baru'), findsNothing);
  expect(find.text('AP-1'), findsOneWidget);
  await tester.tap(find.text('Lihat semua audit'));
  await tester.pumpAndSettle();
  expect(find.text('audits'), findsOneWidget);
});
```

Add tests for: draft card discarded via store and card disappears; draft card `Lanjutkan` opens `wizard`; empty payload shows `Belum ada audit yang perlu ditindaklanjuti.`; existing admin/role-union legacy hub tests remain passing. Replace the old `auditManagerProfile` module-badge test with the manager Audit Home test.

- [ ] **Step 2: Run and confirm failure**

Run: `C:/flutter/bin/flutter test test/features/home/home_screen_test.dart`
Expected: FAIL — `AuditHomeScreen`/providers missing or manager still shows legacy hub.

- [ ] **Step 3: Implement `AuditHomeScreen` and dispatch**

- `Scaffold` with AppBar `Audit Internal`, RefreshIndicator, loading state, error state with retry, empty state.
- Filter state (`all`, `todo`, `waiting`, `overdue`); chips with keys `audit-filter-all/todo/waiting/overdue` and labels from summary; list uses `sortedItems` for `all` and filters without duplicating; cards use `StatusBadge`, due/overdue text, `nextAction`, key `audit-item-${item.id}`, tap opens `/audits/${item.id}`.
- Draft card watches `auditPlanDraftProvider`; key `audit-draft-card`; text `Draft Rencana Audit`, `Langkah X/3`, buttons `Lanjutkan` (push `/audits/new`) and `Buang` (clear store, invalidate provider). After returning from wizard invalidate `auditHomeProvider` and `auditPlanDraftProvider`.
- Manager FAB `Rencana baru` only when `can(profile, 'audit_plans:create')`, key `audit-new-plan`.
- Bottom `Lihat semua audit` opens `/audits`.
- `HomeScreen.build`: before existing `visible` logic, if accessible modules is exactly `[MobileModule.audit]`, return `const AuditHomeScreen()`; otherwise keep existing legacy hub untouched.

- [ ] **Step 4: Run the tests**

Run: `C:/flutter/bin/flutter test test/features/home/home_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/home/audit_home_screen.dart lib/features/home/home_screen.dart test/features/home/home_screen_test.dart
git commit -m "feat(mobile): add audit home work queue"
```

---

### Task 5: Let Beranda open Audit Home

**Files:**
- Modify: `lib/app/router.dart`
- Test: `test/app/router_test.dart`

**Interfaces:**
- Consumes: `AuditHomeScreen` via `/home`; no API change.

- [ ] **Step 1: Write the failing router test**

Add overrides in `_container` for `auditHomeProvider` (empty) and `auditPlanDraftProvider` (`null`), then add:

```dart
testWidgets('single-module audit user opens Beranda as Audit Home', (tester) async {
  final container = _container();
  addTearDown(container.dispose);
  await _pump(tester, container);
  container.read(routerProvider).go('/home');
  await tester.pumpAndSettle();
  expect(find.text('Audit Internal'), findsOneWidget);
  expect(find.text('Belum ada audit yang perlu ditindaklanjuti.'), findsOneWidget);
  expect(find.text('Audit Saya'), findsNothing);
});
```

- [ ] **Step 2: Run and confirm failure**

Run: `C:/flutter/bin/flutter test test/app/router_test.dart`
Expected: FAIL — `/home` redirects to `/audits`.

- [ ] **Step 3: Remove the `/home` route redirect**

Keep the global splash/login landing redirect (`landing() ?? '/home'`). Delete only the `redirect: (context, state) => landing(),` line from the `/home` `GoRoute`.

- [ ] **Step 4: Run the tests**

Run: `C:/flutter/bin/flutter test test/app/router_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/app/router.dart test/app/router_test.dart
git commit -m "fix(mobile): open audit home from beranda"
```

---

### Task 6: Restore, save and clear the wizard draft

**Files:**
- Modify: `lib/features/audits/audit_plan_wizard_screen.dart`
- Test: `test/features/audits/audit_plan_wizard_test.dart`

**Interfaces:**
- Consumes: `auditPlanDraftStoreProvider`, `AuditPlanDraftSnapshot`, `AuditPlanDraftAuditor`, `AuditPlanDraftScope`.
- No constructor change; store is read from the provider.

- [ ] **Step 1: Write failing wizard tests**

Add a `_MemoryDraftStore extends AuditPlanDraftStore` in the test (in-memory `AuditPlanDraftSnapshot? _value` overriding `save/load/clear`) and optional `store` parameter on `pumpWizard` that overrides `auditPlanDraftStoreProvider`. Add tests asserting:

```dart
// restore
expect(find.text('Draft dipulihkan'), findsOneWidget);
expect(find.text('02 / 03'), findsOneWidget);
expect(tester.widget<TextField>(find.byKey(const Key('audit-title'))).controller!.text, 'Draft audit');
// discard
await tester.tap(find.text('Buang draft'));
await tester.pumpAndSettle();
expect(await store.load(), isNull);
expect(find.text('01 / 03'), findsOneWidget);
// autosave after debounce
await tester.enterText(find.byKey(const Key('audit-title')), 'Judul draft');
await tester.pump(const Duration(milliseconds: 600));
expect((await store.load())?.title, 'Judul draft');
// successful create clears; failure keeps
expect(api.createdPlans, 1);
expect(await store.load(), isNull);
```

Use `draftSnapshotFixture` with restored step 2, programme, title, auditor label and scope label. For success/failure tests, reach step 3, pump 600 ms so the draft exists, then tap `Simpan` (with `api.failScheduleOnce = true` for failure) and assert the store result.

- [ ] **Step 2: Run and confirm failure**

Run: `C:/flutter/bin/flutter test test/features/audits/audit_plan_wizard_test.dart`
Expected: FAIL — no banner, restore, autosave, or clear.

- [ ] **Step 3: Integrate the draft store in the wizard**

- State: `Timer? _saveTimer`, `bool _draftLoaded = false`, `bool _draftActive = true`, `bool _draftRestored = false`.
- Add `_FieldChanged` listeners to all existing text controllers; listeners call `_scheduleDraftSave()` only when `_draftLoaded`.
- `_restoreDraft()` in `initState` loads the store once; apply snapshot fields/controllers/lookups/entries/dates/step; set `_draftRestored = true`, `_draftLoaded = true`; on null/failure set `_draftLoaded = true` without banner.
- `_snapshot()` builds `AuditPlanDraftSnapshot` from current wizard state; `_hasDraftContent()` ignores the default `auditType` and returns false for a completely untouched step-1 form.
- `_scheduleDraftSave()` debounces 500 ms; `_saveDraftNow()` skips when inactive/unloaded/empty and swallows store errors. Call save scheduling from `_next`, `_back`, picker methods, date pickers, add auditor/scope, and add `_removeAuditor(index)`/`_removeScope(index)` replacing inline remove callbacks.
- `dispose`: cancel timer, save snapshot before disposing controllers when active/loaded/non-empty.
- Banner `Draft dipulihkan` + `Buang draft` at top of wizard content; `_discardDraft()` clears store, resets controllers/lookups/entries/dates/step to initial defaults, disables restore without writing during reset.
- Successful create/resume: set `_draftActive = false` and cancel timer before `await store?.clear()`, then pop. On failure keep active, schedule save, and preserve existing error handling/retry.
- Do not alter existing validation, fields, or submit behavior.

- [ ] **Step 4: Run the wizard tests**

Run: `C:/flutter/bin/flutter test test/features/audits/audit_plan_wizard_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/audits/audit_plan_wizard_screen.dart test/features/audits/audit_plan_wizard_test.dart
git commit -m "feat(mobile): persist and restore audit plan draft"
```

---

### Task 7: Full verification, device check and docs

**Files:**
- Modify: `README.md` (short Home Audit + draft note)

- [ ] **Step 1: Run the full mobile gate**

Run: `C:/flutter/bin/flutter analyze`
Expected: no issues.
Run: `C:/flutter/bin/flutter test`
Expected: all tests pass.

- [ ] **Step 2: Run the API gate**

Run: `cd D:/Projects/panen/aims && pnpm --filter @aims/api test -- src/modules/home/audit-home.spec.ts`
Expected: PASS.
Run: `pnpm --filter @aims/api test`
Expected: 0 failures (record any pre-existing e2e skips/env failures separately).
Run: `pnpm --filter @aims/api typecheck`
Expected: exit 0.

- [ ] **Step 3: Build and install the APK**

Run:
```bash
GRADLE_USER_HOME=D:/gradle-home TEMP=D:/tmp TMP=D:/tmp bash tool/build_release.sh
D:/platform-tools/adb.exe -s c320a869 install -r build/app/outputs/flutter-apk/aims-mobile-1.0.0+6.apk
```
Expected: build succeeds and install reports Success.

- [ ] **Step 4: Verify on tablet**

1. Backend must serve the new `audit` block in `/home/my-work`; if the running API does not, sync/build the changed API files on the server first.
2. Create one audit in `Produksi Inject` with status `scheduled`/`in_progress` assigned to `demo.audit.member` (current demo data has none) if needed.
3. Login `demo.audit.manager`: tap Beranda; confirm summary counts, filter chips, work queue, `Rencana baru`, and `Lihat semua audit`.
4. Login `demo.audit.member`: Beranda shows assigned audit(s), no `Rencana baru`, no `Selesaikan`/`Tutup`; tap a card opens the audit detail.
5. Open `Rencana baru`, fill fields/step, close/reopen app; confirm `Draft dipulihkan` on wizard and draft card on Home. Create successfully; confirm draft gone. Test `Buang draft` resets the wizard.
6. Confirm an admin/multi-module account still sees the old module hub (not Audit Home).

- [ ] **Step 5: Update docs and commit**

Add a concise README note for Audit Home behavior and draft persistence, then:

```bash
git add README.md
git commit -m "docs: document audit home and draft persistence"
```
