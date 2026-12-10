# AIMS Mobile

Android field app for **AIMS Internal Audit**. Auditors use it to see the audits they are assigned to, start an audit, answer checklist items, attach photo evidence, raise findings, and submit the audit. Answers and photos are kept locally when the company WiFi drops and are synced when it returns.

Backend: NestJS + Fastify + PostgreSQL in `Z:\aims\aims` (the API at `/api/v1`).

## Prerequisites

- Flutter 3.50+ / Dart 3.14+ (the project was created with Flutter 3.50.2).
- Android device or emulator (minSdk 24).
- The AIMS API reachable from the device.

## Run

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://<LAN-IP>:4000
```

The Android emulator uses `http://10.0.2.2:4000` by default, so no define is needed there. For a physical phone on the company WiFi, pass the PC/server LAN IP.

Debug builds allow cleartext HTTP so the LAN API works. Release builds should point `API_BASE_URL` at an HTTPS endpoint.

## Backend prerequisites

- Deploy the `mine=true` filter on `GET /api/v1/audit-plans` (see the backend plan/working tree). The app always calls `mine=true&page=1&page_size=50`.
- Each field auditor must have an access scope covering the audited unit(s), or scope `ALL`. `mine=true` is still combined with the server scope filter.
- The audit programme needs a published checklist whose ISO version matches the programme profile.

## Quality gate

```bash
flutter analyze
flutter test
```

Current suite: 87 tests covering the session interceptor, per-user storage, audit list cache, detail/start, checklist progress, outbox ordering/retry and session scoping, evidence idempotency, finding reconciliation, submit guard, logout isolation, and real HTTP failure mapping.

## Build

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://<api-host>
```

The debug signing key is used for local release builds; configure a real signing key before distribution.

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

- Audit Internal only. 5S, P3, and CAPA come next.
- Findings can only be raised from a `non_comply` answer that is already confirmed by the server (no offline creation before the answer syncs).
- `start` and `submit` transitions are online-only. Submit is blocked while the outbox has pending work.
- Verification and audit closure stay in the web app.
- No push notifications; the app polls by refreshing.
- Light theme only, portrait only, Bahasa Indonesia.

## Project layout

```
lib/app/            bootstrap, router, theme, DI providers
lib/core/           config, HTTP/session, storage, connectivity, shared widgets
lib/data/           API clients, models, cache, outbox, repositories
lib/features/       auth, session, audits, sync, profile, splash
test/               unit and widget tests
docs/               design spec, implementation plan, manual E2E
```

Design: `docs/superpowers/specs/2026-12-10-aims-mobile-audit-design.md`.
Plan: `docs/superpowers/plans/2026-12-10-aims-mobile-audit-v1.md`.
