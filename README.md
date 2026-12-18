# AIMS Mobile

Android field app for **AIMS — Audit Improvement Management System** (see `PRD_AIMS_Audit_Improvement_Management_System_v4.0.pdf`). Covers four modules: Audit Internal (create a startable plan, checklist, findings, evidence, submit), 5S (create a schedule, patrol and assessment), P3 (create a schedule from Leader Standard Work, field leader assessment), and Temuan & CAPA (findings plus owner execution: create, root cause, plan, due date, evidence, submit). Answers, assessments, plan text, and photos are kept locally when the company WiFi drops and are synced when it returns. A Beranda / Laporan / Profil bottom bar links the module hub, the external report catalog for the user's module, and the profile.

The UI uses Plus Jakarta Sans with a warm editorial palette (paper background, navy ink, blue actions), a custom bottom bar, and a home dashboard with a status chart and the previous workday's last task. Lists and forms use a shared page header, visible scrollbar with a “Gulir” cue, and a sticky action bar. A five-step guided tutorial runs once per user on Beranda and can be replayed from Profil. Current release: `1.0.0+6`.

Backend: NestJS + Fastify + PostgreSQL in `Z:\aims\aims` (the API at `/api/v1`).

## Prerequisites

- Flutter 3.50+ / Dart 3.14+ (the project was created with Flutter 3.50.2).
- Android device or emulator (minSdk 24).
- The AIMS API reachable from the device.

## Run

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://<LAN-IP>:<port>
```

The Android emulator falls back to `http://10.0.2.2:4000`. For a physical tablet on the company WiFi, pass the server LAN IP (this deployment uses `192.168.11.2:3200`).

The release build has no fallback: `API_BASE_URL` must be provided through `config/release.json` (see Build).

## Backend prerequisites

- `GET /api/v1/audit-plans` supports `mine`. Audit Manager/Verifier and system admins list all plans in scope; an Auditor lists `mine=true`. Each field auditor still needs an access scope covering the audited unit(s), or scope `ALL`.
- 5S/P3 lists omit `assessor_user_id` for Coordinator/Verifier/Leader (all in scope) and set it to the current user for an Assessor.
- `POST /api/v1/qms-profiles/:id/activate` must be deployed. The mobile CRUD demo creates the ISO 9001 QMS profile as a draft, then activates it.
- Run `prisma migrate deploy` before deploying the API. Migration `20261215000000_finding_audit_plan_source` widens the `finding_source_links.source_type` check constraint to allow `audit_plan`; without it `POST /findings` with `audit_plan_id` returns `400`.
- The audit programme needs a published checklist whose ISO version matches the programme profile, and an active ISO 9001 QMS profile plus retention class. The seed below creates these.
- Report access needs `reports:read` on the module roles (`AUDIT_*`, `FIVE_S_*`, `P3_*`, `CAPA_VERIFIER`, `FINDING_OWNER`) and `audit_programs:read` on `AUDITOR`/`AUDIT_VERIFIER` for the Annual Audit Plan picker. These grants are applied in the deployed database.
- The external report integration endpoint `aims` (`/reports/external-endpoints`) must be active and reachable from the API server.

## Demo data

`tool/seed_demo_divisions.mjs` creates the division demo set through the admin API. It is idempotent by username, code, and title, and never deletes data.

- 11 users: `demo.audit.{head,member,manager}`, `demo.5s.{coordinator,assessor}`, `demo.p3.{coordinator,assessor,verifier,leader}`, and `demo.capa.{owner,verifier}`. Display names follow `Demo User - <position/division>`.
- 5 access scopes: Internal Audit, Produksi Inject (audit), Area Produksi A, Produksi Inject (P3), and QA.
- ISO 9001/QMS master data: standard and version, an active default QMS profile, retention class, question bank, published checklist, audit programme, P3 operational control + Leader Standard Work, and 5S operational control + area QMS defaults.
- Demo records: an in-progress audit execution, scheduled 5S and P3 schedules, a manual finding with a CAPA submitted for verification (with a placeholder PDF), and an audit-linked finding with an open CAPA.

Preview the plan without writing:

```bash
AIMS_BASE_URL=http://192.168.11.2:3200/api/v1 node tool/seed_demo_divisions.mjs --dry-run
```

Apply it (back up `iams_db` first):

```bash
AIMS_BASE_URL=http://192.168.11.2:3200/api/v1 \
ADMIN_USERNAME=<admin> ADMIN_PASSWORD=<admin-password> \
DEMO_PASSWORD=<demo-password> SEED_CONFIRM=yes \
node tool/seed_demo_divisions.mjs
```

The last run writes `tool/.seed-demo-last-run.json` (gitignored). All demo users share `DEMO_PASSWORD`; they hold only module roles, never `SYSTEM_ADMIN`.

