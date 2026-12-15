# Audit → CAPA Workflow Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Link an audit plan to a finding at creation, show linked findings/CAPA on the audit detail, group CAPA by source, and make manager verification a two-choice action.

**Architecture:** The finding is created in the same database transaction as the audit plan and linked through the existing `finding_source_links` row (`source_type = 'audit_plan'`). Audit, finding, and CAPA keep separate workflows; the UI displays each backend status rather than copying status between them. Mobile changes stay in the existing audit/CAPA feature folders.

**Tech Stack:** NestJS + Prisma + Vitest (API); Flutter + Riverpod + go_router (mobile).

**Spec:** `docs/superpowers/specs/2026-12-14-audit-capa-workflow-design.md`

## Global Constraints

- One additive migration: `20261215000000_finding_audit_plan_source` allows `audit_plan` in the `finding_source_links.source_type` check constraint (the table exists).
- No new role; `AUDIT_MANAGER` verifies. `AUDIT_VERIFIER` stays but is unused in the demo.
- No hard deletes. No push/websocket. No auto-created CAPA record.
- Keep the warm editorial theme and the existing card/notch style.
- Mobile release stays `1.0.0+6` until the final verification task.
- Commit/push `main` only after the plan is approved and each task passes its tests.
- Run API commands in `Z:/aims/aims`; run mobile commands in `D:/Projects/panen/aims_mobile`.
- Provisional commits `bb693a7` and `4048653` stay until Task 7 changes the verification UX.

## Review Focus

- A finding created with an audit plan from another organization unit must return 404, not leak the plan.
- A finding linked both directly to the plan and through an execution response must appear once in the audit detail.
- CAPA with a missing/unknown source must still appear under **Semua**; the source filters must not hide it.
- If `begin_verification` succeeds and `verify` fails, the UI must refresh to the verification state instead of showing Diajukan.
- Creating a plan and its finding must be atomic; a failed finding insert must not leave a plan behind.

---

### Task 1: Create a plan and its finding atomically

**Files:**
- Modify: `apps/api/src/modules/audits/audit.schema.ts`
- Modify: `apps/api/src/modules/audits/audit-plan.service.ts`
- Modify: `apps/api/test/support/quality-fixture.ts`
- Test: `apps/api/test/phase4-audit.e2e.spec.ts`

**Interfaces:**
- Consumes: `FindingService.createWithin(client, principal, input)` and `FindingSource`.
- Produces: `CreateAuditPlanInput.finding?: { title: string; description: string; due_date?: string }`.
- Produces: `QualityFixture.programId`, `QualityFixture.planPayload(suffix, extra)`, and
  `QualityFixture.draftPlan(suffix, extra)`.
- Produces: `GET /audit-plans/:id` `findings[]` includes directly linked findings.

- [ ] **Step 1: Extend the e2e fixture for the required plan fields**

Add `programId = '';` to `QualityFixture`, create an audit program in `seedIso` with
`h.prisma.audit_programs.create({ data: { code: \`${h.runId}-AP\`, name: 'Audit program uji', qms_profile_id: this.qmsProfileId } })`,
and add:

```ts
planPayload(suffix: string, extra: Record<string, unknown> = {}) {
  return {
    audit_program_id: this.programId,
    title: `Audit ${suffix}`,
    objective: 'Memastikan proses produksi memenuhi persyaratan ISO 9001.',
    audit_type: 'internal',
    organization_unit_id: this.unitA,
    planned_start: '2026-10-01',
    planned_end: '2026-10-31',
    lead_auditor_user_id: this.auditor.id,
    risk_basis: 'Risiko kebocoran dan keluhan pelanggan pada proses produksi.',
    process_importance: 'Proses inti yang memengaruhi mutu produk.',
    previous_results_summary: 'Temuan sebelumnya sudah ditindaklanjuti.',
    scope_basis: 'Lingkup proses produksi dan kontrol mutu.',
    changes_affecting_qms: 'Tidak ada perubahan signifikan pada QMS.',
    audit_criteria: 'ISO 9001:2015 dan prosedur internal perusahaan.',
    ...extra,
  };
}

async draftPlan(suffix: string, extra: Record<string, unknown> = {}) {
  return this.ok(this.manager, 'POST', '/audit-plans', this.planPayload(suffix, extra));
}
```

