# AIMS Mobile — Permission-Aware CRUD and Division Demo Users

Date: 2026-12-14
Status: proposed
Scope: `D:\Projects\panen\aims_mobile` (mobile) with data seed against `iams_db` via the running API.

## Intent

Make the four mobile modules usable as real field tools, not only execution/view
screens, and make role + division differences visible in the demo.

Two parts:

1. Add create/update actions to the mobile app for Audit Internal, 5S, P3, and
   CAPA. Actions follow the authenticated user's backend permissions and are
   hidden when the user cannot perform them. The backend remains the source of
   truth for authorization and organization scope.
2. Seed demo users, one per role/position in each module, linked to employees and
   scoped to their division, plus one demo record per module so the flow can be
   followed immediately after login.

Master-data CRUD (users, organization, templates, areas, QMS masters) stays in
the web app.

## Goals

- Create an audit plan from mobile with the same required fields as the web/API.
- Create 5S and P3 schedules from mobile.
- Create a finding (manual) and a CAPA from a finding on mobile.
- Update finding/CAPA content that the backend allows, and run workflow actions
  already returned by the API (`actions`).
- Show create/edit controls only when the user holds the matching permission.
- Seed 11 demo users with employee links, roles, and access scopes.
- Add the missing ISO 9001, QMS, audit programme/checklist, and P3 QMS context
  so all four workflows can actually run.
- Seed one demo record per module in a state where the next step is obvious.
- Keep all existing mobile behavior and tests working.
- Add one backend endpoint to activate a QMS profile, because the current API
  can create profiles only as drafts. Everything else is data added through the
  existing admin API.

## Non-goals

- Replacing the web master-data screens.
- Hard delete. The backend uses terminal statuses and transitions; mobile will
  offer cancel/transition actions only where the API exposes them.
- Offline create for the new forms. New plan/schedule/finding/CAPA creation is
  online-only because it needs live lookups and server validation. Existing
  offline behavior for audit responses, assessments, and CAPA evidence stays.
- Reworking the report center, tutorial, theme, or login.
- Creating a template editor, QMS governance UI, or user administration in mobile.

## Constraints

- Auth is cookie-only (`aims_session`), 8-hour fixed session, no bearer/refresh.
- Backend permission codes are `resource:action`; organization scope is enforced
  by the API. Out-of-scope reads return 404, writes 403.
- Pagination max `page_size=500`; mobile lookups use a searchable picker with a
  smaller page size.
- No OpenAPI. Payloads come from the API schemas and existing mobile models.
- The API returns workflow `actions` on detail screens; use them for transitions
  instead of recomputing workflow state in mobile.
- Demo seed runs against `iams_db` (`http://192.168.11.2:3200`). A database backup
  is taken before the first write. The shared demo password comes from
  `DEMO_PASSWORD`, never from committed code.
- Backend addition: `POST /api/v1/qms-profiles/:id/activate` with permission
  `qms_profiles:update`. It activates a draft profile, makes it the default, and
  clears the previous default in one transaction. Idempotent when already
  active.
- The demo uses ISO 9001 for audit, 5S, and P3. Existing ISO 14001 rows stay
  untouched.
- Mobile release version becomes `1.0.0+6`.

## Approaches considered

### Seed method

1. **API-driven seed (chosen).** A small Node script creates employees, users,
   scopes, and roles through the admin API, then logs in as the demo users to
   create demo records through the real endpoints. It keeps audit trail,
   password hashing, and workflow validation. It is rerunnable with existence
   checks.
2. Prisma seed CLI. Faster, but bypasses workflow/history and may leave
   inconsistent demo states. Rejected.
3. Manual web UI. Slow and not reproducible. Rejected.

### CRUD UI

1. **Route-based forms plus a reusable lookup picker (chosen).** Add one form
   screen per create action, backed by the existing repository/controller
   patterns. Permission helper hides actions. Detail transitions use API
   `actions`. This matches the current app structure.
