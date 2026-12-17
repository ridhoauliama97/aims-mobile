# Collaboration & Bulk Action Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add comments/mention and bulk cancel across backend live and mobile, following PRD collaboration rules and workflow/SoD/audit.

**Architecture:** Backend `comments` module + `entity_comments` migration + mention notifications; bulk-cancel endpoints on findings/CAPA controllers reusing existing `perform` workflow methods. Mobile reusable `CommentsSection` mounted on 5 detail screens, mention notification routing, and `/capa/bulk-actions` screen.

**Tech Stack:** NestJS/Fastify/Prisma/PostgreSQL (backend `Z:\aims\aims`, mirrored in `D:\Projects\panen\aims`), Flutter/Riverpod/Dio (mobile).

**Spec:** `docs/superpowers/specs/2026-12-17-collaboration-bulk-action-design.md`

## Global Constraints

- Backend coding rules: strict TS, no ordinary comments, consistent type imports, clean-code; no secrets in logs.
- Deploy: `prisma migrate deploy`, sync changed source + emitted `dist` to `Z:\aims\aims`, reload PM2 `aims-api`, probe live.
- No new mobile/backend dependencies.
- Workflow rules must not be bypassed: bulk cancel calls existing `perform` and writes audit trail.
- Keep unrelated existing modifications in both repos untouched.

## Review Focus

- Mention regex ignores emails, handles dots/underscores/hyphens in usernames, dedupes, skips self/unknown/inactive.
- Unauthorized/out-of-scope entity comments rejected.
- Bulk partial failure response and validation limits (1..50 ids, reason 1..2000).
- Comments section works in all 5 detail screens, errors shown and retry available.
- Deployment syncs only intended files while preserving pre-existing backend changes.

---

### Task 1: Backend comments/mention

**Files (touch on `D:\Projects\panen\aims`, mirror to `Z:\aims\aims`):**
- Create: `apps/api/prisma/migrations/20261217000000_entity_comments/migration.sql`
- Modify: `apps/api/prisma/schema.prisma` (model `entity_comments`)
- Create: `apps/api/src/modules/comments/comment.constants.ts`, `mention-parser.ts`, `mention-parser.spec.ts`, `comment.schema.ts`, `comment.service.ts`, `comment.controller.ts`, `comment.module.ts`
- Modify: `apps/api/src/app.module.ts`
- Test: `mention-parser.spec.ts` + targeted eslint/tsc on new files.

**Interfaces:**
- `parseMentions(body: string): string[]` (lowercase unique tokens, trimmed trailing punctuation).
- `CommentService.list(principal, {entity_type, entity_id})`, `create(principal, {entity_type, entity_id, body})`.
- `GET/POST /api/v1/comments`; `@Authenticated()`; access checks `permissionCode(resource,'read')` + `requireInScope`.

- [ ] Write failing mention parser spec (email ignored, punctuation, duplicates, self filter is service-level).
- [ ] Add migration + schema model; run `prisma generate`.
- [ ] Implement constants/schema/service/controller/module/app.module (raw Prisma `entity_comments` model, author names via users query, notification `mention` within transaction).
- [ ] Run targeted spec, lint/prettier on new files, `prisma migrate deploy` live DB, build dist, sync to Z:.

### Task 2: Backend bulk cancel

**Files:**
- Modify: `apps/api/src/modules/findings/finding.schema.ts`, `finding.service.ts`, `finding.controller.ts`, `finding.module.ts` (no change if service already exported), `capa.service.ts`, `capa.controller.ts`
- Test: add `finding-bulk.spec.ts` (pure result/error mapping if extracted to `bulk-action-result.ts`).

**Interfaces:**
- `bulkCancelSchema = z.object({ ids: z.array(z.uuid()).min(1).max(50), reason: z.string().trim().min(1).max(2000) })`.
- `FindingService.bulkCancel(principal, input)` / `CapaService.bulkCancel(principal, input)`.
- `POST /findings/bulk-cancel`, `POST /corrective-actions/bulk-cancel` returning `{total, succeeded, failed, results}`.

- [ ] Add schema + controller routes + service methods calling `perform(...CANCEL, {comment: reason})` per unique id, catching HttpException/DomainError to per-item result.
- [ ] Add header comment-free pure helper/test if needed; targeted backend spec.
- [ ] Rebuild dist, sync to Z:, reload/probe live with disposable finding/CAPA.

### Task 3: Mobile comments/mention

**Files:**
- Create: `lib/data/models/comment.dart`, `lib/data/api/comment_api.dart`, `lib/data/repositories/comment_repository.dart`, `lib/features/collaboration/comments_section.dart`
- Modify: `lib/app/data_providers.dart`, `lib/features/capa/finding_detail_screen.dart`, `lib/features/capa/capa_detail_screen.dart`, `lib/features/audits/audit_detail_screen.dart`, `lib/features/five_s/five_s_schedule_screen.dart`, `lib/features/p3/p3_schedule_screen.dart`, `lib/features/workspace/notifications_screen.dart`, `lib/features/workspace/workspace_test.dart`
- Tests: `test/data/models/comment_test.dart`, `test/data/api/comment_api_test.dart`, `test/features/collaboration/comments_section_test.dart`.

- [ ] Write failing model/API/Section widget tests (parse, paths/bodies, render mentions, post comment clears/invalidates, validation/error).
- [ ] Implement model/API/repository/providers/widget; mount in 5 screens.
- [ ] Add mention notification route mapping + tap navigation; tests for mapping.

### Task 4: Mobile bulk action

**Files:**
- Create: `lib/data/models/bulk_action.dart`, `lib/data/api/bulk_action_api.dart`, `lib/data/repositories/bulk_action_repository.dart`, `lib/features/capa/bulk_action_screen.dart`
- Modify: `lib/app/data_providers.dart`, `lib/app/router.dart`, `lib/features/capa/capa_list_screen.dart`
- Tests: `test/data/api/bulk_action_api_test.dart`, `test/features/capa/bulk_action_screen_test.dart`.

- [ ] Write failing API test (paths/method/body/parse partial results) and widget test (permission gating, selectable statuses, reason validation, submit calls API, results shown).
- [ ] Implement model/API/repo/providers/screen + entry icon/route.
- [ ] Implement per-item result summary and list refresh.

### Task 5: Verify & deploy

- [ ] Backend targeted tests, `prisma migrate deploy` (already applied), build API dist, sync changed files+dist to Z:, reload PM2 `aims-api` (or user reload if no SSH), live curl probes: comments list/post + mention notification, bulk-cancel validation/flow.
- [ ] Mobile: `flutter analyze`, full `flutter test`, build debug APK, install, live smoke comments on finding/CAPA/schedule + mention notification + bulk action screen.
- [ ] Update `docs/superpowers/plans/phase-a-gap-checklist.md`; commit/push mobile; commit backend only intended paths if feasible.