Change `scheduledPlan` to start with `const plan = await this.draftPlan(suffix, { organization_unit_id: unit });`.
Replace the existing minimal `POST /audit-plans` calls in `phase4-audit.e2e.spec.ts` with
`f.draftPlan(...)`.

- [ ] **Step 2: Write the failing e2e test**

Add to `describe('plan setup')` in `phase4-audit.e2e.spec.ts`:

```ts
it('creates a linked finding with the plan and returns it in the detail', async () => {
  const plan = await f.draftPlan('LINK', {
    finding: {
      title: 'Kebocoran line 2',
      description: 'Kebocoran berulang pada shift malam.',
      due_date: '2026-12-31',
    },
  });
  const detail = await f.ok(f.manager, 'GET', `/audit-plans/${plan.id}`);
  const source = await f.h.prisma.finding_source_links.findFirstOrThrow({
    where: { finding_id: detail.findings[0].id },
  });

  expect(detail.findings).toHaveLength(1);
  expect(detail.findings[0]).toMatchObject({
    title: 'Kebocoran line 2',
    status: 'open',
  });
  expect(source).toMatchObject({
    source_type: 'audit_plan',
    source_id: plan.id,
  });
});

it('rejects a finding on a plan outside the caller scope', async () => {
  const response = await f.api(f.manager, 'POST', '/audit-plans', {
    ...f.planPayload('OUT'),
    organization_unit_id: f.unitB,
    finding: { title: 'x', description: 'x' },
  });
  const leftBehind = await f.h.prisma.audit_plans.count({
    where: { title: 'Audit OUT' },
  });

  expect(response.statusCode).toBe(404);
  expect(leftBehind).toBe(0);
});

it('does not duplicate a finding linked through both the plan and an execution', async () => {
  const audit = await f.startedAudit('DEDUPE');
  const findingId = await f.findingFrom(audit.itemIds[0]);
  await f.h.prisma.finding_source_links.create({
    data: {
      finding_id: findingId,
      source_type: 'audit_plan',
      source_id: audit.planId,
    },
  });
  const detail = await f.ok(f.manager, 'GET', `/audit-plans/${audit.planId}`);

  expect(detail.findings.filter((row: { id: string }) => row.id === findingId)).toHaveLength(1);
});
```

- [ ] **Step 3: Run it and confirm it fails**

Run: `pnpm --filter @aims/api test -- test/phase4-audit.e2e.spec.ts`
Expected: FAIL — `finding` is stripped/ignored and `detail.findings` is empty.

- [ ] **Step 4: Add the schema field**

In `audit.schema.ts` add to `createAuditPlanSchema`:

```ts
finding: z
  .object({
    title: nameField,
    description: z.string().trim().min(1).max(4000),
    due_date: optionalDateField,
  })
  .optional(),
```

- [ ] **Step 5: Create the finding inside the plan transaction**

In `AuditPlanService`, inject `private readonly findings: FindingService`. After the plan is
created and its workflow starts, inside the same transaction:

```ts
if (input.finding) {
  await this.findings.createWithin(transaction, principal, {
    title: input.finding.title,
    description: input.finding.description,
    organizationUnitId: created.organization_unit_id!,
    dueDate: input.finding.due_date ? new Date(input.finding.due_date) : null,
    source: {
      sourceType: SOURCE_TYPE.AUDIT_PLAN,
      sourceModule: SOURCE_MODULE.AUDIT,
      sourceId: plan.id,
    },
  });
}
```

Add `SOURCE_TYPE.AUDIT_PLAN = 'audit_plan'` to `finding.constants.ts`.

When `input.finding` is present, also require `findings:create` before the transaction:
`requirePermission(principal, permissionCode('findings', 'create'))`.

- [ ] **Step 6: Include directly linked findings in the detail**

In `AuditPlanService.detail`, after the existing execution-linked findings query, add:

```ts
const linked = await this.prisma.findings.findMany({
  where: {
    finding_source_links: {
      some: { source_type: 'audit_plan', source_id: id },
    },
  },
  select: {
    id: true,
    finding_no: true,
    title: true,
    status: true,
    due_date: true,
    corrective_actions: {
      select: { id: true, action_no: true, title: true, status: true, due_date: true },
    },
  },
});
```

Merge with the execution-linked findings and dedupe by `id` before returning.

- [ ] **Step 7: Run the test**

