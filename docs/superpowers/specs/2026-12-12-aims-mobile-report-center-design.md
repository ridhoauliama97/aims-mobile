# AIMS Mobile — Report Center and Bottom Navigation v1

Date: 2026-12-12
Status: approved
Source of truth: `Z:/aims/aims` (API + external report server), not `D:/Projects/panen/aims`.

## Intent

Add a three-item bottom bar (Beranda, Laporan, Profil) and make the Report tab a mirror of
the existing external Report Center catalog, limited to the four modules the mobile app
supports. A user whose role belongs to one mobile module lands directly on that module page
and sees only that module's reports. `SYSTEM_ADMIN` sees the four mobile modules.

Why: the external report server already exposes 253 reports (26 in the Internal Audit
category), and the web Report Center can run them. Field users should be able to list and
download those PDFs from the tablet without the web.

## Goals

- Bottom navigation with three destinations; state preserved per tab.
- Home landing: one mobile module → that module's list; two or more → module hub; no module
  → a clear empty state.
- Report tab lists the external catalog for the user's mobile module(s):
  - `Internal Audit` (26 reports)
  - `5S Management` (23)
  - `P3 Leadership` (26)
  - `Findings, NCR & CAPA` (24)
- `SYSTEM_ADMIN` sees exactly those four categories. Non-admin users see only the union of
  their module roles (the demo audit user sees Internal Audit only).
- Tapping a report opens a parameter sheet, runs an async report job, polls it, downloads
  the PDF to a temporary file, and opens it with the system PDF viewer.
- Parameter defaults: `status=completed`, period = current calendar year. The user can
  change them.
- Online-only; errors from the report server (503, job failure, timeout) are shown with a
  retry.

## Non-goals

- No native report data endpoints or new backend endpoints.
- No categories outside the four mobile modules (KPI, Training, Document, Kaizen, etc.).
- No in-app PDF viewer; the system viewer opens the downloaded file.
- No offline report generation, scheduled reports, saved report history, or report sharing.
- No change to the existing module flows, caches, or outbox.
- No server-side record filtering by division; the backend/external server remains the
  security boundary.

## Constraints

- The backend exposes the integration proxy:
  - `GET /reports/external-endpoints`
  - `GET /reports/external-endpoints/:id/catalog`
  - `POST /reports/external-endpoints/:id/run` `{type, params}`
  - `GET /reports/external-endpoints/:id/jobs/:jobId`
  - `GET /reports/external-endpoints/:id/jobs/:jobId/download`
- The current endpoint is `aims`, mode `async_job`, at `http://192.168.10.100:5007/reports`.
- The catalog returns 253 items. Each item is `{type, title, category, params}`. The actual
  parameter names in the four mobile categories are only `organization_unit_id`,
  `period_start`, `period_end`, `status`, and `audit_program_id` (the last only in the
  Annual Audit Plan report).
- Job status is `{id, type, status, progress, result: {fileName, size, generatedAt}, createdAt}`;
  observed statuses are `processing` and `completed`.
- The report server can be unreachable (`503 DEPENDENCY_UNAVAILABLE`); the UI must handle it.
- `reports:read` is required for the catalog and run endpoints. In the checked-in role
  definitions and the deployed database, only `EXECUTIVE_VIEWER` and `SYSTEM_ADMIN` have it;
  `AUDIT_MANAGER`, `AUDITOR`, `AUDIT_VERIFIER`, the 5S roles, the P3 roles, and the CAPA
  roles do not. The Report tab therefore requires a **deployment role-permission grant**
  (below) for field users.
- `audit_programs:read` is required to populate the Annual Plan program picker. Only
  `AUDIT_MANAGER` (and admin) have it; `AUDITOR`/`AUDIT_VERIFIER` do not.
- Report files are PDFs; Android cannot open them without a FileProvider-aware package.
- Existing session cookie is attached by `SessionInterceptor`; downloads must use the same
  Dio client, not an external browser URL.

## Deployment prerequisite

Grant the following role permissions in the deployed database through the existing
role-permission API (no code change):

- `reports:read` to `AUDIT_MANAGER`, `AUDITOR`, `AUDIT_VERIFIER`, `FIVE_S_COORDINATOR`,
  `FIVE_S_ASSESSOR`, `P3_COORDINATOR`, `P3_ASSESSOR`, `P3_VERIFIER`, `P3_LEADER`,
  `CAPA_VERIFIER`, `FINDING_OWNER`.
- `audit_programs:read` to `AUDITOR` and `AUDIT_VERIFIER` (needed for the Annual Audit Plan
  report picker). `AUDIT_MANAGER` already has it.

