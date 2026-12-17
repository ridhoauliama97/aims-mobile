# Phase A1 — 5S & P3 Coordinator Dashboards (Mobile)

**Date:** 2026-12-17
**Status:** Approved via chat ("Iya A dulu saja")

## Intent

Close the PRD dashboard gap (`§15.2` 5S, `§17.2` P3) in mobile using the
existing backend metrics endpoints, without changing backend or report-service.

## Scope

- 5S Dashboard screen (`/five-s/dashboard`), entry icon in `FiveSListScreen`
  app bar gated by `five_s_dashboard:read`.
  - Shows period, completed assessments, average total score (null → `—`),
    schedule counts by status, average domain scores (Sort/Set in Order/
    Shine/Standardize/Sustain), gap findings total/open/closed, area ranking
    (when calculated), and unfinished schedules (tappable to schedule detail).
- P3 Dashboard screen (`/p3/dashboard`), entry icon in `P3ListScreen` app bar
  gated by `p3_dashboard:read`.
  - Shows period, completed assessments, average total score, schedule counts,
    domain averages (Pengajaran/Pengawasan/Pengontrolan), leader monitoring
    with employee names from `p3EmployeesProvider`, top leaders, gap findings,
    problem registrations, and coaching/follow-up counts.
- New `ModuleDashboardApi` (`GET /five-s/dashboard`, `GET /p3/dashboard`),
  repository with `mapDioFailure`, and autoDispose `FutureProvider`s.
- Online-only, read-only; pull-to-refresh and retry; backend 403 shown as error.

## Non-goals (later Phase A slices)

- Period/unit filters and ranking refresh trigger.
- P3 coaching/problem-registration CRUD screens.
- CAPA aging/RCA, audit coverage/reports, native Report Center.

## Approach

Reuse existing `AsyncView`, `StatusBadge`, `formatDate`, lookups. Add a small
shared `dashboard_widgets.dart` (`MetricGrid`, `DashboardSection`,
`DashboardStatusCounts`) to avoid duplicating layout in both screens. New
dashboard API/repository kept separate from 5S/P3 CRUD APIs so existing fakes
stay intact.
