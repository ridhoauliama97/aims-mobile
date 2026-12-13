# AIMS Mobile — UI Refresh, Home Dashboard, and Guided Tutorial (Phase 1)

Date: 2026-12-13
Status: proposed
Source of truth: `Z:/aims/aims` (API), live deployment, and the current Flutter app.

## Intent

Make the field app feel deliberately designed and calmer without adding decoration: Plus
Jakarta Sans, a warm paper/ink palette, hairline structure, and a flatter navigation bar. Turn
Beranda into a useful landing surface with a personal work-status chart and the latest task
from the previous working day, while keeping the user's module landing (option B): a
single-module user still opens their module list directly, with a dashboard header above it;
`SYSTEM_ADMIN` keeps the four-module hub with the same header.

Add a five-step guided tutorial that points at Beranda, the chart, the last task, Laporan, and
Profil; it shows once per user, can be skipped, and can be replayed from Profil.

## Why now

The app is functionally complete across four modules, but the visual language is still the
generic Material template (solid navy app bar, default navigation pill, bordered card for every
record) and the Home surface is only a module selector. Field users benefit from a short
summary of their work and from a one-time orientation to the bottom navigation and reports.

## Goals

- Replace Barlow / Barlow Semi Condensed with bundled **Plus Jakarta Sans**; keep IBM Plex Mono
  only for codes, counts, dates, and technical labels.
- A quiet, editorial-industrial visual system: warm paper, ink navy, one blue accent, hairline
  rules, 10 px radii, no shadows, flat navigation.
- A custom three-item bottom bar with a hairline top and a 2 px active rule.
- Beranda (both variants) with:
  - a status chart per accessible module, built from the user's module lists;
  - the latest task updated on the previous working day, across accessible modules;
  - the existing module hub (admin) or the module list (single module).
- A five-step coach-mark tutorial on Beranda; first login per user, skip, replay from Profil.
- Phase 1 surface polish: theme tokens, AppShell, Home, Reports list/sheet, Profil, Login, and
  the four module list app bars/tabs/cards. Detail and form screens inherit the tokens only.
- Online-only dashboard data with per-module error isolation; the rest of the app keeps its
  existing offline behavior.

## Non-goals

- No structural redesign of detail, execution, assessment, checklist, or form screens.
- No dark mode, landscape layout, or tablet two-pane layout (portrait only, as today).
- No unit-wide management dashboard; the chart and last task reflect the same scope as the
  module lists (audit `mine=true`, 5S/P3 assessor, CAPA scope).
- No backend changes; no new report endpoints; no offline chart history.
- No holiday calendar for "previous working day" in phase 1 (weekends only).
- No new categories/reports outside the existing four mobile modules.

## Anti-goals (what "AI slop" means here)

No gradients, glassmorphism, decorative blobs, emoji, oversized rounded cards, purple
palettes, centered hero sections, floating action buttons, confetti/bounce animation, or a
card for every row. Structure comes from type, hairlines, and spacing; color is functional.

## Constraints

- Flutter 3.50 / Dart 3.14, Riverpod 3.5, go_router 18, Dio. `material_ui` remains the widget
  package (not Flutter Material directly).
- Fonts are bundled in `assets/fonts` (no runtime Google Fonts fetch). Plus Jakarta Sans static
  TTFs for 400/500/600/700 plus the OFL license; Barlow assets removed. IBM Plex Mono remains.
- One new dependency: `showcaseview: ^5.1.0` for the tutorial. No chart dependency; the chart is
  a custom stacked-bar widget.
- Portrait only, minSdk 24, Bahasa Indonesia, light theme.
- Existing routes/tests must keep working; the bottom bar is custom but still uses
  `StatefulNavigationShell.goBranch`.
- Demo: `demo_ia_report` (audit manager) sees only Audit; admin sees four modules.
- Page size for dashboard list fetches: 500 (the live API accepts it). Counts and last-task
  selection are exact up to that page; the field user's scoped lists are far smaller.
- Local time is WIB (UTC+7); API timestamps are UTC and converted with `toLocal()`.
- Tests/builds: `TEMP=D:/tmp TMP=D:/tmp`, release with `GRADLE_USER_HOME=D:/gradle-home`.
- Version for this phase: `1.0.0+5`.

## Approaches considered

### Visual language

1. **Token-only refresh** — change colors/fonts/theme, leave the navigation and card structures.
   Cheapest, but the default navigation pill and card stacks would still read as a template.
2. **Quiet editorial/industrial refresh** (chosen) — tokens plus a custom bottom bar, a Home
   header, flat report rows, outlined status dots, and calm typography. Distinctive without
   decoration; fits the factory/audit context and the AIMS logo.
3. **Bold branded redesign** — dark navy surfaces, large display type, a red brand accent.
   Rejected: heavy, risks the field readability and the existing light-only constraint.

