# AIMS Mobile — CAPA (Tindak Lanjut Temuan) v1

Date: 2026-12-11
Status: proposed
Source of truth: `Z:/aims/aims` (API + live DB), not `D:/Projects/panen/aims`.

## Intent

Give the finding owner the CAPA field flow on the Android tablet: see CAPAs in the unit,
open one, analyze root causes, set the action plan, start implementation, attach
evidence, and submit for verification. Verification, closure, rejection, effectiveness
review, cancellation, assignment changes, and CAPA creation stay on the web.

Why: CAPA is module 4 after Audit Internal, 5S, and P3. The owner is on the floor; the
web remains the verifier/manager surface. The app must survive a WiFi drop for plan text
and photos, like the other modules.

## Goals

- CAPA list for the signed-in user's scope, grouped into Aktif / Menunggu verifikasi / Selesai.
- Detail: finding source, owner, due date, description, action type/planned start,
  root causes, evidence, verification results, effectiveness review results.
- Edit the CAPA plan fields (title, description, action type, planned start) while the
  CAPA is editable.
- Add and delete root causes; at least one primary root cause for planning.
- Change the due date with a mandatory reason.
- Upload CAPA evidence photos with roles (before/after/evidence); discard pending local
  photos. Deleting already-uploaded server evidence stays on the web.
- Owner transitions: analyze → plan → implement → submit.
- Offline-first-lite for plan text edits and photos; transitions and due-date changes
  require connectivity.
- Enable the CAPA module card on the home hub.

## Non-goals

- Creating a CAPA under a finding. The auditor/manager creates CAPAs on the web; the
  mobile has no finding picker.
- Verification (`begin_verification`, `close`, `reject`), effectiveness reviews,
  cancellation, and reopening.
- Changing the CAPA assignee. The manager does that on the web.
- Deleting already-uploaded server evidence; only pending local photos can be discarded.
- Editing or deleting an existing root cause; v1 adds and deletes only. The web can edit.
- Finding detail/flow, audit plan/checklist, history timeline rendering, notifications.
- Backend changes of any kind.

## Anti-goals

- A read-only CAPA viewer that cannot complete the owner's work.
- A separate visual language; CAPA must look like the existing AIMS field app.
- Refactoring the audit/5S/P3 modules to share code.

## Constraints

- Flutter/Android only; Riverpod + Dio + per-user JSON cache + outbox.
- Auth keeps the `aims_session` cookie; no Bearer tokens.
- CAPA API is fixed (below). No schema or backend changes.
- CAPA list has no assignee filter. The module shows all CAPAs in the user's scope; the
  owner is visible in the detail. "My CAPA" filtering would need a backend change and is
  out of scope.
- `CAPA_EDITABLE_STATUSES`: `open`, `root_cause_analysis`, `action_planned`,
  `implementation`, `rejected`.
- Owner transitions and validation:
  - `analyze` needs a current assignment;
  - `plan` needs a due date and a primary root cause (when `capa.require_root_cause` is on);
  - `implement` is available from `action_planned` and `rejected`;
  - `submit` needs at least one evidence link;
  - verification/close/reject are verifier-only and stay on web.
- Test/build: `TEMP=D:/tmp TMP=D:/tmp`, `GRADLE_HOME=D:/gradle-home`; tablet `c320a869`.
- UI copy Bahasa Indonesia; established AIMS theme, Barlow/IBM Plex Mono, 48dp targets,
  text scaling.

## Approaches considered

1. **Separate CAPA vertical slice (chosen).** Models → API → cache → repository →
   controller/screens, plus `OutboxModule.capa` / `OutboxKind.capaField` and a CAPA flush
   pass. Reuse generic widgets (`AsyncView`, `SyncBanner`, `StatusBadge`, `UserLookup`,
   theme, evidence viewer) and copy the typed evidence strip. Trade-off: some duplication,
   zero risk to the shipped audit/5S/P3 modules.
2. **Extend the audit finding screens.** Add CAPA actions to the existing finding UI.
   Rejected: CAPA is a distinct module with its own list/lifecycle, and the mobile has no
   finding detail screen.
3. **Read-only CAPA viewer.** List and detail only. Rejected: the owner cannot do the
   field work the module exists for.

## API contract used (existing)

- `GET /corrective-actions?page_size=50&page=...` — raw CAPA rows. Filters available:
  `status`, `finding_id`, `organization_unit_id`, `q`. No assignee filter.
- `GET /corrective-actions/:id` — CAPA row + `finding` ref, `assignment`, `root_causes`,
  `verifications`, `effectiveness_reviews`, `due_date_history`, `history`, `actions`.
