# Mobile Checklist Template Management — Design

**Date:** 2026-12-17
**Status:** Approved in chat ("Ya tambahkan dimobile untuk role yang memang memiliki permission itu")

## Intent

Let audit managers manage audit checklist templates from the mobile app without
switching to the web admin. Today mobile can only pick a published template in
`Mulai Audit`; adding sections/questions requires web or direct API calls.

## Scope

- Entry from `AuditListScreen` app bar, visible only when the signed-in user has
  `audit_checklists:create`, `audit_checklists:update` or `audit_checklists:publish`.
- Template list (read all templates) → template detail.
- Create a new template from scratch (`POST /audit-checklist-templates`), gated by
  `audit_checklists:create`, then navigate straight to its draft v1 detail.
- Template detail shows versions (chips), sections and questions.
- Draft workflow: create draft version (only when no draft exists), add section,
  add question, delete section/question, publish draft.
- Published/retired versions are read-only; show freeze notice.
- All mutations gated by permissions and online-only (no outbox/cache).
- Refresh `checklistTemplatesProvider` after publish so `Mulai Audit` sees the
  new version immediately.

## Non-goals

- Editing template metadata (name/description/is_active), editing existing
  question text, ISO links, question bank lookup, or reordering.
- Offline queue for template edits.

## Constraints

- Backend contract (verified in `apps/api`):
  - `GET /audit-checklist-templates` (list all)
  - `GET /audit-checklist-templates/:id?version_id=...` returns `versions` and
    `selected_version.sections[].items[]`
  - `POST /audit-checklist-templates/:id/versions` → `{id, version_no}`
  - `POST /audit-checklist-sections` `{audit_checklist_template_version_id, title, section_no?, sequence_no?}`
  - `POST /audit-checklist-items` `{audit_checklist_section_id, question_text, item_no?, guidance?, sequence_no?}`
  - `DELETE /audit-checklist-sections/:id`, `DELETE /audit-checklist-items/:id`
  - `POST /audit-checklist-versions/:id/publish`
  - Published versions are immutable; section/item writes only work on drafts.
  - Publish requires at least one section and each section at least one item.
- Add `AuditChecklistApi` + `AuditChecklistRepository` rather than widening
  `AuditPlanApi`, so existing fakes stay intact.
- Section/item numbers are auto-generated (next sequence), keeping the mobile
  forms to title/question + optional guidance.
- Errors surface backend `AppFailure.message`; never clear loaded data on a
  failed mutation.

## UI flow

`Audit Saya/Manager` app bar checklist icon → `Template Checklist` list →
template detail:
- version chips (`v1 Published`, `v2 Draft`)
- `Buat versi draft` when no draft and user can update
- `Publikasikan` when selected version is draft and user can publish
- draft: add/delete sections and questions
- published: read-only with freeze notice

## Approach

Direct API + repository with two screens (list, detail) using local screen
state for loading/busy/error. No new Riverpod controller layer, matching
lightweight form screens such as `CapaCreateScreen`. Rejected: extending
`AuditPlanApi` (breaks many fakes) and offline outbox (template admin is an
online master-data action).
