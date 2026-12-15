# Audit Home + Audit Plan Draft Design (Mobile)

**Status:** proposed for review. No code changes until this spec and its plan are approved.

**PRD:** `PRD_AIMS_Audit_Improvement_Management_System_v4.0.pdf` (§8, §9, §13, §25,
§26, §37, §44, Appendix A).

**Goal:** Make Beranda an actionable Audit work surface for single-module Audit users, and
stop losing the audit plan wizard form on a network/app interruption.

## Scope

- Only **Audit Internal** on Home. No 5S, P3, CAPA, or admin multi-module Home in this phase.
- Audit Home renders for users whose only accessible mobile module is `audit`
  (`AUDIT_MANAGER`, `AUDITOR`, `AUDIT_VERIFIER`). Multi-module users, including
  `SYSTEM_ADMIN`, keep the existing module hub unchanged.
- Single-module Audit users still land on `/audits` after login. Beranda (`/home`) opens
  Audit Home instead of redirecting back to `/audits`.
- All work items come from `GET /home/my-work`'s new `audit` block. No mobile aggregation of
  audit list endpoints, no schema migration, no new table.
- No push notifications, no offline approval/closure, no Quick Capture, no new role matrix.
- Draft persistence is local and applies to the existing Rencana Audit wizard only.
  Submission stays online.

## Audit Home

Home content, in order:

1. **Draft Rencana Audit** card (when a local draft exists): title, `Langkah X/3`,
   **Lanjutkan** (opens wizard), **Buang** (clears draft).
2. **Filter chips** with counts from the payload summary:
   - `Semua`
   - `Perlu dikerjakan (n)`
   - `Menunggu diselesaikan (n)`
   - `Terlambat (n)`
   Default is `Semua`. A filtered list shows only matching items; the same item is never
   duplicated in one list.
3. **Work list**: one card per audit plan with code, status badge, title, due date/overdue
   marker, next action, and chevron. Tap opens `/audits/{id}`. Empty state:
   `Belum ada audit yang perlu ditindaklanjuti.`
4. **Lihat semua audit** → `/audits`.
5. **Rencana baru** FAB only when the user has `audit_plans:create` (Audit Manager).

The AppBar title is `Audit Internal`. The Home screen never displays a Lead/Anggota chip
and never uses a lead field; assignment is team membership.

### Role behavior

| User | Items shown | Actions |
|---|---|---|
| Auditor (member) | Audit where the user is in `audit_auditors` (no lead concept), status `scheduled` or `in_progress` | `Submit`, `Lanjutkan checklist`; no `Rencana baru`, no `Selesaikan`/`Tutup` |
| Audit Manager | Within organization scope: `draft`, `planned`, `rescheduled`, `scheduled`, `in_progress`, `completed`; plus `submitted`/`verification` waiting for completion (SoD applies) | `Lengkapi rencana`, `Jadwalkan audit`, `Submit`, `Lanjutkan checklist`, `Selesaikan`, `Tutup audit`, plus `Rencana baru` |
| Audit Verifier | Assigned `scheduled`/`in_progress` plus scope-wide waiting completion where the user has `audit_executions:verify` | Same as assigned/waiting; no plan creation |

`submitted`/`verification` are backend states; on Home they are labelled as waiting bucket
with next action `Selesaikan`. The lifecycle itself is not redesigned in this phase.

## Backend contract

`GET /home/my-work` keeps all existing fields unchanged and adds:

```json
{
  "audit": {
    "summary": { "todo": 1, "waiting": 1, "overdue": 1, "total": 2 },
    "items": [
      {
        "id": "uuid",
        "code": "AP-2026-0004",
        "title": "Dummy test",
        "status": "scheduled",
        "due_date": "2026-12-20",
        "overdue": false,
        "next_action": "Submit",
        "bucket": "todo",
        "href": "/audit/plans/uuid"
      }
    ]
  }
}
```

Rules:

- Requires `audit_plans:read`; otherwise returns an empty audit block.
- Scope is enforced with `scopeUnitFilter(principal, 'organization_unit_id')`.
- Assigned auditor items use `audit_auditors.some(user_id = principal.userId)`.
- Manager/verifier checks use permissions:
  - `audit_plans:update` → manage todo statuses in scope.
  - `audit_plans:close` → `completed` items are todo.
  - `audit_executions:verify` → `submitted`/`verification` are waiting.
- SoD: a waiting item submitted by the same user (`audit_executions.submitted_by`) is
  excluded unless `verification.allow_self_verification` is true for that organization unit.
- Due date is `planned_end`. `overdue` is true when `due_date < today` (Asia/Jakarta) and
  status is not `completed`, `closed`, or `cancelled`.
- Next actions: `draft` → `Lengkapi rencana`, `planned` → `Jadwalkan audit`,
  `rescheduled` → `Jadwalkan ulang`, `scheduled` → `Submit`, `in_progress` →
  `Lanjutkan checklist`, `submitted`/`verification` → `Selesaikan`, `completed` →
  `Tutup audit`.
- Items are unique, sorted overdue first, then due date ascending (nulls last), then code.
  The list is capped at 100; summary counts are computed from the returned items.

## Draft persistence

- Store: per-user `LocalStore` at `drafts/audit-plan.json`.
- Versioned snapshot (`version: 1`) containing: step; all wizard text fields; existing
  wizard lookup selections (id, label, subtitle, raw map); ISO version id; planned/schedule
  dates; finding due date; auditor and scope entry drafts with their display labels; saved
  timestamp.
- Unknown version, missing file, or corrupted JSON → `load()` returns `null`.
- Save is debounced 500 ms and triggered by text changes, step changes, picker/list/date
  changes, back navigation, and dispose. Changes are saved only after the initial restore
  attempt completes. An untouched empty wizard does not create a draft.
- On open, restore once and show a banner `Draft dipulihkan` with `Buang draft`. Discard
  clears the file, resets the form to step 1, and hides the banner.
- Successful create/resume clears the draft and disables further saves before popping, so
  `dispose` cannot rewrite it. Failed submit keeps the draft.
- Save/clear failures are silent and never block the form.
- Existing wizard fields/validation are not changed by this feature.

## Non-goals

- Admin/multi-module Home, module cards redesign, other modules on Home.
- Removing or renaming existing backend roles, lifecycle states, or wizard fields.
- Offline submit/approval/closure.
- CAPA/finding/5S/P3 Home items.

## Risks

- Backend query cost for managers with broad scopes; bounded by scope filter and 100-row
  cap.
- Draft format can age; unknown versions are ignored rather than partially restored.
- Device verification needs an audit in `scheduled`/`in_progress` in the demo manager/member
  scope (Produksi Inject); current demo data lacks one.