- `PATCH /corrective-actions/:id` — `title`, `description`, `action_type`, `planned_start`,
  `effectiveness_review_required`. Editable statuses only. Response is the CAPA row.
- `POST /corrective-actions/:id/root-causes` — `method`, `cause_description`,
  `sequence_no?`, `is_primary?`.
- `PATCH /corrective-actions/:id/root-causes/:rootCauseId` — not used by mobile v1.
- `DELETE /corrective-actions/:id/root-causes/:rootCauseId`.
- `POST /corrective-actions/:id/due-date` — `due_date`, `reason` (mandatory).
- `GET/POST/DELETE /corrective-actions/:id/evidence` — `x-file-name`,
  `idempotency-key`, query `evidence_role=before|after|evidence`.
- `POST /corrective-actions/:id/transitions/:action` with `{}` — owner actions
  `analyze`, `plan`, `implement`, `submit`.
- `GET /users?page_size=500` and `GET /employees?page_size=500` — owner names.

Plan guard checked locally: due date present + at least one primary root cause + no
pending CAPA edits. Submit guard checked locally: at least one evidence attachment (local
pending or loaded server list). Server 400/403/409 messages are displayed verbatim.

## Data model and cache

- `CapaSummary`: id, actionNo, findingId, title, description, status, actionType,
  plannedStart, dueDate, completedAt, effectivenessReviewRequired.
- `CapaDetail`: summary fields + finding (`CapaFindingRef`), assignment
  (`CapaAssignment`), rootCauses, verifications, effectivenessReviews, dueDateHistory,
  actions (`WorkflowAction`). History is parsed but not rendered beyond status/verification.
- `CapaFindingRef`: id, findingNo, title, status.
- `CapaAssignment`: assigneeUserId, assigneeEmployeeId.
- `CapaRootCause`: id, method, causeDescription, isPrimary.
- `CapaVerification`: id, decision, comment, verifierUserId, verifiedAt.
- `CapaEffectivenessReview`: id, isEffective, comment, reviewerUserId, reviewedAt.
- `CapaDueDateChange`: id, previousDueDate, newDueDate, reason, changedAt.
- `CapaFieldUpdate`: map wrapper for title/description/actionType/plannedStart; `toJson`,
  `applyTo(CapaDetail)`, `isEmpty`.
- Cache under `users/<userId>/capa/`: `list.json` (first page + total), `capas/<id>.json`.
  Detail refresh replaces the cached copy; failed refresh keeps it and shows a banner.

## Outbox and sync

- New `OutboxModule.capa`; new `OutboxKind.capaField`. Evidence uses the existing
  `OutboxKind.evidence` with `module = capa`, `evidenceRole`, media path, idempotency key.
- `capaField` operations coalesce per CAPA and clear the failed flag. The sync pass PATCHes
  `/corrective-actions/:id`, merges the returned CAPA scalars into the cached detail
  (preserving finding/root causes/verifications/assignment), and invalidates the CAPA
  detail controller.
- Evidence uploads use `/corrective-actions/:id/evidence`, then delete the local file and
  invalidate only that CAPA's evidence list.
- `SyncOutcome` gains `changedCapaIds`; `SyncState` gains `pendingCapaIds`. Audit, 5S, P3,
  and CAPA flush independently; a failed CAPA op does not block them.
- CAPA detail refresh skips the network while the outbox has pending CAPA work for that id,
  so local plan edits are not hidden.

## Screens and routes

- `/capa` — `CapaListScreen`, three tabs:
  - Aktif: `open`, `root_cause_analysis`, `action_planned`, `implementation`, `rejected`;
  - Menunggu verifikasi: `submitted_for_verification`, `verification`;
  - Selesai: `closed`, `cancelled`.
  Card: action no, title, due date, status badge. Pull to refresh, paging, empty state with
  the paging button (same as P3).
- `/capa/:id` — `CapaDetailScreen`.
  - Header: action no, status, title.
  - Finding card: finding no/title/status (read-only; no navigation).
  - Owner card: assignee user/employee name, due date + "Ubah jatuh tempo" (editable
    statuses), effectiveness review requirement.
  - Plan card: title, description, action type, planned start; editable in editable
    statuses, saves via 500 ms debounce/outbox.
  - Root causes card: list with primary marker; add dialog (method, cause description,
    primary); delete with confirmation; online-only while editable.
  - Evidence card: role chips, pending thumbnails, camera/gallery, 48dp delete; the
    evidence strip pattern from P3.
  - Verification/effectiveness card: read-only results when present.
  - Due date history: compact list when present.
  - Bottom bar (owner only):
    - `open`: "Mulai Analisis";
    - `root_cause_analysis`: "Tetapkan Rencana" (guard due date + primary root cause);
    - `action_planned`/`rejected`: "Mulai Implementasi";
    - `implementation`: "Ajukan Verifikasi" (guard evidence);
    - `submitted_for_verification`/`verification`: "Menunggu verifikasi.";
    - `closed`: "CAPA selesai."; `cancelled`: "CAPA dibatalkan."
    All transitions are online-only and disabled with a clear message when offline or
    pending. Server errors are shown under the bar.