Run: `pnpm --filter @aims/api test -- test/phase4-audit.e2e.spec.ts`
Expected: PASS.

- [ ] **Step 8: Commit**

```bash
git add apps/api/src/modules/audits apps/api/src/modules/findings/finding.constants.ts apps/api/test/phase4-audit.e2e.spec.ts apps/api/test/support/quality-fixture.ts
git commit -m "feat(api): create a finding with an audit plan"
```

---

### Task 2: Expose source and status on the CAPA list

**Files:**
- Modify: `apps/api/src/modules/findings/finding.constants.ts`
- Modify: `apps/api/src/modules/findings/finding.schema.ts`
- Modify: `apps/api/src/modules/findings/capa.service.ts`
- Test: `apps/api/test/phase4-findings.e2e.spec.ts`

**Interfaces:**
- Produces: `ListCapasQuery.source_module?: 'audit' | '5s' | 'p3' | 'manual'`.
- Produces: CAPA rows with `source_module`, `finding_status`, `audit_plan_no`, `audit_plan_status`.

- [ ] **Step 1: Write the failing e2e test**

```ts
it('groups CAPA by source and exposes the linked audit status', async () => {
  const plan = await f.draftPlan('CAPA-SRC', {
    finding: { title: 'Temuan audit', description: 'Deskripsi temuan audit' },
  });
  const detail = await f.ok(f.manager, 'GET', `/audit-plans/${plan.id}`);
  const findingId = detail.findings[0].id;
  await f.ok(f.manager, 'POST', `/findings/${findingId}/transitions/assign`, {
    assignee_user_id: f.owner.id,
  });
  const capaId = await createCapa(findingId);
  const manualFinding = await f.findingAssigned('CAPA-SRC');
  const manualCapaId = await createCapa(manualFinding);
  const auditRows = await f.ok(f.manager, 'GET', '/corrective-actions?source_module=audit');
  const manualRows = await f.ok(f.manager, 'GET', '/corrective-actions?source_module=manual');
  const allRows = await f.ok(f.manager, 'GET', '/corrective-actions');

  const row = auditRows.items.find((item: { id: string }) => item.id === capaId);
  expect(row).toMatchObject({
    source_module: 'audit',
    finding_status: 'assigned',
    audit_plan_no: plan.plan_no,
    audit_plan_status: 'draft',
  });
  expect(manualRows.items.map((item: { id: string }) => item.id)).not.toContain(capaId);
  expect(allRows.items.map((item: { id: string }) => item.id)).toEqual(
    expect.arrayContaining([capaId, manualCapaId]),
  );
});
```

- [ ] **Step 2: Run it and confirm it fails**

Run: `pnpm --filter @aims/api test -- test/phase4-findings.e2e.spec.ts`
Expected: FAIL — the filter is ignored and the new fields are absent.

- [ ] **Step 3: Add the filter and response fields**

Add `FIVE_S: '5s'` to `SOURCE_MODULE`. Add `source_module: z.string().trim().max(50).optional()` to
`listCapasSchema`. In `CapaService.list`, include `findings` with `status`, `source_module`, and
`finding_source_links`; resolve audit plan ids in one follow-up query and map each row:

```ts
{
  ...row,
  source_module: row.findings?.source_module ?? null,
  finding_status: row.findings?.status ?? null,
  audit_plan_no: plan?.plan_no ?? null,
  audit_plan_status: plan?.status ?? null,
}
```

Apply the Prisma filter `findings: { source_module: query.source_module }` when the query is set.

- [ ] **Step 4: Run the test**

