# AIMS Mobile

Android field app for **AIMS Internal Audit**. Covers four modules: Audit Internal (checklist, findings, evidence, submit), 5S (patrol and assessment), P3 (field leader assessment), and CAPA (owner execution: root cause, plan, due date, evidence, submit). Answers, assessments, plan text, and photos are kept locally when the company WiFi drops and are synced when it returns. A Beranda / Laporan / Profil bottom bar links the module hub, the external report catalog for the user's module, and the profile.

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

- Deploy the `mine=true` filter on `GET /api/v1/audit-plans` (see the backend plan/working tree). The app always calls `mine=true&page=1&page_size=50`.
- Each field auditor must have an access scope covering the audited unit(s), or scope `ALL`. `mine=true` is still combined with the server scope filter.
- The audit programme needs a published checklist whose ISO version matches the programme profile.
- Report access needs `reports:read` on the module roles (`AUDIT_*`, `FIVE_S_*`, `P3_*`, `CAPA_VERIFIER`, `FINDING_OWNER`) and `audit_programs:read` on `AUDITOR`/`AUDIT_VERIFIER` for the Annual Audit Plan picker. These grants are applied in the deployed database.
- The external report integration endpoint `aims` (`/reports/external-endpoints`) must be active and reachable from the API server.

## Quality gate

```bash
flutter analyze
flutter test
```

Current suite: 277 unit and widget tests covering the four modules, the module access resolver, the report catalog/parameters/job runner, per-user storage, list/detail caches, offline outbox ordering/retry, evidence idempotency, CAPA field recovery, submit/transition guards, and session isolation.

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

Auditors install the APK manually:

1. Send the versioned APK file (or a LAN share link) with the version name.
2. Allow "Install from unknown sources" for the file manager/browser and dismiss the Play Protect warning.
3. Install over the previous version; keep the previous APK until the new one is confirmed working.

## Navigation and reports

- Bottom bar: **Beranda**, **Laporan**, **Profil**.
- Beranda lands on the user's single mobile module (Audit, 5S, P3, or CAPA). `SYSTEM_ADMIN` sees the four-module hub.
- Laporan mirrors the external report catalog through the backend integration and filters it to the user's mobile module:
  - `Internal Audit` (26 reports), `5S Management`, `P3 Leadership`, `Findings, NCR & CAPA`.
- Each report opens a parameter sheet (`organization_unit_id`, period, status, and `audit_program_id` when required), runs an async job, downloads the PDF, and opens it with the system viewer.
- Status defaults to `completed`; the report server validates other values. Reports are online-only.
- Test account: `demo_ia_report` (AUDIT_MANAGER; password shared with the test team) sees only the Internal Audit category. Admin sees the four mobile categories.

## Storage layout

```
<app support>/users/<userId>/
  cache/...
  lists/plans.json
  plans/<planId>.json
  executions/<executionId>.json
  media/audit-<itemId>-<timestamp>.jpg
  outbox.json
```

Cache and outbox are per user. Logging out keeps them; the login screen never mixes one user's queue with another. "Keluar dan buang data" deletes only the current user's directory.

## v1 limits

- Audit Internal, 5S, P3, and CAPA owner execution only. CAPA create, assign, verify, close, reject, cancel, and effectiveness review stay in the web app.
- Findings can only be raised from a `non_comply` answer that is already confirmed by the server (no offline creation before the answer syncs).
- Audit `start`/`submit`, CAPA transitions, root-cause CRUD, and due-date changes are online-only. Submit is blocked while the CAPA outbox has pending work.
- The CAPA list shows every CAPA in the user's scope; the list API has no assignee filter.
- The Report tab only exposes the four mobile categories; the other catalog categories (KPI, Training, Document, Kaizen, etc.) stay web-only.
- Reports are generated on the external report server; no offline report history or scheduled reports.
- Verification/closure stay in the web app.
- Release builds target the internal LAN over HTTP; there is no HTTPS endpoint yet, so credentials travel unencrypted on the office WiFi.
- No push notifications; the app polls by refreshing.
- Light theme only, portrait only, Bahasa Indonesia.

## Project layout

```
lib/app/            bootstrap, router, theme, DI providers
lib/core/           config, HTTP/session, storage, connectivity, shared widgets
lib/data/           API clients, models, cache, outbox, repositories
lib/features/       auth, session, audits, five_s, p3, capa, reports, sync, profile, splash
test/               unit and widget tests
integration_test/   device smoke tests
docs/               design specs, implementation plans, manual E2E
tool/               release build script
```

Design specs and plans: `docs/superpowers/specs/` and `docs/superpowers/plans/`.