2. Generic schema-driven form builder. Overkill for four forms and would add a
   new abstraction with no reuse beyond this phase.
3. WebView for create. Rejected: not native, cookie/session fragile, and poor
   field usability.

## Demo users

All usernames are lowercase slugs. Display names use the requested
`Demo User - <position/division>` format. Employees are created first, then the
user is linked through `employee_id`.

| # | Display name | Username | Employee no. | Home unit | Role | Data scope |
|---|---|---|---|---|---|---|
| 1 | Demo User - Kepala Departemen Audit Internal | demo.audit.head | DEMO-AUD-HEAD | Internal Audit | AUDIT_MANAGER | Internal Audit + Produksi Inject |
| 2 | Demo User - Anggota Audit Internal | demo.audit.member | DEMO-AUD-MEMBER | Internal Audit | AUDITOR | Internal Audit + Produksi Inject |
| 3 | Demo User - Manager Audit Internal | demo.audit.manager | DEMO-AUD-MANAGER | Internal Audit | AUDIT_MANAGER | Internal Audit + Produksi Inject |
| 4 | Demo User - Koordinator 5S | demo.5s.coordinator | DEMO-5S-COORD | Area Produksi A | FIVE_S_COORDINATOR | Area Produksi A |
| 5 | Demo User - Assessor 5S | demo.5s.assessor | DEMO-5S-ASSESSOR | Area Produksi A | FIVE_S_ASSESSOR | Area Produksi A |
| 6 | Demo User - Koordinator P3 | demo.p3.coordinator | DEMO-P3-COORD | Produksi Inject | P3_COORDINATOR | Produksi Inject |
| 7 | Demo User - Assessor P3 | demo.p3.assessor | DEMO-P3-ASSESSOR | Produksi Inject | P3_ASSESSOR | Produksi Inject |
| 8 | Demo User - Verifikator P3 | demo.p3.verifier | DEMO-P3-VERIFIER | QA | P3_VERIFIER | Produksi Inject + QA |
| 9 | Demo User - Pemimpin Shift Produksi | demo.p3.leader | DEMO-P3-LEADER | Produksi Inject | P3_LEADER | Produksi Inject |
| 10 | Demo User - Pemilik Temuan | demo.capa.owner | DEMO-CAPA-OWNER | Produksi Inject | FINDING_OWNER | Produksi Inject |
| 11 | Demo User - Verifikator CAPA | demo.capa.verifier | DEMO-CAPA-VERIFIER | QA | CAPA_VERIFIER | Produksi Inject + QA |

Password: one value from `DEMO_PASSWORD`. Demo accounts are active but hold only
module roles, never `SYSTEM_ADMIN`.

### Access scopes

Five organization scopes are created:

- `DEMO-AUDIT-IA` → Internal Audit plant, no descendants.
- `DEMO-AUDIT-PROD` → Produksi Inject plant, no descendants.
- `DEMO-5S-AREA-A` → Area Produksi A, no descendants.
- `DEMO-P3-PROD` → Produksi Inject plant, no descendants.
- `DEMO-QA` → QA plant, no descendants.

Audit users get both `DEMO-AUDIT-IA` and `DEMO-AUDIT-PROD` because the audit
team's home is Internal Audit while the audited unit is Produksi Inject.
P3/CAPA verifiers get both production and QA. This makes the division boundary
visible in every module.

## Master data prerequisites

The current `iams_db` cannot run a complete audit flow: the only ISO standard is
ISO 14001, the audit lifecycle requires an active ISO 9001 QMS profile, the
existing audit programme is incomplete, no retention class is active, and no
ISO 9001 checklist exists. P3 also lacks a QMS operational control in its
production unit. The seed adds these through the admin API before creating demo
records. Because the public API can create a QMS profile only as a draft, the
backend activation endpoint from the constraints is a prerequisite.