Run: `pnpm --filter @aims/api test -- test/phase4-findings.e2e.spec.ts`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/api/src/modules/findings apps/api/test/phase4-findings.e2e.spec.ts
git commit -m "feat(api): expose CAPA source and linked status"
```

---

### Task 3: Mobile models and API for linked findings/CAPA

**Files:**
- Modify: `lib/data/models/finding.dart`
- Modify: `lib/data/models/audit_plan_draft.dart`
- Modify: `lib/data/models/audit_plan.dart`
- Modify: `lib/data/models/capa_summary.dart`
- Modify: `lib/data/api/finding_api.dart`
- Modify: `lib/data/repositories/finding_repository.dart`
- Modify: `lib/data/api/capa_api.dart`
- Modify: `lib/data/repositories/capa_repository.dart`
- Test: `test/data/models/finding_test.dart`, `test/data/models/capa_summary_test.dart`,
  `test/data/repositories/capa_repository_test.dart`

**Interfaces:**
- Produces: `FindingDraft.organizationUnitId`, `FindingDraft.auditPlanId` (optional).
- Produces: `FindingApi.create(FindingDraft draft)` → `POST /findings`.
- Produces: `AuditPlanDraft.finding` → serialized as `finding` in `POST /audit-plans`.
- Produces: `CapaSummary.sourceModule`, `findingStatus`, `auditPlanNo`, `auditPlanStatus`.
- Produces: `CapaApi.list({String? sourceModule})`.

- [ ] **Step 1: Write failing model tests**

```dart
test('a finding draft carries its audit plan link', () {
  const draft = FindingDraft(
    title: 'Temuan',
    description: 'Deskripsi',
    organizationUnitId: 'u1',
    auditPlanId: 'p1',
  );
  expect(draft.toJson(), {
    'title': 'Temuan',
    'description': 'Deskripsi',
    'organization_unit_id': 'u1',
    'audit_plan_id': 'p1',
  });
});

test('a CAPA row parses its source and audit status', () {
  final row = CapaSummary.fromJson({
    'id': 'c1',
    'action_no': 'CAPA-1',
    'finding_id': 'f1',
    'title': 'Perbaikan',
    'status': 'open',
    'source_module': 'audit',
    'finding_status': 'open',
    'audit_plan_no': 'AP-1',
    'audit_plan_status': 'submitted',
  });
  expect(row.sourceModule, 'audit');
  expect(row.auditPlanStatus, 'submitted');
});
```

- [ ] **Step 2: Run and confirm they fail**

Run: `C:/flutter/bin/flutter test test/data/models/finding_test.dart test/data/models/capa_summary_test.dart`
Expected: compile error — fields do not exist.

- [ ] **Step 3: Add the fields and API methods**

Add the optional fields to `FindingDraft.toJson`, `AuditPlanDraft.toJson`, and `CapaSummary`.
`FindingApi.create` posts `draft.toJson()` to `/findings`. `CapaApi.list` sends
`source_module` when non-null. Parse the new CAPA fields in `CapaSummary.fromJson`.

- [ ] **Step 4: Run the model and repository tests**

Run: `C:/flutter/bin/flutter test test/data/models test/data/repositories`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data test/data
git commit -m "feat(mobile): model linked findings and CAPA sources"
```

---

### Task 4: Optional finding section in the plan wizard

**Files:**
- Modify: `lib/features/audits/audit_plan_wizard_screen.dart`
- Test: `test/features/audits/audit_plan_wizard_test.dart`

**Interfaces:**
- Consumes: `AuditPlanDraft.finding`.
- Produces: `_planDraft()` includes the finding only when title and description are filled.

- [ ] **Step 1: Write the failing wizard test**

Pump the wizard, fill the required plan fields, open step 3, fill `Temuan` title and description,
submit, and assert `api.lastPlanDraft!.finding` has the values and due date.

- [ ] **Step 2: Run and confirm it fails**

Run: `C:/flutter/bin/flutter test test/features/audits/audit_plan_wizard_test.dart`
Expected: FAIL — no finding fields or payload.

- [ ] **Step 3: Add the fields and section**

Add controllers `_findingTitle`, `_findingDescription`, `_findingDueDate` (nullable DateTime).
Render a `_EntryCard` titled **Temuan (opsional)** in `_stepThree()` with two text fields and a date
picker. In `_planDraft()`:

```dart
finding: _findingTitle.text.trim().isEmpty || _findingDescription.text.trim().isEmpty
    ? null
    : FindingDraft(
        title: _findingTitle.text.trim(),
        description: _findingDescription.text.trim(),
        dueDate: _findingDueDate == null ? null : _isoDate(_findingDueDate!),
      ),
```

- [ ] **Step 4: Run the test**

Run: `C:/flutter/bin/flutter test test/features/audits/audit_plan_wizard_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/audits/audit_plan_wizard_screen.dart test/features/audits/audit_plan_wizard_test.dart
git commit -m "feat(mobile): attach a finding when creating an audit plan"
```

---

### Task 5: Show linked findings and CAPA on the audit detail

