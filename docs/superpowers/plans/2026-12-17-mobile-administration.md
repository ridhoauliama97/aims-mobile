# Mobile Administration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add permission-gated mobile administration for users and organization units using the existing backend endpoints.

**Architecture:** New `AdminApi` (Dio) + `AdminRepository` (`mapDioFailure`) + Riverpod providers; an `/admin` hub with Pengguna/Unit Organisasi tabs; detail and create/edit forms gated by permission; profile menu entry. Reuse `AsyncView`, `ScrollablePage`, `StickyActionBar`, `DashboardSection`, `StatusBadge`.

**Tech Stack:** Flutter, Riverpod 3, Dio, go_router, material_ui, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-17-mobile-administration-design.md`

## Global Constraints

- No backend changes, no new dependencies.
- Do not add delete for users/org units (no backend DELETE).
- Backend enforces permissions; UI gates on `users:read/create/update` and `organization_units:read/create/update`.
- No employee link editing from mobile (`employee_id` omitted on create).
- Online-only; errors normalized to `AppFailure`.
- Quality gate: `flutter analyze`, full `flutter test`.

## Review Focus

- Null/empty email in create/update: no crash; update sends `email: null` to clear.
- Invalid dropdown value after unit type change (parent not allowed) is cleared.
- Form dialog controllers are disposed by their own State, never right after `showDialog`.
- Backend 403 / error shows message and retry, not blank screen.
- Long lists / search query changes refetch and show empty state.

---

### Task 1: Models, API, repository, providers

**Files:**
- Create: `lib/data/models/admin.dart`
- Create: `lib/data/api/admin_api.dart`
- Create: `lib/data/repositories/admin_repository.dart`
- Modify: `lib/app/data_providers.dart`
- Modify: `lib/core/widgets/status_badge.dart`
- Test: `test/data/models/admin_test.dart`, `test/data/api/admin_api_test.dart`

**Interfaces:**
- `AdminUser {id, username, displayName, email, status, authProvider, lastLoginAt, createdAt, updatedAt, roles(List<AdminRole>), employee(AdminEmployee?)}`
- `AdminOrgUnit {id, unitType, code, name, parentUnitId, depth, path, isActive, createdAt, updatedAt}`
- `AdminApi` methods: `users({q, status, pageSize=500})`, `user(id)`, `createUser({username, displayName, email, password, status})`, `updateUser({id, displayName, email, status})`, `resetUserPassword({id, newPassword})`, `orgUnits({q, unitType, pageSize=500})`, `orgUnit(id)`, `createOrgUnit({unitType, parentUnitId, code, name, isActive})`, `updateOrgUnit({id, name, isActive})`.
- `AdminRepository` wraps all with `mapDioFailure`.
- Providers: `adminApiProvider`, `adminRepositoryProvider`, `adminUsersProvider` (family record `({String query, String status})` where status `''` = all), `adminUserDetailProvider` (family id), `adminOrgUnitsProvider` (family query string), `adminOrgUnitDetailProvider` (family id), `adminAllOrgUnitsProvider` (List<AdminOrgUnit>).
- Helpers: `adminUnitTypes`, `adminUnitTypeLabel(String)`, `adminAllowedParentTypes`.

- [ ] **Step 1: Write failing model test** for parsing user with roles/employee/null email and org unit fields, plus allowed-parent map.
- [ ] **Step 2: Write failing API test** with `FakeAdapter` asserting GET `/users` query (`q`, `status`, `page_size`), GET/POST/PATCH paths and bodies, `/users/:id/password` 204, `/organization-units` list/detail/create/update paths and bodies.
- [ ] **Step 3: Implement models, API, repository, providers**; add `active`/`inactive` labels (`Aktif`/`Nonaktif`) to `StatusBadge`.
- [ ] **Step 4: Run targeted tests** (`flutter test test/data/models/admin_test.dart test/data/api/admin_api_test.dart`) and `flutter analyze`.

### Task 2: Admin hub, list tabs, routes, profile entry

**Files:**
- Create: `lib/features/admin/admin_screen.dart`
- Modify: `lib/app/router.dart`, `lib/features/profile/profile_screen.dart`
- Test: `test/features/admin/admin_screen_test.dart`

- [ ] **Step 1: Implement `AdminScreen`** with permission checks; only show tabs the user can read; users tab has search (`Key('admin-user-search-submit')`), status ChoiceChips (`admin-user-status-{''|active|inactive}`), add button (`admin-user-add`) gated by `users:create`, list tiles (`Key('admin-user-${user.id}')`); units tab has search (`admin-unit-search-submit`), add (`admin-unit-add`) gated by `organization_units:create`, list tiles (`Key('admin-unit-${unit.id}')`). Tap list item pushes detail; on return invalidate list/all/lookup providers.
- [ ] **Step 2: Add routes** `/admin`, `/admin/users/new`, `/admin/users/:userId`, `/admin/users/:userId/edit`, `/admin/organization-units/new`, `/admin/organization-units/:unitId`, `/admin/organization-units/:unitId/edit` (static `new` routes before `:id`). Add Profil → Layanan entry **Administrasi** visible when `users:read` or `organization_units:read`.
- [ ] **Step 3: Widget tests** for permission gating (single tab vs both vs denied), user/unit list rendering, search query call, status filter call.
- [ ] **Step 4: Run targeted tests** + analyze.

### Task 3: User detail, form, reset password

**Files:**
- Create: `lib/features/admin/admin_user_detail_screen.dart`
- Create: `lib/features/admin/admin_user_form_screen.dart`
- Test: `test/features/admin/admin_user_test.dart`

- [ ] **Step 1: Implement user detail** (`AsyncView` + sections Profil/Peran/Karyawan/Akun); `Ubah pengguna` (`admin-user-edit`) and `Atur ulang kata sandi` (`admin-user-reset-password`) only with `users:update`; refresh indicator; edit push invalidates detail provider on success.
- [ ] **Step 2: Implement reset dialog** as its own StatefulWidget with controllers disposed in `State.dispose`, validation 8–128 and confirmation; call `resetUserPassword`, show snackbar/error.
- [ ] **Step 3: Implement user form** create (`users:create`) / edit (`users:update`), validation (username/display name required, email length ≤200, password 8–128), status ChoiceChips, `Key('admin-user-save')`; on success pop `true`.
- [ ] **Step 4: Widget tests** for detail render + permission hiding, reset password dialog calls API, create form validation + save payload, edit form initial values + update payload (including clearing email to null).
- [ ] **Step 5: Run targeted tests** + analyze.

### Task 4: Organization unit detail and form

**Files:**
- Create: `lib/features/admin/admin_org_unit_detail_screen.dart`
- Create: `lib/features/admin/admin_org_unit_form_screen.dart`
- Test: `test/features/admin/admin_org_unit_test.dart`

- [ ] **Step 1: Implement org unit detail** (Kode, Nama, Tipe, Induk from `organizationUnitsProvider` map fallback id, Kedalaman, Status badge, Dibuat/Diubah); `Ubah unit` (`admin-unit-edit`) gated by `organization_units:update`; on success invalidate detail/all/lookup providers.
- [ ] **Step 2: Implement org unit form** create/edit; create fields: type ChoiceChips (`admin-unit-type-{type}`), parent dropdown filtered by allowed parent types, code, name, active Switch; edit shows read-only type/code/parent and edits name + active; validation parent required for non-company, code required, name required; save calls create/update then pop `true`.
- [ ] **Step 3: Widget tests** for create parent filtering (e.g., division only plants; company without parent), missing parent validation, create payload, edit payload, detail permission gating.
- [ ] **Step 4: Run targeted tests** + analyze.

### Task 5: Verification and checklist

- [ ] Full `flutter analyze` and `flutter test`.
- [ ] Build debug APK with `API_BASE_URL=http://192.168.11.2:3200`, install on device.
- [ ] Live smoke with `demo.audit.manager`: Profil → Administrasi → daftar pengguna (search/filter), detail pengguna, daftar unit organisasi, detail unit; verify edit/create buttons hidden for read-only account.
- [ ] Update `docs/superpowers/plans/phase-a-gap-checklist.md` Administrasi line and slice log.
- [ ] Commit and push.
