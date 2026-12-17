# 5S & P3 Dashboards Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add read-only 5S and P3 coordinator dashboards in mobile from existing backend metrics endpoints.

**Architecture:** New models/API/repository + autoDispose providers, shared dashboard widgets, two screens, entry icons in module lists, routes.

**Tech Stack:** Flutter, Riverpod 3, Dio, go_router, material_ui, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-17-module-dashboards-design.md`

## Global Constraints

- No backend changes, no new dependencies.
- `null` score renders `—` (never `0`).
- Entry icons gate on `five_s_dashboard:read` / `p3_dashboard:read`.
- Quality gate: `flutter analyze`, full `flutter test`.

## Review Focus

- Null average scores/domain scores parse and render as `—`.
- Empty ranking/leaders/upcoming lists show friendly empty state, not blank crash.
- 403 from backend shows error state with retry.
- Long/unknown status keys do not crash label mapping.
- Leader/area UUIDs map to names when lookup available, fallback label when not.

---

### Task 1: Models, API, repository, providers

**Files:**
- Create: `lib/data/models/module_dashboard.dart`
- Create: `lib/data/api/module_dashboard_api.dart`
- Create: `lib/data/repositories/module_dashboard_repository.dart`
- Modify: `lib/app/data_providers.dart`
- Test: `test/data/models/module_dashboard_test.dart`, `test/data/api/module_dashboard_api_test.dart`

- [ ] Write parsing tests for both dashboard payloads (nulls, maps, nested lists).
- [ ] Write API tests with `FakeAdapter` asserting GET paths and parsed result.
- [ ] Implement models (`FiveSDashboard`, `P3Dashboard` + helper summaries), API/repository, providers `moduleDashboardApiProvider`, `moduleDashboardRepositoryProvider`, `fiveSDashboardProvider`, `p3DashboardProvider`.
- [ ] Run targeted tests.

### Task 2: Shared widgets + screens + entry/routes

**Files:**
- Create: `lib/core/widgets/dashboard_widgets.dart`
- Create: `lib/features/five_s/five_s_dashboard_screen.dart`
- Create: `lib/features/p3/p3_dashboard_screen.dart`
- Modify: `lib/features/five_s/five_s_list_screen.dart`, `lib/features/p3/p3_list_screen.dart`, `lib/app/router.dart`
- Test: `test/features/audits/...` no — `test/features/five_s/five_s_dashboard_test.dart`, `test/features/p3/p3_dashboard_test.dart`

- [ ] Build shared `MetricTile/MetricGrid/DashboardSection/DashboardStatusCounts`.
- [ ] Build 5S dashboard screen (metrics, status counts, domain scores, gap findings, ranking, upcoming schedules tappable).
- [ ] Build P3 dashboard screen (metrics, status counts, domain scores, leader monitoring with employee names, top leaders, gap, problems, coaching).
- [ ] Add list app bar icons gated by permissions and routes `/five-s/dashboard`, `/p3/dashboard`.
- [ ] Widget tests: values render, null score renders `—`, empty lists show friendly text, error+retry works.
- [ ] Run targeted tests.

### Task 3: Verification

- [ ] `flutter analyze` clean; full `flutter test` pass.
- [ ] Build debug APK live, install, smoke test `demo.5s.coordinator` and `demo.p3.coordinator` dashboards; verify assessor users do not see entry icons; logcat clean.