- Home: CAPA card enabled, opens `/capa`.

## Owner predicate and edit gates (decision)

- Transition buttons are shown only when the action code is present in the detail's
  `actions` (the server's role + permission check). This lets `AUDIT_MANAGER` and the
  assigned `FINDING_OWNER` both use the flow; verifier actions never render because the
  mobile only maps `analyze`/`plan`/`implement`/`submit`.
- Editors (plan fields, root-cause add/delete, due-date change, evidence) render only when
  the status is editable **and** the signed-in profile's `permissions` contains
  `corrective_actions:update`. This hides editors from a verifier who has only read/verify.
- No local `assignee == me` check: the server's workflow/permission gates are authoritative,
  and a manager may act on any CAPA in scope.
- If the permission list is missing or stale, the app hides the editors rather than showing
  controls that would 403.

## List architecture (decision)

- One unfiltered `GET /corrective-actions` page stream (`created_at desc`, page size 50),
  cached as `capa/list.json` with one total. The three tabs are client-side groups of the
  loaded stream, same as 5S/P3.
- Empty tabs still render "Muat lebih banyak" when `hasMore`, so a unit with more than 50
  active CAPAs can reach closed/cancelled rows. There are no per-tab queries or per-tab
  totals in v1.

## Queued plan edit conflict (decision)

- A queued `capaField` PATCH that returns 409/403 is marked failed with the server message,
  like any outbox failure. The CAPA detail refresh skips while that CAPA has pending work,
  so the typed plan text stays visible in the editor and in the cache.
- The text is lost only through the explicit "Buang" action, which refetches the server
  copy after confirmation. The app does not silently auto-drop a frozen CAPA edit.

## Interaction rules

- Plan field edits save after 500 ms and on blur; an invalid field blocks transitions.
  There is no score validation in CAPA.
- Root cause add/delete, due-date change, and transitions are online-only (structured
  sub-records and workflow calls are not queued in v1). Show "Butuh koneksi" when offline.
- `plan` is refused locally when there is no due date or no primary root cause; the server
  remains authoritative for config and role rules.
- `submit` is refused locally when there is no evidence (pending or server); the server
  remains authoritative.
- After a successful transition, refresh the detail and the list (network refresh, not
  stale cache), so the tab/status is correct.
- If a transition succeeds but the detail refresh fails, show "Perubahan tersimpan. Muat
  ulang detail." and disable the transition button until a reload succeeds.

## Test plan

- Unit: model parsing (list/detail, nested root causes/verifications), API paths/headers,
  cache round-trip, repository plan updates/root causes/due date/transitions, outbox
  coalescing, sync CAPA field merge/evidence/scoped invalidation, plan/submit guard.
- Widget: tabs/filters and paging, detail editable/read-only, debounce save, root cause
  add/delete, due date form, evidence strip, bottom-bar states offline/pending.
- Device E2E on `c320a869` with the release app:
  1. test data: create a CAPA under the assigned finding `b4902323-50f8-4022-96dd-6f5d28eff94e`
     through the real API, assigned to admin, with a due date; this avoids DB status bypass.
  2. hub → CAPA → Aktif → detail → analyze → add primary root cause → plan → update plan
     text → implement → add a photo → submit;
  3. verify the server status is `submitted_for_verification`;
  4. partial offline: edit the description offline, see the pending state, reconnect and
     verify the server text;
  5. open the existing closed CAPA and confirm it is read-only.
- Ledger: `.superpowers/sdd/<date>-aims-mobile-capa/progress.md`.

## Risks and open items

- The list has no assignee filter; a large unit shows all CAPAs. If this becomes noisy, a
  backend filter `assignee_user_id` is the follow-up.
- Root causes and due-date changes are online-only; an offline owner can edit the plan
  text and add photos but cannot add a root cause until reconnected.
- Plan transition config (`capa.require_root_cause`) is not exposed; the local guard is
  stricter and the server remains authoritative.
- Verification/close/reject and effectiveness review stay on the web; the mobile shows
  their results read-only.
- The existing closed CAPA is the only live row; E2E needs the new CAPA test data above.