### Home layout

1. Full dashboard for everyone (replaces the module landing). Rejected by the user: single
   module users should keep their direct module landing.
2. **Dashboard header above the existing landing** (chosen): audit-only opens Audit Saya with
   the header on top; admin opens the four-module hub with the same header.

### Dashboard data

1. `/reports/executive-summary` (unit-wide schedule/status aggregates). Rejected: it is
   management-scoped, not the user's work, and mixes schedule statuses with plan statuses.
2. **Compute from the same module list APIs the user already sees** (chosen): one fetch per
   accessible module, the chart counts those records, and the last task is the latest
   `updated_at` on the previous working day. One data source, consistent with the module lists,
   no backend change.

### Tutorial

1. Static onboarding pages with text only. Rejected: the user asked for pointing at the actual
   menu/UI.
2. Custom scrim/spotlight overlay. Full control but more moving parts (global keys, render
   boxes, scroll handling, tests).
3. **`showcaseview` with a custom tooltip** (chosen): the package handles spotlights and keys;
   the tooltip card uses the new type/palette. If it fails to build on this Flutter version,
   fall back to a custom overlay with the same keys/steps (ruling in the plan).

## Design system

### Fonts

- **Plus Jakarta Sans** for all UI roles (display, headline, title, body, buttons, tabs, nav).
  Weights: 400 Regular, 500 Medium, 600 SemiBold, 700 Bold; static TTFs bundled.
- **IBM Plex Mono** for `labelSmall` and technical values: report type codes, plan/action
  numbers, timestamps, counts, chart totals.
- Type scale (size/line-height/weight):
  - displaySmall 30/36 700, tracking -0.6.
  - headlineSmall 24/30 700, tracking -0.3.
  - titleLarge 18/24 700.
  - titleMedium 15/20 600.
  - bodyLarge 16/24 400.
  - bodyMedium 14/20 400.
  - bodySmall 12/16 400.
  - labelLarge 14/20 600.
  - labelSmall 11/14 500 IBM Plex Mono, tracking 0.3.
- Section kicker: Plus Jakarta Sans 11/14 600, uppercase, tracking 1.2, muted.

### Palette

- `paper #F5F2EC` (warm ivory background).
- `surface #FFFFFF`.
- `ink #111C2E`, `slate #344054`, `muted #667085`.
- `border #E4E0D6`.
- `navy #1E3A5F` (identity), `blue #2563EB` (actions/focus).
- `comply #15803D`, `nonComply #B42318`, `pending #B54708`, `notApplicable #667085`.
- Chart buckets: done = comply, active = blue, waiting = pending, other = border/muted.
- No tinted card backgrounds except status dots and the subtle active nav rule.

### Shape, spacing, elevation

- Radii: cards/surfaces 10; inputs/buttons 10; badges 999; bottom sheet top 16.
- Spacing rhythm: 4/8/12/16/24/32; page padding 16; section gap 24.
- No elevation; separation by hairline `border` and spacing.
- Motion: 150 ms ease-out, no bounce/scale.

### Components

- **App bar:** paper background, ink title (Plus Jakarta Sans 20/26 600), 1 px bottom hairline,
  no elevation, no surface tint. Back/actions in ink.
- **Tabs:** ink labels, muted unselected, navy 2 px indicator, hairline divider, 14/20 600.
- **Bottom bar (custom):** surface background, 1 px top hairline, three equal items, 22 px
  outline icons, 11/14 600 labels, active navy + 2 px navy top rule (24 px wide), inactive
  muted. Safe-area bottom padding. Height 64 + inset. Keys exposed for the tutorial.
- **Cards/surfaces:** white, 10 radius, 1 px border, no shadow. Group related rows in one
  surface; use dividers rather than one card per row.
- **Status badge:** outlined pill, 6 px dot + label, 11/14 600 label; transparent/white fill,
  border at 35% of the status color; no saturated fill.
- **Buttons:** filled blue, 10 radius, 48–52 height; text 14/20 600. Secondary: hairline outline,
  ink text. Text buttons: blue.
- **Inputs:** white fill, 1 px border, 10 radius, 14 px vertical padding, focus navy/blue 1.5 px.
- **Empty/error states:** a short sentence plus a `Coba lagi` text button; no illustrations.

## App shell and navigation

- Keep `StatefulShellRoute.indexedStack` with the three branches (Home, Reports, Profile) and
  root-level detail routes.
- Replace the Material `NavigationBar` with the custom bar described above. It calls
  `shell.goBranch(index, initialLocation: index == shell.currentIndex)`.
- Home branch remains `/home`, `/audits`, `/five-s`, `/p3`, `/capa`; `/home` still redirects to
  the single module's route. The dashboard header is part of the module list screen in that
  case, so the user stays on e.g. `/audits`.