`SYSTEM_ADMIN` and `EXECUTIVE_VIEWER` already have `reports:read`. The demo user works today
because it also has `EXECUTIVE_VIEWER`; the production grant makes field roles work without
that extra role. If the grant is rejected, the Report tab remains admin/executive-only and
module users see the no-access state.

Applied in the deployed database on 2026-12-12: `reports:read` for all listed module roles,
and `audit_programs:read` for `AUDITOR` and `AUDIT_VERIFIER`; verified through the live API.

## Approaches considered

1. **Native report lists from module APIs** — reuse audit plans, 5S/P3 assessments, CAPA lists.
   Rejected: the real report list is the external catalog; the native lists duplicate the
   module pages and cannot produce Annual Plan, Closure, Load, Coverage, etc.
2. **Native backend report endpoints** — implement each report type in the API. Rejected:
   large backend project, and the external report server already implements all 253.
3. **Mirror the external catalog** (chosen) — fetch the catalog through the existing backend
   proxy, filter categories by mobile module role, run jobs, download PDFs.

## Module access

`ModuleAccess` maps role codes to a mobile module. A module is visible only when the role is
present and the corresponding read permission exists.

| Role | Module | Report category |
|---|---|---|
| `SYSTEM_ADMIN` | all four | all four |
| `AUDIT_MANAGER`, `AUDITOR`, `AUDIT_VERIFIER` | Audit Internal | `Internal Audit` |
| `FIVE_S_COORDINATOR`, `FIVE_S_ASSESSOR` | 5S | `5S Management` |
| `P3_COORDINATOR`, `P3_ASSESSOR`, `P3_VERIFIER`, `P3_LEADER` | P3 | `P3 Leadership` |
| `CAPA_VERIFIER`, `FINDING_OWNER` | CAPA | `Findings, NCR & CAPA` |

Rules:

- `SYSTEM_ADMIN` wins: all four modules and categories.
- Otherwise the union of the matching module roles, in the order Audit, 5S, P3, CAPA.
- `EXECUTIVE_VIEWER` alone does not add a category; it is not a mobile module role.
- `reports:read` is required for the Report tab. Without it, the tab shows a no-access state.
- Module permission guard: audit needs `audit_plans:read`; 5S needs any `five_s_*:read`; P3
  needs any `p3_*:read`; CAPA needs `corrective_actions:read`.

## Navigation

- `StatefulShellRoute.indexedStack` with three branches:
  - Home: `/home`, `/audits`, `/five-s`, `/p3`, `/capa`.
  - Report: `/reports`.
  - Profile: `/profile`.
- Module detail routes stay root-level, above the shell, so the bottom bar is hidden:
  `/audits/:planId`, `/executions/:executionId`, `/executions/:executionId/items/:itemId`,
  `/five-s/schedules/:id`, `/five-s/assessments/:id`, `/p3/schedules/:id`,
  `/p3/assessments/:id`, `/capa/:id`.
- `/home` redirects to the single module's list when exactly one module is accessible;
  otherwise it renders the hub (multi-module and `SYSTEM_ADMIN`).
- Tapping the active Home tab returns to its root (`initialLocation: true`).
- Remove the profile icon from the Home app bar and from the four module list app bars
  (Audit Saya, 5S Saya, P3 Saya, CAPA); Profile is the third tab.
- Redirect rules stay: restoring → `/splash`, unauthenticated → `/login`, authenticated at
  splash/login → `/home`.

## Report tab

- App bar title `Laporan`.
- One module: show that category's report list directly, with the category name as subtitle.
- Multiple modules: category tabs/chips in the same order as the module list; each shows its
  report list.
- Rows: report title (primary) and type code (secondary); chevron. No search in v1 (max 26
  items per category).
- Catalog fetch: endpoints → catalogs, merged in memory; pull-to-refresh and retry button.
- Loading skeleton and error state with the backend message.
- Categories not in the user's module set are dropped, even if the catalog contains them.

## Report parameters

The catalog currently supplies no labels, kinds, or options, but the live catalog only uses
four parameter families. Infer by parameter name:

