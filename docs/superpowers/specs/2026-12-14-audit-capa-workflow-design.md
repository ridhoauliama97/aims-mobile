# Audit → CAPA Workflow Design (Mobile-first)

**Status:** proposed for review. No new code changes until this spec and its plan are approved.

**Goal:** A manager can create an audit plan for a production issue, attach a finding that appears
immediately in Temuan & CAPA, verify the completed audit on mobile, and see CAPA items grouped by
their source (Audit, 5S, P3). No Owner/Direksi verifier role is added.

## Decisions carried from brainstorming

- Manager and Anggota are enough. The manager verifies the audit; there is no new verifier role.
- `AUDIT_VERIFIER` stays in the backend but is unused in the demo flow.
- One user may hold multiple roles. `demo.audit.verifier` is now `demo.audit.manager`
  (`AUDIT_MANAGER`).
- CAPA is still a separate record created from a finding. Creating a finding does **not**
  auto-create a CAPA record. The finding itself appears in the CAPA module at its earliest status.
- Audit, finding, and CAPA keep their own workflows. The UI shows each record's backend status; no
  status is copied from one workflow to another.
- Updates are refresh-based (open screen, pull-to-refresh, refresh button). No push/websocket in
  this phase.

## Target flow

1. Manager creates an audit plan. The same request may include one finding
   (title, description, due date). The finding is created atomically with the plan.
2. The finding is linked to the plan as `source_type = 'audit_plan'`, `source_id = plan.id`, and
   `source_module = 'audit'`. It appears in Temuan & CAPA immediately at status `open`.
3. Manager completes the plan structure (scope, team, schedule). The plan becomes `scheduled`.
4. The assigned auditor starts the audit, fills the checklist, and submits the execution. The plan
   becomes `submitted` (Diajukan in the UI).
5. Manager sees the plan in the audit list with the **Perlu verifikasi** notch. On the detail
   screen, only two decisions are offered: **Setujui** or **Tolak**.
   - Setujui: `begin_verification` then `verify`; status becomes `completed` (Selesai).
   - Tolak: `begin_verification` then `reject` with a required comment; status returns to
     `in_progress` (Berjalan).
   - If the second call fails, the app refreshes the plan and shows the verification state so the
     manager can retry. It must not keep showing Diajukan.
6. The audit detail shows the linked finding and any CAPA created from it, with each status.
7. After the audit is completed, the manager may close it (`closed`). Closing the audit does not
   close the finding or CAPA; they close through their own workflows.
8. The CAPA tab adds source filters: **Semua**, **Audit**, **5S**, **P3**. Manual is out of scope.
   Each CAPA card shows its source module and the linked finding status. Audit-sourced CAPA also
   shows the audit plan number and status.

## Data model

One additive migration, `20261215000000_finding_audit_plan_source`, replaces the
`ck_finding_source_links_type` check constraint so it also allows `audit_plan`.

- `finding_source_links.source_type` is text. Add the value `'audit_plan'`.
- `finding_source_links.source_id` already stores a UUID; use the audit plan id.
- `findings.source_module` is text; use `'audit'` for plan-linked findings. 5S uses `'5s'`, P3 uses
  `'p3'`, manual uses `'manual'`.

The audit plan detail unions two sets of findings, deduplicated by finding id:

1. findings linked directly to the plan through `source_type = 'audit_plan'`;
2. findings linked through audit execution responses (existing behaviour).

## API changes

### `POST /audit-plans`

Add an optional `finding` object to the request:

```json
{
  "title": "Audit Produksi Q4",
  "organization_unit_id": "…",
  "finding": {
    "title": "Kebocoran pada line 2",
    "description": "Ditemukan kebocoran berulang pada shift malam.",
    "due_date": "2026-12-31"
  }
}
```

The plan and finding are created in one transaction. The finding inherits the plan's
`organization_unit_id`, gets `source_module = 'audit'`, and is linked with
`source_type = 'audit_plan'`.

Validation:
- a finding without a title or description is rejected with 400;
- a plan unit outside the caller's scope is rejected with 404.

### `POST /findings`

Add an optional `audit_plan_id`. When present, the finding validates the plan exists and is in the
caller's scope, requires the finding unit to match the plan unit, and links the finding with
`source_type = 'audit_plan'`, `source_module = 'audit'`, and `source_id = plan.id`. Without it, the
finding keeps the existing manual source. This path lets the demo add a finding to an existing plan;
the plan-creation path above remains atomic.

### `GET /audit-plans/:id`

`findings[]` includes the plan-linked findings, each with:
`id`, `finding_no`, `title`, `status`, `due_date`, and `corrective_actions[]`
(`id`, `action_no`, `title`, `status`, `due_date`).

### `GET /corrective-actions`

Add an optional `source_module` query: `audit`, `5s`, `p3`, `manual`.
Each item gains:
- `source_module` (nullable),
- `finding_status`,
- `audit_plan_no` (nullable),
- `audit_plan_status` (nullable).

`source_module` filters through the linked finding. Items with no source remain visible when no
filter is selected.

## Mobile changes

- Audit plan wizard step 3 gets an optional **Temuan** section (title, description, due date).
  Empty fields mean no finding is created.
- Audit detail shows each finding as a card with its status and linked CAPA status; tapping opens
  the existing finding detail screen.
- CAPA tab adds a source chip row above the status tabs. Selecting a source refetches from the API
  with `source_module`; it does not filter only the loaded page.
- CAPA card shows the source label and finding status. Audit-sourced cards also show the plan
  number/status.
- Manager verification uses only Setujui/Tolak; the provisional **Mulai Verifikasi** button is
  removed and the two transitions are chained.
- Keep the provisional notch and home badge. The badge counts items waiting for the current role's
  action and refreshes when Beranda is opened or refreshed.

## Non-goals for this plan

- Push notifications, websockets, or background polling.
- The Manual source tab/category.
- Auto-creating a CAPA record when a finding is created.
- Driving CAPA status from audit status, or vice versa.
- "My Works" integration for audit plans. It is a separate backend/mobile surface and needs its
  own spec.
- Owner/Direksi verifier role.

## Risks

- The chained approve/reject can leave a plan in `verification` if the second call fails. The app
  must refresh and offer the remaining decision.
- A finding created with a plan in `draft` can be edited/cancelled before the plan is scheduled.
  That is intended: the finding is a real record, not a draft.
- CAPA source filters rely on `source_module`; older findings without it appear only under
  **Semua**. The UI must not pretend they belong to a source.