- App bar profile icons stay removed; tutorial keys are on the bottom items.

## Home dashboard (option B)

Landing matrix (settles the builder check):

| Accessible modules | Landing |
|---|---|
| Exactly one (any role) | That module's list at its route, e.g. `/audits`, with the Home header above it |
| Two or more (non-admin role union, or `SYSTEM_ADMIN`) | `/home` filtered hub containing only the accessible modules, with the same header and a 2x2 (or 2-column) tile grid; no modules outside the role union |
| Zero | `/home` shows the existing `Tidak ada modul untuk peran Anda.` empty state; the Home header is hidden and the tutorial does not auto-start (there is nothing to summarize) |

The tutorial's auto-start and `Panduan aplikasi` replay require at least one accessible module.
The router still redirects `/home` only for the single-module case; multi-module users stay on
`/home`, zero-module users stay on `/home` and see the empty state.

A shared `HomeHeader` is rendered above the landing content when the user has at least one module:

- Greeting: `Halo, <name>` (headlineSmall 24/30 700) + a one-line subline
  (`Ringkasan kerja lapangan.` / `Pilih modul kerja lapangan.` for admin). A small `AIMS` label
  in the app bar remains.
- `Ringkasan` surface:
  - Kicker `RINGKASAN` + a subtle refresh icon.
  - **Status pekerjaan:** one row per accessible module:
    - module label (PJS 14/20 600) on the left;
    - a 8 px stacked bar (done/active/waiting/other) with 4 px radius;
    - total count in IBM Plex Mono 12 on the right.
    - Legend once above/below: dots + `Selesai`, `Berjalan`, `Menunggu`, `Lainnya`.
    - If a module has no records: a hairline bar and `0`; if the module fetch failed: `—` and a
      small retry in the row.
  - Divider.
  - **Tugas terakhir:** kicker `TUGAS TERAKHIR · Jumat, 11 Des` (mono, uppercase). If found:
    module label, title (PJS 14/20 600), status badge, time (`14.37`) in mono. If none:
    `Tidak ada pembaruan di hari kerja sebelumnya.`
  - Loading: two skeleton bars in the surface; error: compact message + `Coba lagi`.
- Below the header:
  - Single-module user: the existing module list (Audit Saya / 5S Saya / P3 Saya / CAPA).
  - Admin: the four-module hub, restyled as a 2×2 grid of module tiles:
    - each tile: mono index `01`–`04`, title, description, arrow; white surface, hairline,
      10 radius; no shadows.
- Placement:
  - Admin hub: the header and tiles scroll together in the existing ListView.
  - Single-module list: the header is a fixed block above the tab view; the app bar keeps the
    title and the tab bar. On shorter screens the header scrolls away? Phase 1 uses a compact
    fixed header (chart ~150 px + task ~76 px) and accepts reduced list height on the tablet.
- Interaction: tapping the refresh icon or `Coba lagi` invalidates the dashboard provider;
  pull-to-refresh on the admin hub also invalidates it. The module list's existing refresh does
  not need to change.

## Dashboard data

New `HomeApi` (Dio, raw list rows; no model/cache changes):

- `GET /audit-plans?mine=true&page=1&page_size=500`
- `GET /five-s-schedules?assessor_user_id=<me>&page=1&page_size=500`
- `GET /p3-schedules?assessor_user_id=<me>&page=1&page_size=500`
- `GET /corrective-actions?page=1&page_size=500`

`HomeDashboardRepository.fetch(modules, userId)` calls only the accessible modules, maps each
row to `HomeTask(module, id, code, title, status, updatedAt)`, and catches `AppFailure` per
module into `HomeModuleSnapshot(module, tasks, error)`. One failed module does not hide the
others.

The provider `homeDashboardProvider` watches `accessibleModulesProvider` and
`currentUserIdProvider`; invalidating it refetches. It is online-only; errors show the compact
state above.

Status buckets (module-specific sets, everything else → other):

| Module | Selesai | Berjalan | Menunggu |
|---|---|---|---|
| Audit | completed, closed | in_progress | submitted, verification |
| 5S | completed, gap_evaluated | in_progress, assessment, score_calculation | submitted, verification |
| P3 | completed | in_progress | submitted, verification |
| CAPA | closed | open, root_cause_analysis, action_planned, implementation, rejected | submitted_for_verification, verification |

`planned`, `scheduled`, `rescheduled`, `draft`, `cancelled`, and unknown values → `other`.

Last task:

- Previous working day = the previous Mon–Fri date in local time (weekends skipped; holidays
  not handled in phase 1).
- Filter tasks whose local `updated_at` date equals that day; choose the maximum `updated_at`;
  ties resolve by module order (Audit, 5S, P3, CAPA).