| Name | Control | Default |
|---|---|---|
| `organization_unit_id` | searchable organization-unit picker (existing lookup) | none; required |
| `period_start` | date picker | Jan 1 of current year |
| `period_end` | date picker | Dec 31 of current year |
| `status` | dropdown (web's general set: `draft`, `open`, `active`, `in_progress`, `completed`, `approved`, `cancelled`, `inactive`) | `completed` |
| `audit_program_id` | searchable audit-program picker (`GET /audit-programs`; requires `audit_programs:read`) | first program if exactly one, else none |
| anything else | text field | empty |

- `completed` is the default because the user asked for finished reports; the server accepted
  `completed` for Annual Plan and Execution in the live check. The user can pick another
  status for reports whose vocabulary differs; an unused status yields an empty report.
- All parameters marked required must be filled before Run. If the user lacks
  `audit_programs:read`, the Annual Plan report remains listed but the program picker shows a
  permission message and Run is blocked for that report only.
- Submit shows a modal progress sheet with the progress percentage when available; closing it
  does not cancel the server-side job.
- Poll every 2 seconds; timeout after 120 seconds with a retry.
- On `completed`: download the PDF bytes via the authenticated Dio client, write to the app
  temporary directory as `<type>-<jobId>.pdf`, and open with `open_filex`.
- If the system has no PDF viewer, show a SnackBar with the saved path.
- On failure: show the message and a retry action; do not keep retrying automatically.

## Data and API layer

- Models:
  - `ReportEndpoint {id, name, systemCode, mode, baseUrl}`
  - `ReportCatalogItem {endpointId, type, title, category, params}` (the API attaches the
    owning endpoint when parsing each catalog row)
  - `ReportParam {name, label, kind, required, options}`
  - `ReportJob {id, type, status, progress, fileName, sizeBytes}`
- `ReportCenterApi` (Dio): endpoints, catalog, run, job, download.
- `ReportCenterRepository`: fetch and merge endpoint catalogs; map `AppFailure`.
- Providers:
  - `reportEndpointsProvider` / `reportCatalogProvider` (FutureProvider, invalidated on
    pull-to-refresh).
  - A `ReportRunController` (Notifier) for the sheet: idle/running/failed state, current
    progress, saved file path.
- No cache or outbox: reports are online-only.
- Use the existing `organizationUnitsProvider`; add `auditProgramsProvider` backed by
  `GET /audit-programs?page_size=500`.
- Add `open_filex` to `pubspec.yaml`.

## UI shell

- Material 3 `NavigationBar` with three destinations:
  - Beranda: `Icons.home_outlined` / `Icons.home`.
  - Laporan: `Icons.bar_chart_outlined` / `Icons.bar_chart`.
  - Profil: `Icons.person_outline` / `Icons.person`.
- Labels in Bahasa Indonesia.
- The bar uses the existing surface/border colors; no new theme.
- The report parameter sheet is a `showModalBottomSheet` with a scrollable form and safe-area
  padding.

## Error handling

- Catalog/endpoints 503 → error card with "Coba lagi".
- Run failure → sheet error text; user can retry.
- Download failure → message; job can be re-downloaded? v1 retries the run; acceptable.
- No reports for the role → "Tidak ada laporan untuk peran Anda."
- Unauthenticated/401 keeps the existing session logout behavior.

## Tests

- Unit: role → module/category mapping (audit-only, admin, multi-role, no module).
- Unit: parameter inference and defaults; required validation.
- Unit: repository merges catalogs, maps failures; job poll success/failure/timeout.
- Widget: bottom bar switches tabs and preserves branch state.
- Widget: `/home` lands on `/audits` for audit-only; hub for admin; empty state for no module.
- Widget: report tab shows 4 categories for admin, only Internal Audit for audit-only; error
  state; empty state.
- Widget: parameter sheet defaults (completed, current year), required fields, run enabled.
- Integration smoke: existing boot test still passes; optionally add a device check for the
  report list.
- Device E2E with `demo_ia_report`: home = Audit Saya; Report = 26 Internal Audit reports;
  run Audit Closure for the Internal Audit unit; download and open the PDF. Admin sees four
  categories.
- Verify no category outside the role is visible.

## Rollout

- Version `1.0.0+4` (next build).
- No backend code changes. The deployment role-permission grant in "Deployment
  prerequisite" is a data change and must be applied for field users.
- README: add the report tab behavior, `open_filex`, and the demo user.
- APK signed with the existing release keystore; update the tablet without uninstalling.

## Open builder calls

- Category tabs vs. chips for multi-module users: tabs (consistent with module lists).
- Status options are the web's general set; `completed` is the default.
- Multiple endpoints: merge all and de-duplicate by category+type; the current deployment has
  one endpoint.
- Report list ordering follows the catalog order.
- If `audit_programs:read` is not granted, the Annual Plan report is listed but blocked at
  the program picker; do not hide it silently.