| # | Data | Why it is needed |
|---|---|---|
| 1 | ISO 9001 standard `DEMO-ISO9001` + version `2026` | Company baseline; audit lifecycle requires ISO 9001 |
| 2 | QMS profile `DEMO-QMS-ISO9001` created as draft, then activated/default via the new endpoint | Audit programme, 5S, and P3 need an active QMS profile |
| 3 | QMS retention class `DEMO-AUDIT-7Y` (active) | Audit programme requires an active retention class |
| 4 | Audit question bank `DEMO-QB-ISO9001` with the ISO 9001 version | Audit start matches the checklist question-bank version to the programme profile |
| 5 | Audit checklist template `DEMO-CHK-ISO9001` linked to the question bank, with a published version containing one section and one item | Audit start requires a published checklist version |
| 6 | Audit programme `DEMO-PRG-IA-2026` (active, owner = Audit Head, period 2026, objectives/methods/reporting, QMS profile, retention) | Audit plans must belong to a complete, active programme |
| 7 | QMS operational control `DEMO-OPC-P3` at Produksi Inject, owner = P3 Leader employee | P3 schedule transition requires an active control in the schedule unit |
| 8 | P3 Leader Standard Work `DEMO-LSW-P3` at Produksi Inject with QMS context | Supplies leader, unit, QMS profile/control, objective, criteria, and evidence to the P3 form |
| 9 | QMS operational control `DEMO-OPC-5S` at Area Produksi A and the area's QMS defaults (profile, control, owner, objective, criteria, evidence) | Mobile 5S schedule creation inherits the context from the area |
| 10 | Existing published 5S and P3 template versions | Reused; no new 5S/P3 templates are created |

The seed is idempotent by code/name. It does not modify existing standards,
programmes, templates, or areas except for filling the 5S area's empty QMS
defaults. Existing ISO 14001 data stays.

## Demo records

The seed creates only records with a `DEMO -` title prefix and checks for an
existing record before creating. Existing demo content is untouched.

| Module | Record | State after seed | Who continues it |
|---|---|---|---|
| Audit | Plan under Produksi Inject, programme `DEMO-PRG-IA-2026`, lead = Audit Head, auditor = Audit Member, audit scope Produksi Inject, schedule; execution started with the demo checklist | plan `in_progress`, execution `in_progress` | Auditor fills responses/evidence and submits; Manager verifies and closes |
| 5S | Schedule on Area Produksi A, assessor = 5S Assessor, current template version, QMS inherited from the area | `scheduled` (seed performs `schedule`) | Coordinator starts; Assessor fills; Coordinator calculates/closes |
| P3 | Schedule on Produksi Inject, leader/unit/QMS from `DEMO-LSW-P3`, assessor = P3 Assessor, published template version | `scheduled` (seed performs `schedule`) | Coordinator starts; Assessor submits; Verifier verifies |
| CAPA | Finding under Produksi Inject, assigned to CAPA Owner, plus one CAPA submitted for verification with a placeholder evidence file. Also an audit-linked finding `DEMO - Temuan Audit Produksi` under `AP-2026-0003`, assigned to the owner, with an open `DEMO - CAPA Audit Produksi` | manual finding `assigned`; manual CAPA `submitted_for_verification`; audit finding `assigned`; audit CAPA `open` | Owner updates CAPA; Verifier reviews; the audit CAPA shows under the Audit source filter |

If a required prerequisite cannot be created because the API rejects it, the
seed stops with the exact payload and error; it does not write a half-valid
record. A `--dry-run` prints the full creation sequence first.

## Mobile behavior

### Permission helper

Add `lib/features/auth/permissions.dart` with:

- `bool can(UserProfile profile, String code)`
- `bool canAny(UserProfile profile, Iterable<String> codes)`
- `bool canAll(...)`

`UserProfile.permissions` is already populated from `/auth/me`. Use the helper
for create/edit buttons and FABs. Use the API `actions` arrays for workflow
transitions.

### Findings surface

There is no manual finding CRUD in this phase. Findings are raised where the
non-compliance is found (audit response, 5S gap, P3 gap), which the existing
mobile flows already do. The CAPA module becomes **Temuan & CAPA** with two
tabs:

- **Temuan**: `FINDING_OWNER` sees findings assigned to them from
  `/home/my-work`; managers/verifiers/auditors see `GET /findings` filtered by
  status and scope. Tapping a row opens a finding detail with the item data and
  a `Buat CAPA` button when `corrective_actions:create` is present.
- **CAPA**: the existing CAPA list and detail, with create/edit/evidence and
  comment-only transitions.

No new bottom-bar tab. The CAPA branch hosts both tabs.

### Create actions

| Screen | Control | Permission |
|---|---|---|
| Audit list | FAB `Buat Audit` | `audit_plans:create` |
| 5S list | FAB `Buat Jadwal 5S` | `five_s_schedules:create` |
| P3 list | FAB `Buat Jadwal P3` | `p3_schedules:create` |
| Finding detail | `Buat CAPA` | `corrective_actions:create` |
| Audit/5S/P3 detail | existing finding/transition actions | API `actions` |

### Role-based list queries

The current app always shows “my” records. For the demo roles to see the shared
record, list queries follow the role:

| Module | Roles | Query |
|---|---|---|
| Audit | `AUDIT_MANAGER`, `AUDIT_VERIFIER` | all plans in scope; no `mine` |
| Audit | `AUDITOR` | `mine=true` |
| 5S | `FIVE_S_COORDINATOR` | all schedules in scope |
| 5S | `FIVE_S_ASSESSOR` | `assessor_user_id=<me>` |
| P3 | `P3_COORDINATOR`, `P3_VERIFIER`, `P3_LEADER` | all schedules in scope |
| P3 | `P3_ASSESSOR` | `assessor_user_id=<me>` |

Titles follow the query: “Audit Internal”/“5S”/“P3” for all-scope roles,
“Audit Saya”/“5S Saya”/“P3 Saya” for mine-only roles. P3 Leader is read-only and
sees all P3 schedules in their scope; the backend has no leader-user filter.

### Visual direction and interaction

Keep the current warm editorial theme: Plus Jakarta Sans, paper/surface/ink/blue,
10px radius, hairline borders. OpenCode is not used. The polish is limited to
headers, title/description hierarchy, scroll affordance, and interaction
feedback on the CRUD surfaces.

**Header and title/description**

- Add a shared `MobilePageHeader`:
  - optional eyebrow in IBM Plex Mono 11 uppercase (module or step),
  - title in `headlineSmall` 24/30 700,
  - description in `bodyMedium` 14/20 muted, max two lines,
  - optional trailing action.
  - Padding 16–20, one hairline or 16px gap before content.
- New CRUD surfaces use the header: the 5S/P3/audit forms and the finding/CAPA
  tabs. Existing Audit/5S/P3 list app bars and tabs stay as they are; no
  duplicated title. Form screens use a step eyebrow (`01 / 03`).
- Section headers use a small kicker, title, and hairline; long copy is trimmed
  in the source, not with ellipsis.
- A 120ms fade/slide enters the header once; skipped when
  `MediaQuery.disableAnimations` is true.

**Scroll affordance**

- Add a `ScrollablePage` wrapper around the new list/form bodies:
  - one `ScrollController`; no nested vertical scrollables;
  - `Scrollbar(thumbVisibility: true, thickness: 2, radius: 1, interactive:
    true)` while the content overflows;
  - bottom padding 24 + safe area; top/bottom 12px gradient fade when content
    is clipped;
  - a small `ScrollCue` (`chevron_down` + `Gulir`) at the bottom when the page
    is at the top and `maxScrollExtent > 0`; hides after 24px of scrolling.
- Lists also get pull-to-refresh and a `ScrollToTop` button after 400px.
- Forms get a sticky bottom action bar above the keyboard: white surface,
  hairline top, primary/secondary actions, safe-area padding; the scroll body
  reserves the bar height. No scroll cue when the form fits.

**Interaction**

