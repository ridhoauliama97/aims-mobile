# AIMS Mobile — P3 (Penilaian Pemimpin) v1

Date: 2026-12-11
Status: proposed
Source of truth: `Z:/aims/aims` (API + live DB), not `D:/Projects/panen/aims`.

## Intent

Give P3 assessors the field flow on the Android tablet: see the schedules assigned to
them, start a scheduled assessment, score the three leadership domains with observation
notes and photo evidence, and submit. Verification and completion stay on the web.

Why: P3 is the third field module after Audit Internal and 5S. The assessor needs the
same offline-first-lite behaviour as 5S: item edits and photos survive a WiFi drop and
sync later.

## Goals

- P3 schedule list for the signed-in assessor, grouped into Akan datang / Berjalan / Selesai.
- Schedule detail with leader, date, objective, success criteria, evidence expectation and risk context.
- Start a scheduled assessment, then edit P3 assessment items: score, conformity, remarks,
  applicability justification, objective evidence summary, and photos with roles.
- Submit when the backend validation rules are satisfied; show the calculated leadership
  score and domain scores afterwards.
- Offline-first-lite for item edits and photos; start/submit require connectivity.
- Per-user cache; no cross-user data.
- Enable the P3 module card on the home hub.

## Non-goals

- Metode Pengajaran and Peserta/Pemahaman. The API exists, but the `P3_ASSESSOR` and
  `P3_COORDINATOR` roles lack `p3_teaching_participants:*` permissions and the user chose
  not to change the backend. These stay on the web.
- Verification (`begin_verification`, `verify`) and completion; P3 verifier is a web role.
- Coaching records, problem registrations, dashboards, recurrence generation, template
  editing, Leader Standard Work CRUD.
- Cancel/reschedule; the backend does not define them.
- Deleting already-uploaded server photos. Only pending local photos can be discarded,
  matching 5S v1.
- Backend changes of any kind.

## Anti-goals

- A mobile app that only works online.
- A separate P3 UI language; it must look and behave like the existing AIMS field app.
- Refactoring the 5S module to share code, risking the shipped module.

## Constraints

- Flutter/Android only; existing Riverpod + Dio + local JSON cache + outbox architecture.
- Auth keeps the backend `aims_session` cookie; no Bearer tokens.
- P3 API contract is fixed (below). No schema changes.
- Test/build must use `TEMP=D:/tmp TMP=D:/tmp` because C: is nearly full.
- Tablet `c320a869`, release APK signed with `android/aims-release.jks`.

## Approaches considered

1. **Separate P3 vertical slice (chosen).** Copy the proven 5S layering: models → API →
   cache → repository → controllers/screens, plus a P3 outbox kind and a P3 flush pass.
   Reuse only generic widgets (`AsyncView`, `SyncBanner`, `StatusBadge`, theme, date
   formatting). The typed criterion card and evidence strip are copied and adjusted.
   Trade-off: some duplication, but zero risk to the shipped 5S module and fast to verify.
2. **Shared appraisal core.** Extract a neutral criterion/assessment model, a shared
   criterion card, evidence strip and sync pass used by 5S and P3. Less duplication, but
   touches the freshly reviewed 5S code and delays P3. Rejected for v1.
3. **Online-only single screen.** Call the API directly without cache/outbox. Smallest,
   but violates the offline requirement and the established field workflow. Rejected.

## API contract used (existing)

- `GET /p3-schedules?assessor_user_id=<userId>&page_size=50` — raw schedule rows.
  Pagination via `page`; tabs are grouped client-side. The list loads the first page and
  supports "Muat lebih banyak" with the same controller pattern as 5S, so an older
  in-progress schedule cannot fall off page 1.
- `GET /p3-schedules/:id` — schedule row + `assessment` + `actions` + recurrence/generation
  metadata.
- `POST /p3-schedules/:id/transitions/start` with `{}` — requires the assigned assessor or
  `p3_schedules:update`; creates the assessment and returns the schedule row.
- `GET /p3-assessments/:id` — assessment row + `domains`, `scores`, `history`, `items`
  (each item includes `criterion`, `domain_id`, `evidence_count`, `finding`).