- The kicker formats the day in Bahasa Indonesia (`Jumat, 11 Des`); the row time `HH.mm`.
- The card shows the same scope as the module list (audit mine, 5S/P3 assessor, CAPA scope).

## Module lists, Reports, Profil, Login

- Module list screens (Audit, 5S, P3, CAPA): app bar/tabs use the new theme; list cards switch
  to the new tokens (surface, 10 radius, hairline, PJS type, outlined status badges). No
  structural change; existing actions/tabs/paging stay.
- Reports: category tabs use the new tab style; the report list becomes one surface per
  category with rows separated by hairlines (title PJS 14/20 600, type code in mono 11, chevron
  muted). Refresher/error/no-access/empty states keep their copy and behavior. The parameter
  sheet uses the new surface, inputs, status dropdown/dates/pickers; the job progress and
  PDF-open behavior are unchanged.
- Profil: new tokens; a `Panduan aplikasi` row above `Keluar` that replays the tutorial; the
  existing sync sheet, version, avatar, and logout stay.
- Login: the AIMS logo, a white card with 10 radius, PJS type, new input/button tokens. No
  structural change; the remember-NIK behavior stays.

## Tutorial

- Five steps, in order:
  1. **Beranda** (bottom nav): "Mulai dari sini: ringkasan kerja dan modul Anda."
  2. **Status pekerjaan** (chart): "Lihat jumlah tugas per modul dan statusnya."
  3. **Tugas terakhir** (last-task card): "Pembaruan terakhir di hari kerja sebelumnya."
  4. **Laporan** (bottom nav): "Katalog report untuk modul yang tersedia bagi Anda."
  5. **Profil** (bottom nav): "Sinkronisasi, versi, panduan ini, dan keluar."
- Shown automatically once per user after the first authenticated Home layout; stored in
  `shared_preferences` as `tutorial.seen.<userId>`. Set on `Lewati` or `Selesai`.
- `Panduan aplikasi` in Profil clears/starts the tutorial; it navigates to Beranda first so the
  targets exist.
- `showcaseview` 5.1.0 with a custom tooltip: white surface, 10 radius, kicker `01 / 05` in
  mono, title PJS 16/22 700, body PJS 13/19, `Lewati` text, `Lanjut`/`Selesai` filled blue.
  Scrim ink at 72%, spotlight radius 10. No confetti/bounce.
- Keys: bottom Beranda/Laporan/Profil, chart, last-task card. The keys are provider-owned
  (`GlobalKey`s) and wrapped around the widgets; the custom bottom bar exposes per-item keys.
- The tutorial targets are present on both populated Home variants (single module and filtered
  hub); the step copy is role-neutral. It does not auto-start for zero modules.
- If the dashboard is still loading, the tutorial may start after the first layout; the
  spotlight points at the loading surface (accepted) or waits up to 2 s for data (builder
  call). The plan uses a 2 s wait then starts.
- The tutorial does not auto-start on Login/Splash or when the user is not on Beranda.

## Accessibility and quality

- Contrast 4.5:1 for body text; status colors on white; no color-only meaning (dot + label).
- 48 dp touch targets for nav items, rows, and buttons; 11 px labels are not the only cue.
- Text scaling up to 1.3× does not clip the header, tutorial card, or bottom bar; the header
  chart bars remain readable.
- Semantics labels on module tiles, chart rows (`Audit: 2 selesai, 1 menunggu`), the last task,
  and nav items.
- Bahasa Indonesia copy; no English UI strings.
- Tests: theme/font, status buckets, previous-workday, task selection, dashboard repository
  per-module failure, Home header states, tutorial seen/skip/replay, report screen/polish
  labels, router landing, and existing suite.

## Rollout

- Phase 1 only; version `1.0.0+5`.
- Build the signed APK with the existing keystore; install over the tablet; E2E:
  - demo audit user: Home = Audit Saya with header; chart Audit; last task from Fri 11 Dec;
    tutorial 5 steps; replay from Profil; reports still work.
  - admin: four-module hub with header; chart rows for four modules; last task; tutorial.
  - a multi-module non-admin (e.g. AUDITOR + FIVE_S_ASSESSOR) sees a filtered two-module hub
    with the header and only those two chart rows.
  - a zero-module user sees the empty state with no header and no auto tutorial.
  - offline dashboard error state; module lists still cached/usable.
- Phase 2 (later): detail/form structural polish, other module screens, dark mode/landscape.

## Open builder calls

- Exact chart bar height/legend placement is a visual call.
- Skeleton vs spinner for the header is a visual call.
- Tutorial wait: 2 s then start even if the dashboard is loading.
- Font files: use the static TTF URLs from the Google Fonts CSS; bundle them and the OFL file.
- `showcaseview` fallback: a custom overlay with the same keys/steps if the package fails on
  Flutter 3.50.
