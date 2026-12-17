# Mobile Checklist Template Management Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Allow users with `audit_checklists:update/publish` to manage checklist template drafts and publish them from the mobile app.

**Architecture:** New `AuditChecklistApi` (Dio) + `AuditChecklistRepository` (error mapping), detail models in `checklist_template.dart`, two screens (list, detail) entered from `AuditListScreen` app bar. Mutations are online-only and permission-gated.

**Tech Stack:** Flutter, Riverpod 3, Dio, go_router, material_ui, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-17-mobile-checklist-template-management-design.md`

## Global Constraints

- No new dependencies; reuse `AimsColors`, `AsyncView`, `MobilePageHeader`, `ScrollablePage`, `StickyActionBar`.
- Do not touch `README.md` pre-existing modifications or offline outbox flows.
- UI copy in Bahasa Indonesia; light theme.
- Quality gate: `flutter analyze` then `flutter test`.
- File line endings must remain LF (do not run `dart format` across unrelated files).

## Review Focus

- Published version must never show add/delete/publish controls, even if backend allows read.
- A user with only `audit_checklists:read` must not see the entry icon or any mutation button.
- Failed mutation (e.g. publish 422 "Section has no items") must keep the loaded detail and show the backend message.
- Creating a draft when one already exists: button hidden; backend 409 still shown if forced.
- Auto sequence numbers must not collide when existing sections/items have null or non-contiguous `sequence_no`.

---

### Task 1: Models + API + Repository + Providers

**Files:**
- Modify: `lib/data/models/checklist_template.dart`
- Create: `lib/data/api/audit_checklist_api.dart`
- Create: `lib/data/repositories/audit_checklist_repository.dart`
- Modify: `lib/app/data_providers.dart`
- Test: `test/data/models/checklist_template_test.dart`
- Test: `test/data/api/audit_checklist_api_test.dart`

**Interfaces:**
- Produces:
  - `ChecklistTemplateDetail { id, code, name, description, currentVersionId, versions, selectedVersion }`
  - `ChecklistTemplateVersion { id, versionNo, status }`, `bool get isDraft`
  - `ChecklistSection { id, sectionNo, title, sequenceNo, items }`
  - `ChecklistItem { id, itemNo, questionText, guidance, expectedEvidence, sequenceNo, isRequired }`
  - `AuditChecklistApi` methods: `templates()`, `templateDetail(id, {versionId})`, `createDraftVersion(id)`, `createSection({versionId, title, sectionNo, sequenceNo})`, `createItem({sectionId, questionText, itemNo, guidance, sequenceNo})`, `deleteSection(id)`, `deleteItem(id)`, `publishVersion(id)`
  - Providers: `auditChecklistApiProvider`, `auditChecklistRepositoryProvider`, `checklistAdminTemplatesProvider`

- [ ] **Step 1: Write failing model parsing test**
  Assert `ChecklistTemplateDetail.fromJson` parses `versions`, `selected_version.sections[].items[]`, nullable `version_id` absent, and null `guidance`/`section_no`.
- [ ] **Step 2: Write failing API test with `FakeAdapter`**
  Assert paths/methods: GET `/audit-checklist-templates`; GET `/audit-checklist-templates/t1?version_id=v2`; POST `/audit-checklist-templates/t1/versions` returns id; POST `/audit-checklist-sections` body; POST `/audit-checklist-items` body; DELETE section/item; POST `/audit-checklist-versions/v1/publish`.
- [ ] **Step 3: Run tests, expect fail**
  `flutter test test/data/models/checklist_template_test.dart test/data/api/audit_checklist_api_test.dart`
- [ ] **Step 4: Implement models, API, repository, providers**
  Repository wraps every call in `mapDioFailure`. Providers in `lib/app/data_providers.dart`. `checklistAdminTemplatesProvider` is `FutureProvider.autoDispose<List<ChecklistTemplate>>`.
- [ ] **Step 5: Run tests, expect pass**

### Task 2: Template list screen + entry + routes

**Files:**
- Create: `lib/features/audits/checklist_templates_screen.dart`
- Modify: `lib/features/audits/audit_list_screen.dart` (app bar action visible when `canAny(profile, ['audit_checklists:update', 'audit_checklists:publish'])`)
- Modify: `lib/app/router.dart` (routes `/audits/checklists` and `/audits/checklists/:templateId`, declared before `/audits/:planId`)

**Interfaces:**
- Consumes `checklistAdminTemplatesProvider`, `auditChecklistRepositoryProvider`.
- Produces route names used by detail screen.

- [ ] **Step 1: Build `ChecklistTemplatesScreen`** — AppBar `Template Checklist`, refresh action, `AsyncView` list of cards (code, name, published status subtitle), tap pushes `/audits/checklists/:id` then invalidates `checklistAdminTemplatesProvider` and `checklistTemplatesProvider`. Empty state text.
- [ ] **Step 2: Wire routes and AuditListScreen icon** with permission gate.
- [ ] **Step 3: Add widget test** in `test/features/audits/checklist_management_test.dart`: list renders templates and opens detail; entry icon absent when only `audit_checklists:read` (test helper via `AuditListScreen` may be heavy — instead test permission helper directly plus list screen).

### Task 3: Template detail screen (draft, add/delete, publish)

**Files:**
- Create: `lib/features/audits/checklist_template_detail_screen.dart`
- Modify: `lib/app/router.dart`
- Test: `test/features/audits/checklist_management_test.dart`
- Modify: `test/support/fakes.dart` (add `FakeAuditChecklistApi`)

**Interfaces:**
- Consumes `auditChecklistRepositoryProvider`, `currentUserProfileProvider`, `checklistTemplatesProvider`, `checklistAdminTemplatesProvider`.
- Produces `ChecklistTemplateDetailScreen({required String templateId})`.

- [ ] **Step 1: Write failing widget tests**
  - Draft version + update permission: shows sections/questions, `Tambah bagian`, `Tambah pertanyaan`; create draft button hidden when draft exists; published version shows freeze notice and no add/delete/publish.
  - Tap `Tambah bagian` fills title → calls `createSection` with auto `sectionNo`/`sequenceNo` and reloads; tap `Tambah pertanyaan` fills question + guidance → calls `createItem` with auto itemNo/sequence; delete calls delete API after confirm.
  - Publish with publish permission: confirm dialog → `publishVersion` called, `checklistTemplatesProvider` invalidated, read-only state after reload.
  - Read-only `audit_checklists:read` profile: no mutation buttons.
  - Publish failure `AppFailure('Section "A" has no items')`: message shown, detail remains.
  - `Buat versi draft` calls API and selects new draft id.
- [ ] **Step 2: Run tests, expect fail**
- [ ] **Step 3: Implement screen**
  - Load detail with optional `versionId`; local `_detail`, `_loading`, `_busy`, `_loadError`; version chips reload by version id.
  - Compute next sequence = max existing sequence (nullable safe) + 1; sectionNo = next section count/index; itemNo = `${section.sectionNo ?? sectionIndex + 1}.${section.items.length + 1}`.
  - Add sheet returns fields; screen calls repo, shows SnackBar error on failure without clearing detail.
  - Publish confirm dialog; on success invalidate `checklistTemplatesProvider`, reload detail.
- [ ] **Step 4: Run targeted tests, expect pass**

### Task 3b: Create new template from scratch

**Files:**
- Modify: `lib/data/api/audit_checklist_api.dart`, `lib/data/repositories/audit_checklist_repository.dart`, `lib/features/audits/checklist_access.dart`, `lib/features/audits/checklist_templates_screen.dart`, `test/support/fakes.dart`
- Test: `test/data/api/audit_checklist_api_test.dart`, `test/features/audits/checklist_management_test.dart`

- [ ] Add `createTemplate({code, name, description})` to API/repository and `canCreateChecklists` helper.
- [ ] Convert `ChecklistTemplatesScreen` to stateful; show `Template baru` FAB only with `audit_checklists:create`; bottom sheet fields Kode/Nama/Deskripsi; POST then push `/audits/checklists/{id}` and invalidate template providers.
- [ ] Tests: API path/body, FAB gating, validation, successful create navigates to new draft detail.

### Task 4: Full verification

- [ ] **Step 1:** `flutter analyze` → no issues.
- [ ] **Step 2:** `flutter test` → all tests pass.
- [ ] **Step 3:** Live API smoke: login `demo.audit.manager`, GET templates/detail; optionally draft/section/item/publish on a temporary test template? Do not mutate existing demo templates without need; verify read paths via API and optionally create/publish a temp template then confirm it appears in list (no delete endpoint for template; avoid creating junk). Prefer read-only live check plus device UI smoke login as manager and open Template Checklist screen.
- [ ] **Step 4:** Build debug APK with `API_BASE_URL=http://192.168.11.2:3200`, install, smoke test manager flow and member (icon hidden).