**Files:**
- Modify: `lib/data/models/audit_plan.dart`
- Modify: `lib/features/audits/audit_detail_screen.dart`
- Test: `test/data/models/audit_plan_test.dart`, `test/features/audits/audit_detail_screen_test.dart`

**Interfaces:**
- Produces: `PlanFindingRef.correctiveActions` (`List<PlanCapaRef>`), `PlanFindingRef.dueDate`.
- Consumes: Task 1's `findings[]` response.

- [ ] **Step 1: Write the failing model test**

Parse a plan detail whose `findings[0].corrective_actions` has one row; expect
`plan.findings.single.correctiveActions.single.status == 'open'`.

- [ ] **Step 2: Run and confirm it fails**

Run: `C:/flutter/bin/flutter test test/data/models/audit_plan_test.dart`
Expected: compile error.

- [ ] **Step 3: Add the model and the cards**

Add `PlanCapaRef` and `correctiveActions` to `PlanFindingRef`. In the audit detail Temuan section,
render a card per finding with a status badge, the CAPA count/status, and an `InkWell` that pushes
`/capa/findings/:id`.

- [ ] **Step 4: Run the tests**

Run: `C:/flutter/bin/flutter test test/data/models/audit_plan_test.dart test/features/audits/audit_detail_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/models/audit_plan.dart lib/features/audits/audit_detail_screen.dart test/data/models/audit_plan_test.dart test/features/audits/audit_detail_screen_test.dart
git commit -m "feat(mobile): show linked findings and CAPA on audit detail"
```

---

### Task 6: CAPA source filters

**Files:**
- Modify: `lib/features/capa/capa_list_screen.dart`
- Modify: `lib/features/capa/capa_list_controller.dart`
- Modify: `lib/features/capa/widgets/capa_card.dart`
- Modify: `test/support/fakes.dart`
- Test: `test/features/capa/capa_list_controller_test.dart`,
  `test/features/capa/capa_card_test.dart`

**Interfaces:**
- Consumes: `CapaApi.list(sourceModule:)` and the new `CapaSummary` fields from Task 3.
- Produces: `CapaListController.setSource(String? source)`.
- Produces: source chips `Semua`, `Audit`, `5S`, `P3`.

- [ ] **Step 1: Write the failing controller test**

```dart
test('selecting a source refetches with that source', () async {
  await container.read(capaListControllerProvider.future);
  await container.read(capaListControllerProvider.notifier).setSource('audit');
  expect(api.lastSourceModule, 'audit');
});
```

- [ ] **Step 2: Run and confirm it fails**

Run: `C:/flutter/bin/flutter test test/features/capa/capa_list_controller_test.dart`
Expected: compile error — `setSource` does not exist.

- [ ] **Step 3: Add the filter state and UI**

Store `sourceModule` in `CapaListState`. `setSource` updates it and calls `refresh()`; the repository
passes it to the API. When a source is selected, bypass the list cache (fetch and do not overwrite
the unfiltered cache), so reopening the app never shows a filtered list under **Semua**. Add a
`ChoiceChip` row above the status tabs. In `CapaCard`, show `sourceModule` and `findingStatus`; for
audit rows also show `auditPlanNo`/`auditPlanStatus`.

- [ ] **Step 4: Run the tests**

Run: `C:/flutter/bin/flutter test test/features/capa`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/capa lib/data/api/capa_api.dart lib/data/repositories/capa_repository.dart test/features/capa
git commit -m "feat(mobile): filter CAPA by source"
```

---

### Task 7: Two-choice manager verification

**Files:**
- Modify: `lib/features/audits/audit_detail_controller.dart`
- Modify: `lib/features/audits/audit_detail_screen.dart`
- Modify: `test/support/fakes.dart`
- Test: `test/features/audits/audit_detail_controller_test.dart`

**Interfaces:**
- Produces: `AuditDetailController.approve()` and `reject(String comment)`.
- Approve chains `begin_verification` → `verify` when the plan is `submitted`.
- Reject chains `begin_verification` → `reject` when the plan is `submitted`.
- Produces: `FakeAuditPlanApi.transitionErrors` (a per-action map) for partial-chain tests.

- [ ] **Step 1: Write the failing controller tests**

```dart
test('approve chains begin_verification and verify', () async {
  api.detailResult = detailFixture(status: 'submitted', actions: ['begin_verification']);
  await container.read(auditDetailControllerProvider('p1').future);
  api.detailResult = detailFixture(status: 'verification', actions: ['verify', 'reject']);

  expect(await controller.approve(), isTrue);
  expect(api.transitions, ['begin_verification', 'verify']);
});

