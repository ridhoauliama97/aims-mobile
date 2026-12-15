# AGENTS.md

Flutter Android app (Dart 3.14, Riverpod 3, go_router, dio) for **AIMS — Audit & Improvement Management System** (per `PRD_AIMS_Audit_Improvement_Management_System_v4.0.pdf`). AIMS itself is a 12-module governance platform (process governance, document control, audit, NCR/CAPA, 5S, Kaizen, P3, KPIM, training, case management, reports); **this mobile app is only the field-capture slice: internal audit, 5S, P3, and findings/CAPA** — the rest stays web-only. **Read `README.md` first** — it documents product scope, the v1 limits, the audit lifecycle, storage layout, and backend prerequisites. README release/test counts can lag; trust `pubspec.yaml` and command output instead.

## Commands

```bash
flutter pub get
flutter analyze        # quality gate — run before flutter test
flutter test           # full unit/widget suite
flutter test test/features/audits/submit_test.dart   # single file
flutter test --plain-name "<test name>"              # single test
flutter test integration_test -d <device-id>         # smoke test; needs a device/emulator
flutter run --dart-define=API_BASE_URL=http://<LAN-IP>:<port>
node --test tool/      # seed-script tests (node:test)
```

CI (`.github/workflows/ci.yml`) runs `flutter pub get`, `flutter analyze`, then `flutter test` on pushes to `main` and PRs; it does not run `node --test tool/`. Local quality gate before claiming done: `flutter analyze` then `flutter test` (plus `node --test tool/` if you touched the seed script).

## Two repos and backend deployment

- This is the mobile repo only. The backend (NestJS + Fastify + Prisma + PostgreSQL, API under `/api/v1`) is at `D:\Projects\panen\aims`; the server share is `Z:\aims\aims`.
- `D:\Projects\panen\aims` is the local checkout for code and tests. The deployed API at `192.168.11.2:3200` runs the compiled `dist` from the `Z:` checkout. **Editing or testing in `D:` does not update the live API**: sync the changed source and emitted dist to `Z:`, then the server must reload PM2 (`aims-api`) before the change is live. Probe `/api/v1/...` before claiming a backend feature works in the app.
- Never stage or revert unrelated existing modifications in either repo.

## Run / build gotchas

- API URL comes from `--dart-define=API_BASE_URL` (`lib/core/config/api_config.dart`). Debug builds fall back to `http://10.0.2.2:4000`; **release builds have no fallback and throw**. Build releases only via `bash tool/build_release.sh`, which reads the tracked `config/release.json` and signs with `android/keystore/aims-release.jks` + `android/key.properties` — the keystore and key properties are gitignored and local-only; back them up outside the repo.
- Bump the build number in `pubspec.yaml` before a new release so the APK is distinguishable (`adb install -r` accepts the same version, but rollout/CI artifacts must not be confused). APKs signed with a different key force an uninstall that wipes the user's outbox.
- Windows host: `tool/build_release.sh` is bash (Git Bash). The checked-in release URL is the shared server; for a temporary local-API build pass `--dart-define=API_BASE_URL=...` directly and do not commit that override.

## Architecture

```
lib/app/       bootstrap, router, theme, DI providers
lib/core/      config, http/session, per-user storage, connectivity, shared widgets
lib/data/      api/, models/, cache/, outbox/, repositories/
lib/features/  auth, session, home, tutorial, audits, five_s, p3, capa, reports, sync, profile, splash
```

- Offline-first: local writes go to a per-user outbox (`lib/data/outbox/`) and replay when connectivity returns. Storage is strictly per user under `<app support>/users/<userId>/`; never mix one user's cache/outbox with another's — login must not leak queues across users (tests cover session isolation).
- State: Riverpod 3 `AsyncNotifier`/`Notifier` classes named `*Controller` in `lib/features/**`. No codegen (no build_runner/freezed) — write plain Dart classes.
- HTTP: dio with a session interceptor (`lib/core/http/`); failures normalized through `AppFailure`.
- UI is Bahasa Indonesia, light theme, portrait only, Plus Jakarta Sans. Reuse the shared widgets (`ScrollablePage`, `MobilePageHeader`, `StatusBadge`, `StickyActionBar`, `LookupSheet`) instead of reinventing page chrome.

## Workflow conventions

- Feature work follows the superpowers flow: brainstorm → spec in `docs/superpowers/specs/` → task checklist plan in `docs/superpowers/plans/`. The existing pairs are the style reference; write the spec/plan before touching code.
- Submit/transition flows (audit start/submit, manager verification/close, CAPA transitions) and reports are online-only by design. Don't add offline paths for them; submit is blocked while the outbox has pending CAPA work.
- `catatan.txt` is a gitignored local demo-notes file — leave it alone.

## Demo data

`tool/seed_demo_divisions.mjs` seeds demo users, scopes, and master data through the admin API. Idempotent by username/code/title, never deletes. Preview with `--dry-run` first; apply requires `AIMS_BASE_URL`, `ADMIN_USERNAME`, `ADMIN_PASSWORD`, `DEMO_PASSWORD`, `SEED_CONFIRM=yes`. Writes `tool/.seed-demo-last-run.json` (gitignored).