- Audit wizard: tappable 3-step progress, 200ms animated step change,
  expandable team/scope rows, add/remove with selection haptic, inline field
  errors, disabled/loading primary button, and an unsaved-changes guard.
- Lookup picker: search with 300ms debounce, loading/empty/error states,
  selection haptic, and return focus to the form.
- Buttons and rows use InkWell press states; success shows a snackbar; the first
  invalid field receives focus.
- Respect reduced motion and 1.3× text scale; touch targets stay at least 48dp.
- Use Flutter built-ins only; no new dependency for the polish.

### Mobile action subset

Mobile supports create/edit and transitions that need only a comment. Actions
that need extra business input stay web-only for this phase:

- 5S `complete` (`verification_summary` + `effectiveness_result`);
- P3 `verify` (same two fields);
- CAPA effectiveness review, CAPA close, and finding assignment.

Audit `schedule` is performed by the create wizard; audit `start` is supported
with a published-checklist picker.

The app filters the API `actions` array to the supported set and shows a
`Selesaikan di web` note for the rest. No action is silently hidden.

### Forms

**Audit plan** (`/audits/new`) is a three-step wizard that creates a startable
plan, not only a draft:

1. **Rencana**: programme, title, objective ≥20 chars, audit type, organization
   unit, planned start/end, lead auditor, risk basis, process importance,
   previous results summary, scope basis, changes affecting QMS, audit criteria.
2. **Tim & scope**: one or more auditors (user, employee, role, lead flag,
   independence statement, competence basis) and one or more audit scopes
   (organization unit + ISO standard version resolved from the programme's QMS
   profile).
3. **Jadwal**: schedule date/time and location.

On finish the app calls, in order: `POST /audit-plans`, add scopes and auditors,
add the schedule, then `plan` and `schedule` transitions. The plan detail then
shows `Mulai audit`; starting asks for a published checklist version and calls
the `start` transition. The seed still provides a pre-started execution for the
Auditor demo.

**5S schedule** (`/five-s/new`): area, title, scheduled start, assessor. The
template comes from the area's current template; QMS fields inherit from the
area. Uses area and user lookups.

**P3 schedule** (`/p3/new`): Leader Standard Work, title, scheduled start,
assessor, published template version. The leader employee, organization unit,
QMS profile, operational control, objective, success criteria, and evidence
expectation are derived from the selected Leader Standard Work. This keeps the
form usable by `P3_COORDINATOR`, which has `leader_standard_work:read` but not
QMS lookup permissions. Uses LSW, user, and template lookups.

**CAPA** (from finding): title, action type, planned start, due date, root
cause optional. `POST /findings/:id/corrective-actions`.

### Lookup picker

One reusable bottom-sheet picker:

- calls a path with `q`, `page=1`, `page_size=50`;
- shows a search field, loading/error/empty states, and a list;
- returns the selected row;
- caches the first page per lookup for the form session.

Supported lookups: `/audit-programs`, `/organization-units`, `/users`,
`/employees`, `/five-s-areas`, `/p3-templates`, `/leader-standard-work`,
`/audit-checklist-templates`.

### Update and transitions

- Finding/CAPA edit forms use `PATCH`, limited to the fields the backend accepts
  in editable states.
- Detail transition buttons use the existing `actions` array; labels map to
  Indonesian action names. Each transition shows a confirmation and optional
  comment where the API requires it.
- No hard delete; cancel actions appear only when the API lists them.

### Error handling

- 403: hide the action after refresh and show "Akses ditolak".
- 422/400: map `details[].path` to form fields.
- 404: treat as out-of-scope and return to the list.
- Session expired (401): existing session flow sends the user to login.

## Seed script

`tool/seed_demo_divisions.mjs` in the mobile repo, Node 22, built-in `fetch`,
no dependencies.

Environment:

- `AIMS_BASE_URL` (default `http://192.168.11.2:3200`)
- `ADMIN_USERNAME`, `ADMIN_PASSWORD`
- `DEMO_PASSWORD`
- `SEED_CONFIRM=yes` required for writes