- `PATCH /p3-assessment-items/:id` — fields: `score`, `is_gap`, `remarks`,
  `conformity_result`, `applicability_justification`, `objective_evidence_summary`.
  The response is a bare DB row (no criterion/domain/evidence count).
- `GET/POST/DELETE /p3-assessment-items/:id/evidence` — headers `x-file-name` and
  `idempotency-key` (verified against the backend interceptor); query
  `evidence_role=before|after|evidence`.
- `POST /p3-schedules/:id/transitions/submit` with `{}` — validates items, computes scores
  and gaps, sets the assessment to `submitted`.
- `GET /employees?page_size=500` — `full_name` for leader labels (available to P3 roles
  through the lookup permissions).

Submit validation to mirror in the guard:

- required criterion needs a score unless `not_applicable`;
- required criterion needs a conformity result;
- `not_applicable` needs an applicability justification;
- `partially_conforming` / `nonconforming` needs remarks;
- `evidence_required` criteria need at least one attachment and a non-empty objective
  evidence summary unless `not_applicable`;
- no local pending operations and an online connection.

The scoring-configuration check is deliberately not mirrored locally: the assessment
payload does not expose the configuration and there is no template lookup in this scope.
The app relies on the server's submit 409/400 and displays its message verbatim, as 5S
does for server scoring errors.

## Status-to-tab mapping (decision)

| Tab | P3 schedule/assessment status |
| --- | --- |
| Akan datang | `planned`, `scheduled` |
| Berjalan | `in_progress`, `submitted`, `verification` |
| Selesai | `completed` |

Rationale: an assessor must still find a just-submitted assessment while the verifier
works on it; this matches 5S, where `score_calculation` stays in Berjalan. The assessment
bottom bar shows "Menunggu verifikasi koordinator." for `submitted`/`verification` and
"Penilaian selesai." for `completed`.

## Data model and cache

- `P3ScheduleSummary`: id, title, status, leaderEmployeeId, assessorUserId,
  scheduledStart, organizationUnitId, templateVersionId.
- `P3ScheduleDetail`: summary fields + all detail fields, `assessment`, `actions`,
  recurrences ignored.
- `P3Assessment`: id, assessmentNo, status, totalScore, scheduleId, leaderEmployeeId,
  templateVersionId, objective/success/evidence/risk, domains, scores, items, history kept
  but not rendered beyond status.
- `P3Domain`: id, code, name, sequenceNo.
- `P3Criterion`: criterionNo, description, maxScore, weight, isRequired,
  evidenceRequired, acceptanceCriteria, evidenceGuidance.
- `P3Item`: id, domainId, criterion, score, isGap, remarks, conformityResult,
  applicabilityJustification, objectiveEvidenceSummary, evidenceCount, finding.
- `P3Score`: domainId, score.
- `P3Action`: actionCode, toStateCode.

Cache under the per-user store (`users/<userId>/p3/`): `assessments/<id>.json`,
`schedules/list.json` (first page + total), `schedules/<id>.json`, `employees.json`.
List/detail/assessment refresh replaces the cached copy; failed refresh keeps it and shows
an inline banner.

## Outbox and sync

- New `OutboxModule.p3`; new `OutboxKind.p3Item`; photos use the existing
  `OutboxKind.evidence` with `module = p3`, `evidenceRole`, media path and idempotency key.
- Item edits coalesce per item and clear the `failed` flag; discard removes the op and
  refetches the assessment from the server, then invalidates the live controller.
- `SyncEngine` gains `p3Api`, `p3EvidenceApi`, `p3Cache` and `_flushP3`, which mirrors the
  hardened 5S pass:
  - PATCH returns a bare row → merge only the scalar fields into the cached item, keeping
    criterion/domain/evidence count;
  - evidence upload increments the cached count and deletes the local file;
  - per-module independence: a failed P3 op must not block audit/5S ops.
- `SyncOutcome` gains `changedP3AssessmentIds`; the sync controller invalidates the
  matching P3 assessment controller and only the evidence list of the item whose photo
  uploaded. P3 evidence lists are auto-dispose.
- `SyncState` gains `pendingP3ItemIds` for "Menunggu sinkron" badges.
- P3 refresh skips the network while the outbox has pending P3 work for that assessment, so
  local edits are not hidden.