## Quality gate

```bash
flutter analyze
flutter test
```

Current suite: 383 unit and widget tests covering the four modules, the audit plan wizard and its local draft, Audit Home work queue, the 5S/P3 create forms, findings and CAPA create, source filters, audit manager verification, role-based list scopes, the lookup picker, the module access resolver, the report catalog/parameters/job runner, per-user storage, list/detail caches, offline outbox ordering/retry, evidence idempotency, CAPA field recovery, submit/transition guards, and session isolation.

On a connected device or emulator, run the boot smoke test with:

```bash
flutter test integration_test -d <device-id>
```

## Build

Release builds read the API URL from `config/release.json` and require the release keystore:

```bash
bash tool/build_release.sh
```

The script runs `flutter build apk --release --dart-define-from-file=config/release.json` and writes a versioned APK to `build/app/outputs/flutter-apk/aims-mobile-<version>.apk`.

Signing setup (one-time, local only — both files are gitignored):

- `android/keystore/aims-release.jks` holds the release key.
- `android/key.properties` holds its passwords and alias.
- Back up both files outside the repo. Losing the keystore means installed apps can no longer be updated.

Before each release, raise the build number in `pubspec.yaml` (for example `1.0.0+2` → `1.0.0+3`) so Android accepts the update. APKs signed with a different key cannot update an installed app; auditors must uninstall first (which clears local outbox data).

## Distribution

Stable download link for users (always points to the latest release asset named `aims-mobile.apk` in the public distribution repo `aims-mobile-releases`, which holds APKs and release notes only — no source):

- Download APK: https://github.com/ridhoauliama97/aims-mobile-releases/releases/latest/download/aims-mobile.apk
- Release notes: https://github.com/ridhoauliama97/aims-mobile-releases/releases/latest

Auditors install the APK manually:

1. Open the download link on the Android device (or send the versioned APK file / LAN share link).
2. Allow "Install from unknown sources" for the browser/file manager and dismiss the Play Protect warning.
3. Install over the previous version; keep the previous APK until the new one is confirmed working.

When publishing a new release, upload the built APK as an asset named `aims-mobile.apk` on a new GitHub Release in `ridhoauliama97/aims-mobile-releases` (tag e.g. `v1.0.0-build.20`) so the stable link above keeps working. The source repo `ridhoauliama97/aims-mobile` can be private without breaking the download link.

In-app update: **Profil → Tentang** checks the latest release in `aims-mobile-releases` (tag must contain `build.<N>`, asset `aims-mobile.apk`), downloads the new APK with progress, and opens the Android installer. If Android asks for "install unknown apps" permission for AIMS, use **Buka Pengaturan**, then **Coba lagi**.

## Navigation and reports

- Bottom bar: **Beranda**, **Laporan**, **Profil**.
- Login for a single-module Audit user lands directly on **Beranda**; single-module 5S/P3/CAPA users land on their module list.
- Beranda shows:
  - single-module Audit user: the PRD-aligned Audit Home from `GET /home/my-work` (`audit` block): **Langkah Berikutnya** (next best action), summary tiles **Tugas Saya / Terlambat / Menunggu Diselesaikan / SLA Risk / Pengecualian** (tap to filter), **Target vs Aktual** audit progress, the saved Rencana Audit draft card, the audit work list, **Lihat semua audit**, and **Rencana baru** when the user has `audit_plans:create`; no Lead/Anggota chip;
  - **Lihat semua audit** opens the audit list (**Semua Audit** for managers/verifiers, **Audit Saya** for auditors) with tabs **Semua / Akan datang / Berjalan / Selesai**;
  - other users (including multi-module/admin): the shared dashboard header (greeting, Ringkasan chart, last task from the previous Monday–Friday) above the landing content:
    - one module: that module's list;
    - two or more modules: a filtered module hub (a `SYSTEM_ADMIN` sees all four);
    - zero modules: the empty state, without the header or the tutorial.
- The Audit Home queue is scoped by the backend: an auditor sees assigned `scheduled`/`in_progress` audits; a manager sees actionable audits in scope; a submitted audit from the same user is excluded unless self-verification is enabled for the unit.
- The dashboard chart counts the user's tasks per module (done, running, waiting, other) from the same list endpoints, so an unavailable module keeps its row with a dash instead of hiding the others.
- The tutorial highlights Beranda, the chart, the last task, Laporan, and Profil. It is stored per user as `tutorial.seen.<userId>` and is marked seen on Lewati or Selesai; Profil → Panduan aplikasi replays it.
- Laporan mirrors the external report catalog through the backend integration and filters it to the user's mobile module:
  - `Internal Audit` (26 reports), `5S Management`, `P3 Leadership`, `Findings, NCR & CAPA`.