Steps:

1. Login as admin and read roles, units, and templates.
2. Ensure the master data prerequisites: ISO 9001 standard/version, QMS profile
   (create draft, then `POST /qms-profiles/:id/activate`), retention class,
   question bank, checklist template/version (publish it), audit programme, P3
   operational control, P3 Leader Standard Work, and the 5S area QMS defaults.
   The seed stops if the backend does not expose the activation endpoint.
3. Ensure the five access scopes.
4. Ensure employees by `employee_number`.
5. Ensure users by username with `employee_id`, create roles and user-scope
   links, and update display names if they already exist.
6. Log in as the responsible demo user and create the demo records, checking
   titles first. For audit, add the scope, auditor team, and schedule, transition
   to `scheduled`, then start the execution as the Audit Member. For 5S/P3, create
   the schedule and perform `schedule` so it is startable. For CAPA, create the
   finding/CAPA, upload a small placeholder PDF as evidence, and submit one CAPA
   for verification.
7. Print a table of usernames, roles, units, and the demo record IDs.
8. `--dry-run` prints the planned creates without writing.

The script never deletes users or records. A JSON run report with created IDs is
written to `tool/.seed-demo-last-run.json` (gitignored) for manual cleanup.

## Testing

- Unit: permission helper; form validators; payload builders; action-label map.
- Widget: FAB visibility for manager/assessor/verifier; required-field errors;
  lookup selection; transition button from API `actions`; `MobilePageHeader`
  hierarchy; `ScrollablePage` shows the bar/cue only when content overflows;
  sticky footer stays above the keyboard; wizard step change and add/remove
  rows; reduced-motion path.
- Seed: `--dry-run` against the running API; then one manual run with
  `SEED_CONFIRM=yes`; verify idempotency by running twice.
- Manual E2E with the 11 users: login, landing module, create/continue one
  record, confirm division scope blocks foreign data.
- `flutter analyze` and full `flutter test`.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Demo accounts in a shared DB | Module roles only, shared password from env, backup before seed, run report for cleanup |
| Audit plan form has many required fields | Mirror the API schema; show a completeness summary; test with the seeded programme and checklist |
| Adding ISO 9001/QMS master data | Create only the minimal demo baseline with `DEMO-` codes; do not modify existing standards, profiles, or templates; dry-run first |
| QMS profile activation endpoint | Small backend addition with a unit test; rebuild/reload the API before the seed; seed refuses to proceed when the endpoint is absent |
| ISO 9001 checklist mismatch | Create the question bank and checklist together from the same ISO version; the seed verifies the published version's question bank before creating the audit plan |
| API-driven seed partially fails | Idempotent steps, run report, no deletes; rerun safely |
| Scope mismatch hides demo data | Scopes explicitly include both home and audited/verification units; E2E checks each user |
| No backend changes | All actions use existing endpoints; if a required lookup is missing, stop and report instead of adding backend code |
| P3 QMS lookup permission | The mobile form derives QMS context from the selected Leader Standard Work instead of calling QMS lookup endpoints |

## Open decisions (builder calls)

- Demo password source: `DEMO_PASSWORD` environment variable.
- Audit team scope: Internal Audit + Produksi Inject.
- Verifier scopes: production + QA.
- Seed lives in the mobile repo because it is API-only and supports mobile demos.
- Mobile version: `1.0.0+6`.
- Audit create uses the B2 three-step wizard (plan, team/scope, schedule).
- The company standard is ISO 9001; the seed creates the ISO 9001 baseline and
  activates `DEMO-QMS-ISO9001` through the new backend endpoint. Existing
  ISO 14001 data is left intact.
- Visual direction stays on the current warm editorial theme; OpenCode is not
  used. Header/title polish, scroll affordance, and interaction feedback are in
  scope for the CRUD surfaces.
- Findings are read from the module flows; no manual finding create screen.

## Approval

This design needs approval before implementation planning. After approval:
write the implementation plan, then execute task by task with tests.