## Screens and routes

- `/p3` — `P3ListScreen`, three tabs. Card: leader name (employees cache), title fallback,
  scheduled date; status badge. Pull to refresh. Empty/error states mirror 5S.
- `/p3/schedules/:id` — `P3ScheduleScreen`. Shows leader, date, status, objective, success
  criteria, evidence expectation, risk context; assessment card with "Buka Penilaian" when
  it exists; "Mulai Penilaian" when scheduled, online, and `actions` contains `start`.
- `/p3/assessments/:id` — `P3AssessmentScreen`.
  - Header: assessment no, status, leader, stage message.
  - After submit: domain score chips + total score; read-only.
  - Domain rail (3 domains) and one `P3CriterionCard` per item, grouped by domain.
  - Editable only while `in_progress`: score (0..max, decimals), conformity dropdown,
    remarks, applicability field when N/A, evidence summary, photo strip, finding badge.
  - Bottom bar: "Kirim Penilaian" (submit) while `in_progress`, disabled offline or with
    pending ops; after submit: "Menunggu verifikasi koordinator."
  - Rail/guard jumps mount all cards for one frame (`ScrollCacheExtent.pixels(100000)`)
    then return to lazy building, as fixed in 5S.
- Home: P3 card enabled, no "Segera" badge, opens `/p3`.

## Interaction rules

- Typed fields save after a 500 ms debounce and flush on unfocus before submit; invalid
  scores show an inline error and block submit.
- Start/submit are online-only. Offline shows "Butuh koneksi untuk memulai/mengirim."
- Submit asks for confirmation; the backend forbids item edits after submit.
- A successful start followed by a failed detail fetch shows "Penilaian dimulai. Muat ulang
  detail." and refreshes rather than retrying start (which would 409).
- Submit is optimistic on success: the known target state `submitted` is applied locally,
  making the assessment read-only immediately, then the assessment/schedule is refetched
  for scores. If that refetch fails, the screen shows "Penilaian terkirim. Muat ulang untuk
  melihat skor." and does not offer submit again.
- If the submit request fails with a network error, the app refreshes the assessment before
  allowing a retry; if the refresh shows `submitted`, the submit is treated as succeeded.
  If the refresh also fails, submit stays disabled and the screen asks the user to reload,
  because submit has no idempotency key and a blind retry can 409.
- Server validation messages are shown verbatim in the bottom bar.

## Test plan

- Unit: model parsing for list/detail/assessment, raw PATCH merge, API paths/headers,
  cache round-trip, repository, guard combinations, outbox coalescing, sync per-module
  isolation, P3 invalidation scoping, employees lookup.
- Widget: tabs/filters, schedule detail/start states, criterion card editable/read-only,
  invalid score, evidence strip roles/count, submit bar states.
- Device E2E on `c320a869` with the release app:
  1. test data: admin assigned `P3_ASSESSOR` (test-only role assignment) and a P3 schedule
     created for a different leader, assigned to admin, then moved to `scheduled` directly
     in the dev DB because the published template criteria lack acceptance/evidence
     guidance and the version is frozen (same test-only ruling as 5S). Both the workflow
     instance state and `p3_schedules.status` are moved; otherwise `start` returns 409.
  2. hub → P3 → Akan datang → detail → start;
  3. fill all 6 criteria (score/conformity/remarks), add one photo, leave one required
     field empty to see the guard, then complete and submit;
  4. verify scores appear and the server status is `submitted`;
  5. partial offline: edit an item, disconnect WiFi, see the pending badge, reconnect and
     verify the server value.
- Ledger: `.superpowers/sdd/<date>-aims-mobile-p3/progress.md`.

## Risks and open items

- Production P3 assessors must have `P3_ASSESSOR`; the app does not manage roles.
- The existing published P3 template has no acceptance criteria/evidence guidance; test
  data bypasses the `schedule` transition. A real coordinator must fix the template before
  scheduling new P3 assessments; that is backend data, not app code.
- The participant permission gap is out of scope because the app will not call participants.
- Submit is irreversible from mobile; a wrong submission is corrected by the web verifier's
  rejection path.
- The employees lookup is 374 rows in the live DB; cached once per user.