test('a failed verify refreshes to the verification state', () async {
  api.detailResult = detailFixture(status: 'submitted', actions: ['begin_verification']);
  await container.read(auditDetailControllerProvider('p1').future);
  api.detailResult = detailFixture(status: 'verification', actions: ['verify', 'reject']);
  api.transitionErrors['verify'] = const AppFailure(message: 'Server menolak verifikasi.');

  expect(await controller.approve(), isFalse);
  final state = container.read(auditDetailControllerProvider('p1')).value!;
  expect(state.plan.summary.status, 'verification');
  expect(state.canVerify, isTrue);
});
```

- [ ] **Step 2: Run and confirm it fails**

Run: `C:/flutter/bin/flutter test test/features/audits/audit_detail_controller_test.dart`
Expected: compile error — `approve` does not exist.

- [ ] **Step 3: Implement the chain and remove the intermediate button**

Add `final Map<String, Object?> transitionErrors = {};` to `FakeAuditPlanApi` and throw
`transitionErrors[action]` before the existing `transitionError` check.

`approve()`: if the plan is `submitted`, call `transition('begin_verification')`, then
`transition('verify')`; if the plan is `verification`, call `transition('verify')` only.
`reject(comment)`: same with `reject`. On a second-call failure, call `refresh()` before returning
false. In `_ActionBar`, show Setujui/Tolak for `submitted` and `verification`; remove
**Mulai Verifikasi**. Keep **Tutup Audit** for `completed`.

- [ ] **Step 4: Run the tests**

Run: `C:/flutter/bin/flutter test test/features/audits`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/audits test/features/audits
git commit -m "feat(mobile): make manager verification approve or reject"
```

---

### Task 8: Demo seed, docs, and device verification

**Files:**
- Modify: `tool/seed_demo_divisions.mjs`
- Modify: `tool/seed_demo_divisions.test.mjs`
- Modify: `README.md`
- Modify: `docs/superpowers/specs/2026-12-14-mobile-crud-division-demo-design.md`

- [ ] **Step 1: Add a linked finding to the demo audit**

In `ensureDemoRecords`, create or reuse a finding linked to `AP-2026-0003` with
`source_type = 'audit_plan'`, title `DEMO - Temuan Audit Produksi`, status `assigned` to
`demo.capa.owner`, and one CAPA in status `open`. Keep it idempotent by finding title and plan id.

- [ ] **Step 2: Update the seed test**

Add the new record to `demoRecordPlan()` and assert the plan contains
`DEMO - Temuan Audit Produksi` with `module: 'audit'`. The idempotency comes from the existing
`findByTitle` pattern.

- [ ] **Step 3: Run the seed test**

Run: `node --test tool/seed_demo_divisions.test.mjs`
Expected: PASS.

- [ ] **Step 4: Update the docs**

Document the manager-only approval flow, the source filters, and the demo chain
(plan → finding → CAPA).

- [ ] **Step 5: Build and install**

```bash
GRADLE_USER_HOME=D:/gradle-home TEMP=D:/tmp TMP=D:/tmp bash tool/build_release.sh
D:/platform-tools/adb.exe -s c320a869 install -r build/app/outputs/flutter-apk/aims-mobile-1.0.0+6.apk
```

- [ ] **Step 6: Verify on the tablet**

1. Login `demo.audit.manager` / `password`.
2. Confirm `AP-2026-0003` shows **Perlu verifikasi**.
3. Open it; confirm only **Setujui** and **Tolak** are offered.
4. Confirm the linked finding and its CAPA status appear in the detail.
5. Open Temuan & CAPA; switch **Audit** / **5S** / **P3** and confirm the list changes.
6. Reject once as manager; confirm the plan returns to Berjalan. Login as
   `demo.audit.member`, open the execution, submit again. Login back as manager, approve, close.
7. Confirm the home badge and list notch update after refresh.

- [ ] **Step 7: Commit and push**

```bash
git add tool README.md docs
git commit -m "docs: document the audit to CAPA flow"
git push origin main
```
