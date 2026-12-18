# Admin Mobile UI/UX Refresh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Improve the SYSTEM_ADMIN mobile experience with home shortcuts, admin summary metrics, hierarchical org-unit browsing, and compact user cards.

**Architecture:** Extend `HomeScreen` with an admin shortcut card; add summary metrics and query-param initial tab to `AdminScreen`; convert the org-unit tab into a collapsible tree with type filter chips; compact user cards with role chips. Reuse existing providers/API.

**Tech Stack:** Flutter, Riverpod 3, go_router, material_ui, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-18-admin-mobile-ux-design.md`

## Global Constraints

- No backend or dependency changes.
- Keep existing permissions gating and routes.
- No duplicate API calls for summary metrics (reuse existing provider family keys).
- Quality gate: `flutter analyze`, full `flutter test`; build release + install for live smoke.

## Review Focus

- Admin shortcuts hidden for non-admins and when permission missing.
- Unit tree handles roots whose parent is outside scope, duplicate names, filtered results, and collapse state.
- User role overflow shows 2 chips max plus `+N peran`.
- Summary metrics update after create/update and show placeholders while loading.
- Existing admin screen tests updated for new UI without losing coverage.

---

### Task 1: Home admin shortcut + routes

**Files:**
- Create: `lib/features/home/widgets/admin_shortcut_card.dart`
- Modify: `lib/features/home/home_screen.dart`, `lib/app/router.dart`
- Test: `test/features/home/admin_shortcut_card_test.dart`, update `test/features/home/home_screen_test.dart`.

- [x] Implement `AdminShortcutCard` with primary button `admin-open-entry`, shortcut keys `admin-shortcut-users`, `admin-shortcut-units`, `admin-shortcut-bulk`, `admin-shortcut-executive`, `admin-shortcut-kpi`; visible only when `SYSTEM_ADMIN`; permission-gated.
- [x] Insert card at top of home ListView (after AppBar, before HomeHeader) for admin; push `/admin?tab=users|units`, `/capa/bulk-actions`, `/reports/executive`, `/reports/kpi`.
- [x] Add widget tests for admin visibility, non-admin hidden, shortcut tap route.

### Task 2: AdminScreen summary + initial tab + user cards

**Files:**
- Modify: `lib/features/admin/admin_screen.dart`, `lib/app/router.dart`
- Test: `test/features/admin/admin_screen_test.dart`

- [x] Add optional `initialTab` to `AdminScreen`; router passes `state.uri.queryParameters['tab']` mapped to available tabs.
- [x] Watch all-users and all-units providers at hub level; render compact 2x2 metric grid (`Total pengguna`, `Total unit`, `Unit aktif`, `Tipe unit`) with `'—'` fallback.
- [x] Replace user ListTile with compact card: initials avatar, display name, username/email, up to 2 role chips + `+N peran`, status badge, chevron.
- [x] Update/add tests: summary numbers, role overflow, initial tab `units`, existing search/filter call counts remain single.

### Task 3: Org unit tree + type filters + form label

**Files:**
- Modify: `lib/features/admin/admin_screen.dart`, `lib/features/admin/admin_org_unit_form_screen.dart`
- Test: `test/features/admin/admin_screen_test.dart`, `test/features/admin/admin_org_unit_test.dart`

- [x] Add type filter chips (`admin-unit-filter-all`, `admin-unit-filter-{type}`) and tree builder from `parentUnitId`; recursive rows with indentation, unit-type icon, expand/collapse toggle key `admin-unit-toggle-{id}`, existing row key `admin-unit-{id}`.
- [x] Track collapsed IDs in state; filter results without parent show as roots; duplicate names remain distinguished by type/code.
- [x] Update parent dropdown option labels to `name — code`; update tests if needed.
- [x] Add tests: hierarchy renders parent/child, collapse hides child, expand shows, type filter narrows list.

### Task 4: Verify, build, live smoke

- [x] `flutter analyze`, full `flutter test`.
- [x] Bump version, build release `bash tool/build_release.sh`, install on `c320a869`, smoke test admin shortcuts/summary/tree/cards if admin account available; otherwise smoke accessible tabs with available demo account.
- [x] Update `phase-a-gap-checklist.md` slice log; commit and push.