- Each report opens a parameter sheet (`organization_unit_id`, period, status, and `audit_program_id` when required), runs an async job, downloads the PDF, and opens it with the system viewer.
- Status defaults to `completed`; the report server validates other values. Reports are online-only.
- Test account: `demo_ia_report` (AUDIT_MANAGER; password shared with the test team) sees only the Internal Audit category. Admin sees the four mobile categories.

## Storage layout

```text
<app support>/users/<userId>/
  cache/...
  lists/plans.json
  plans/<planId>.json
  executions/<executionId>.json
  drafts/audit-plan.json
  media/audit-<itemId>-<timestamp>.jpg
  outbox.json
```

Cache and outbox are per user. Logging out keeps them; the login screen never mixes one user's queue with another. "Keluar dan buang data" deletes only the current user's directory.

## Mobile create and edit

- **Audit**: the list FAB opens a three-step wizard (Rencana → Tim & scope → Jadwal). Step 3 has an optional **Temuan** section; a filled title and description create the finding in the same request and link it to the plan. The wizard creates the plan, scope, auditor team, schedule, and finding, then transitions the plan to `scheduled`. Start uses the existing published-checklist picker. A partial failure keeps the plan id and retries without creating a second plan. Wizard input is saved locally per user (`drafts/audit-plan.json`, 500 ms debounce, versioned); reopening shows **Draft dipulihkan** with **Buang draft**. A successful create clears the draft; a failed submit keeps it. Submission remains online-only.
- **5S**: the list FAB creates a schedule from an area, title, start time, and assessor, then performs `schedule`.
- **P3**: the list FAB creates a schedule from Leader Standard Work, a published template, an assessor, and a start time. Leader employee, unit, QMS profile/control, objective, criteria, and evidence are derived from the LSW; incomplete QMS context blocks submit.
- **Temuan & CAPA**: two tabs. A Finding Owner sees assigned findings from `/home/my-work`; other readers see `/findings`. Finding detail opens “Buat CAPA” (title, action type, planned start, due date, optional root cause), then refreshes the CAPA list. The CAPA tab has source chips **Semua / Audit / 5S / P3**; selecting one refetches from the API.
- **Audit lifecycle**: tabs are **Semua / Akan datang / Berjalan / Selesai**. A new plan (`draft`, `planned`, `scheduled`, `rescheduled`) appears in **Akan datang**. The manager opens it and taps **Submit** (choose the published checklist) to start execution; the plan moves to **Berjalan** (`in_progress`, `submitted`, `verification`). After the auditor submits, the manager sees **Perlu diselesaikan** in the list and **Tolak** / **Selesaikan** in the detail. Selesaikan chains `begin_verification` then `verify` and moves the plan to **Selesai**. **Tutup Audit** keeps it in **Selesai** with a red **Ditutup** badge.
- Edit and comment-only transitions reuse the existing detail actions. 5S/P3 verification, finding assignment, and CAPA effectiveness/close stay in the web app.

## v1 limits

- Mobile supports create/edit for audit plans, 5S/P3 schedules, findings, and CAPA. Finding assignment, 5S/P3 verification, CAPA effectiveness/close, finding/CAPA reject, and cancel stay in the web app.
- Findings can be raised from a `non_comply` answer already confirmed by the server, or from the audit plan wizard's optional finding section. There is no standalone manual finding screen.
- Audit `start`/`submit`, audit manager verification/close, CAPA transitions, root-cause CRUD, and due-date changes are online-only. Submit is blocked while the CAPA outbox has pending work.
- The CAPA list shows every CAPA in the user's scope; the list API has no assignee filter. Source chips filter through the linked finding.
- The Report tab only exposes the four mobile categories; the other catalog categories (KPI, Training, Document, Kaizen, etc.) stay web-only.
- Reports are generated on the external report server; no offline report history or scheduled reports.
- 5S/P3 verification and CAPA closure stay in the web app; audit manager verification and closure are in mobile.
- Release builds target the internal LAN over HTTP; there is no HTTPS endpoint yet, so credentials travel unencrypted on the office WiFi.
- No push notifications; the app polls by refreshing.
- Light theme only, portrait only, Bahasa Indonesia.

## Project layout

```text
lib/app/            bootstrap, router, theme, DI providers
lib/core/           config, HTTP/session, storage, connectivity, shared widgets
lib/data/           API clients, models, cache, outbox, repositories
lib/features/       auth, session, home, tutorials, audits, five_s, p3, capa, reports, sync, profile, splash
test/               unit and widget tests
integration_test/   device smoke tests
docs/               design specs, implementation plans, manual E2E
tool/               release build script and division demo seed
```

Design specs and plans: `docs/superpowers/specs/` and `docs/superpowers/plans/`.
