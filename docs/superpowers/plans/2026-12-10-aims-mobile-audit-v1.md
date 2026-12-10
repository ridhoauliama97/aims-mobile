# AIMS Mobile — Audit Internal v1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the Android field app for AIMS Internal Audit: see assigned audits, start an audit, answer checklist items with photos and findings, work through WiFi outages, and submit.

**Architecture:** Flutter client, Riverpod state, Dio HTTP with a cookie session interceptor. Server data is cached per user as JSON files under the app support directory. Mutations that can happen offline (`respond`, `evidence`, `finding` after a confirmed response) go into a persisted FIFO outbox flushed on reconnect and on demand. Audit actions (`start`, `submit`) stay online-only. No backend changes beyond an optional `mine=true` filter on the audit plan list.

**Tech Stack:** Flutter 3.50.2 / Dart 3.14.2, Material 3, flutter_riverpod, go_router, dio, flutter_secure_storage, connectivity_plus, image_picker, flutter_image_compress, path_provider, path, uuid, intl. Hand-written models; no code generation.

**Spec:** `docs/superpowers/specs/2026-12-10-aims-mobile-audit-design.md`

## Global Constraints

- Android only, portrait only, minSdk 24 (Flutter default).
- API base: `${API_BASE_URL}/api/v1`; `API_BASE_URL` comes from `--dart-define`; default `http://10.0.2.2:4000` for the emulator.
- Auth is the `aims_session` cookie. No Bearer token, no refresh token, no stored password. Server TTL is 480 minutes.
- Timeouts: connect 10 s, receive 20 s, upload 60 s.
- Uploads are raw binary bodies with `content-type`, `x-file-name`, and an `Idempotency-Key` header.
- Response values are exactly `comply`, `non_comply`, `not_applicable`.
- A finding can only be created from a `non_comply` response that is already confirmed by the server. Transitions (`start`, `submit`) are online-only.
- Photos: camera or gallery, longest edge 1600 px, JPEG quality 80, target below 2 MB.
- Per-user storage root: `<app support>/users/<userId>/`. Never flush another user's outbox.
- UI copy is Bahasa Indonesia; dates use `id_ID`. Light theme only.
- Page size is 50; the API maximum is 500; the plan list uses `mine=true`.
- Visual tokens and typography come from spec §11 (Barlow, Barlow Semi Condensed, IBM Plex Mono; navy `#1E3A5F`, action blue `#2563EB`, signals green/red/amber).
- No code generation, no new backend endpoints, no push notifications, no 5S/P3/CAPA in v1.

## Review Focus

1. **WiFi drops after a tap but before the response arrives.** The answer must remain queued, retry without duplicating, and never disappear. Test in Task 7.
2. **The session expires while the outbox is not empty.** A 401 must pause flushing and preserve the queue; after the same user logs in again, flushing resumes. Test in Task 7 and Task 10.
3. **Automatic finding mode creates a finding on `non_comply`.** The app must not offer or create a second finding. Test in Task 9.
4. **A company phone is handed to a second user with pending work.** The second user must not see or flush the first user's cache/outbox. Test in Task 10.
5. **The process is killed offline, then reopened while WiFi is still down.** A previously opened audit must open from cache with its queued answers intact. Test in Task 3 and Task 10.
6. **The idempotency lock returns 409 "still being processed".** Treat it as transient, not a permanent failure. Test in Task 8.

---

### Task 1: Backend `mine=true` filter

**Repository:** `Z:/aims/aims` (separate git repo; commit locally, do not push without approval).

**Files:**
- Modify: `apps/api/src/modules/audits/audit.schema.ts`
- Modify: `apps/api/src/modules/audits/audit-plan.service.ts:171-198`
- Test: `apps/api/test/phase4-audit.e2e.spec.ts`

**Interfaces:**
- Produces: `GET /api/v1/audit-plans?mine=true` returns only plans where `lead_auditor_user_id` is the caller or an `audit_auditors` row names the caller. `mine` is optional; omitted or `false` keeps today's behavior. The existing access-scope filter still applies.

- [ ] **Step 1: Write the failing test**

Add inside `describe('plan setup', ...)`:

```ts
it('filters the list to plans where the caller is lead or team auditor', async () => {
  const makePlan = (suffix: string, leadId: string | null) =>
    f.h.prisma.audit_plans.create({
      data: {
        plan_no: `${f.h.runId}-MINE-${suffix}`,
        title: `Mine ${suffix}`,
        status: 'planned',
        organization_unit_id: f.unitA,
        lead_auditor_user_id: leadId,
      },
    });
  const lead = await makePlan('LEAD', f.auditor.id);
  const team = await makePlan('TEAM', null);
  const other = await makePlan('OTHER', f.otherAuditor.id);
  await f.h.prisma.audit_auditors.create({
    data: { audit_plan_id: team.id, user_id: f.auditor.id, is_lead: false },
  });

  const mine = await f.ok(f.auditor, 'GET', '/audit-plans?mine=true&page_size=100');
  const mineIds = (mine.items as { id: string }[]).map((row) => row.id);
  expect(mineIds).toContain(lead.id);
  expect(mineIds).toContain(team.id);
  expect(mineIds).not.toContain(other.id);

  const all = await f.ok(f.auditor, 'GET', '/audit-plans?page_size=100');
  expect((all.items as { id: string }[]).map((row) => row.id)).toContain(other.id);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `pnpm --filter @aims/api exec vitest run test/phase4-audit.e2e.spec.ts`
Expected: skipped when `TEST_DATABASE_URL`/`MINIO_ENDPOINT` are unset; otherwise the `mine=true` assertion fails because the filter is ignored. Then run `pnpm --filter @aims/api typecheck` and confirm the test compiles.

- [ ] **Step 3: Add the schema field**

In `listAuditPlansSchema` add:

```ts
mine: z.enum(['true', 'false']).transform((value) => value === 'true').optional(),
```

- [ ] **Step 4: Add the filter**

In `AuditPlanService.list`, add to the `AND` array:

```ts
query.mine
  ? {
      OR: [
        { lead_auditor_user_id: principal.userId },
        { audit_auditors: { some: { user_id: principal.userId } } },
      ],
    }
  : {},
```

- [ ] **Step 5: Verify and commit**

Run:
```bash
pnpm --filter @aims/api typecheck
pnpm --filter @aims/api exec vitest run test/phase4-audit.e2e.spec.ts
```
Expected: typecheck passes; e2e passes or is skipped exactly as in Step 2.

```bash
git add apps/api/src/modules/audits/audit.schema.ts apps/api/src/modules/audits/audit-plan.service.ts apps/api/test/phase4-audit.e2e.spec.ts
git commit -m "feat: filter audit plans by assigned auditor"
```

---

### Task 2: Session HTTP layer

**Files:**
- Create: `lib/core/config/api_config.dart`
- Create: `lib/core/http/app_failure.dart`
- Create: `lib/core/http/session_interceptor.dart`
- Create: `lib/core/http/api_client.dart`
- Create: `lib/core/session/session_store.dart`
- Create: `lib/core/session/secure_session_store.dart`
- Create: `test/support/fakes.dart`
- Test: `test/core/http/session_interceptor_test.dart`
- Test: `test/core/http/app_failure_test.dart`

**Interfaces:**
- Produces:
  - `ApiConfig.baseUrl` (`String` from `String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:4000')`).
  - `abstract interface class SessionStore { Future<String?> readCookie(); Future<void> writeCookie(String value); Future<void> clearCookie(); Future<Map<String, dynamic>?> readProfile(); Future<void> writeProfile(Map<String, dynamic> json); Future<void> clearProfile(); }`
  - `class InMemorySessionStore implements SessionStore` in `test/support/fakes.dart`, with optional `initialCookie` and `initialProfile` constructor parameters.
  - `class SessionInterceptor extends Interceptor` with `setToken(String?)`, `onUnauthorized` callback, and automatic capture of `set-cookie: aims_session=...`.
  - `class ApiClient { final Dio dio; SessionInterceptor get sessionInterceptor; void setSessionToken(String? token); }`.
  - `class AppFailure implements Exception` with `message`, `code`, `correlationId`, `statusCode`, `isNetwork`, `isUnauthorized`; `factory AppFailure.fromDio(DioException error)`.

- [ ] **Step 1: Write the failing interceptor tests**

Use a fake adapter:
```dart
class FakeAdapter implements HttpClientAdapter {
  RequestOptions? lastRequest;
  ResponseBody respond = ResponseBody.fromString('{}', 200);
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream, Future<void>? cancel) async {
    lastRequest = options;
    return respond;
  }
  @override
  void close({bool force = false}) {}
}
```

Tests:
```dart
test('stores the session cookie from a login response', () async {
  final store = InMemorySessionStore();
  final dio = Dio(BaseOptions(baseUrl: 'http://test'));
  final adapter = FakeAdapter()
    ..respond = ResponseBody.fromString('', 204, headers: {
      'set-cookie': ['aims_session=abc123; Path=/; HttpOnly; Max-Age=28800'],
    });
  dio.httpClientAdapter = adapter;
  final interceptor = SessionInterceptor(store: store);
  dio.interceptors.add(interceptor);

  await dio.post('/api/v1/auth/login');
  await pumpEventQueue();

  expect(await store.readCookie(), 'abc123');
  expect(interceptor.currentToken, 'abc123');
});

test('adds the cookie header to later requests', () async {
  final store = InMemorySessionStore(initialCookie: 'abc123');
  final interceptor = SessionInterceptor(store: store);
  interceptor.setToken('abc123');
  final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = FakeAdapter();
  dio.interceptors.add(interceptor);

  await dio.get('/api/v1/auth/me');
  final adapter = dio.httpClientAdapter as FakeAdapter;

  expect(adapter.lastRequest!.headers['cookie'], 'aims_session=abc123');
});

test('clears the cookie and notifies on 401', () async {
  var unauthorized = false;
  final store = InMemorySessionStore(initialCookie: 'abc123');
  final interceptor = SessionInterceptor(store: store)..setToken('abc123');
  interceptor.onUnauthorized = () => unauthorized = true;
  final dio = Dio(BaseOptions(baseUrl: 'http://test'))
    ..httpClientAdapter = (FakeAdapter()..respond = ResponseBody.fromString('{}', 401));
  dio.interceptors.add(interceptor);

  await expectLater(dio.get('/api/v1/auth/me'), throwsA(isA<DioException>()));
  await pumpEventQueue();

  expect(unauthorized, isTrue);
  expect(interceptor.currentToken, isNull);
  expect(await store.readCookie(), isNull);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/core/http/session_interceptor_test.dart`
Expected: FAIL because the classes do not exist.

- [ ] **Step 3: Implement `SessionStore`, `ApiConfig`, `ApiClient`, `SessionInterceptor`**

`SessionInterceptor` behavior:
- `onRequest`: if `currentToken != null`, set `options.headers['cookie'] = 'aims_session=$currentToken'`.
- `onResponse`: read `response.headers['set-cookie']`; find the `aims_session=` entry; take the value before `;`. If `Max-Age=0`, clear; otherwise `setToken` and `unawaited(store.writeCookie(value))`.
- `onError`: if `statusCode == 401`, clear token + profile and call `onUnauthorized`; then `handler.next(err)`.

`ApiClient` uses `baseUrl: '${ApiConfig.baseUrl}/api/v1'`, `connectTimeout: 10s`, `receiveTimeout: 20s`, and adds the interceptor.

- [ ] **Step 4: Write the failing `AppFailure` tests**

```dart
test('maps a network error to an Indonesian message', () {
  final failure = AppFailure.fromDio(DioException(requestOptions: RequestOptions(path: '/x'), type: DioExceptionType.connectionError));
  expect(failure.isNetwork, isTrue);
  expect(failure.message, contains('Tidak dapat terhubung'));
});

test('maps 401 as unauthorized', () {
  final failure = AppFailure.fromDio(DioException(
    requestOptions: RequestOptions(path: '/x'),
    response: Response(requestOptions: RequestOptions(path: '/x'), statusCode: 401, data: {'message': 'Authentication required'}),
  ));
  expect(failure.isUnauthorized, isTrue);
});

test('maps 429 to the login throttle message', () {
  final failure = AppFailure.fromDio(DioException(
    requestOptions: RequestOptions(path: '/x'),
    response: Response(requestOptions: RequestOptions(path: '/x'), statusCode: 429, data: {'message': 'Too many login attempts. Try again later.'}),
  ));
  expect(failure.message, contains('Terlalu banyak percobaan'));
});
```

- [ ] **Step 5: Implement `AppFailure.fromDio` and run the tests**

Parse `response.data` as `Map` or JSON string; read `message`, `code`, `correlationId`; map 401/429/network; fallback `'Terjadi kesalahan. Coba lagi.'`.

Run:
```bash
flutter test test/core/http/session_interceptor_test.dart test/core/http/app_failure_test.dart
```
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/core test/support test/core
git commit -m "feat: add cookie session http layer"
```

---

### Task 3: Theme, app shell, splash, login, offline cold start

**Files:**
- Modify: `pubspec.yaml`
- Create: `assets/fonts/*.ttf`, `assets/fonts/OFL-*.txt`
- Modify: `lib/main.dart`
- Create: `lib/app/app.dart`
- Create: `lib/app/bootstrap.dart`
- Create: `lib/app/router.dart`
- Create: `lib/app/theme.dart`
- Create: `lib/app/providers.dart`
- Create: `lib/data/models/user_profile.dart`
- Create: `lib/data/models/branding.dart`
- Create: `lib/data/api/auth_api.dart`
- Create: `lib/data/api/branding_api.dart`
- Create: `lib/features/session/session_controller.dart`
- Create: `lib/features/splash/splash_screen.dart`
- Create: `lib/features/auth/login_controller.dart`
- Create: `lib/features/auth/login_screen.dart`
- Test: `test/features/session/session_controller_test.dart`
- Test: `test/features/auth/login_screen_test.dart`

**Interfaces:**
- Produces:
  - `sealed class SessionState` with `SessionRestoring`, `SessionAuthenticated({required UserProfile profile, bool offline = false})`, `SessionUnauthenticated({String? message})`.
  - `class SessionController extends Notifier<SessionState>` with `Future<void> restore()`, `Future<void> login(String username, String password)`, `Future<void> logout()`, `void forceLogout()`.
  - `abstract interface class AuthApi { Future<void> login(String username, String password); Future<UserProfile> me(); Future<void> logout(); Future<Uint8List> avatar(); }`
  - `HttpAuthApi(Dio dio)` implementation.
  - `class UserProfile` with `id`, `username`, `fullname`, `email`, `phone`, `division`, `company`, `avatarUrl`, `signatureUrl`, `roles`, `permissions`, `scopeKind`; `toJson`/`fromJson`.
  - `BrandingApi.current()` and `BrandingApi.logo()` (bytes, may return null on failure).
  - Providers in `lib/app/providers.dart`: `appSupportDirProvider`, `sessionStoreProvider`, `sessionInterceptorProvider`, `apiClientProvider`, `authApiProvider`, `brandingApiProvider`, `brandingProvider`, `sessionControllerProvider`.

- [ ] **Step 1: Add dependencies and bundled fonts**

Run:
```bash
flutter pub add flutter_riverpod go_router dio flutter_secure_storage connectivity_plus image_picker flutter_image_compress path_provider path uuid intl package_info_plus
flutter pub add flutter_localizations --sdk=flutter
```

Download static fonts and their OFL files:
```bash
mkdir -p assets/fonts
curl -L -o assets/fonts/Barlow-Regular.ttf  https://github.com/google/fonts/raw/main/ofl/barlow/Barlow-Regular.ttf
curl -L -o assets/fonts/Barlow-Medium.ttf   https://github.com/google/fonts/raw/main/ofl/barlow/Barlow-Medium.ttf
curl -L -o assets/fonts/Barlow-SemiBold.ttf https://github.com/google/fonts/raw/main/ofl/barlow/Barlow-SemiBold.ttf
curl -L -o assets/fonts/Barlow-Bold.ttf     https://github.com/google/fonts/raw/main/ofl/barlow/Barlow-Bold.ttf
curl -L -o assets/fonts/BarlowSemiCondensed-SemiBold.ttf https://github.com/google/fonts/raw/main/ofl/barlowsemicondensed/BarlowSemiCondensed-SemiBold.ttf
curl -L -o assets/fonts/BarlowSemiCondensed-Bold.ttf     https://github.com/google/fonts/raw/main/ofl/barlowsemicondensed/BarlowSemiCondensed-Bold.ttf
curl -L -o assets/fonts/IBMPlexMono-Regular.ttf https://github.com/google/fonts/raw/main/ofl/ibmplexmono/IBMPlexMono-Regular.ttf
curl -L -o assets/fonts/IBMPlexMono-Medium.ttf  https://github.com/google/fonts/raw/main/ofl/ibmplexmono/IBMPlexMono-Medium.ttf
curl -L -o assets/fonts/OFL-Barlow.txt https://github.com/google/fonts/raw/main/ofl/barlow/OFL.txt
curl -L -o assets/fonts/OFL-BarlowSemiCondensed.txt https://github.com/google/fonts/raw/main/ofl/barlowsemicondensed/OFL.txt
curl -L -o assets/fonts/OFL-IBMPlexMono.txt https://github.com/google/fonts/raw/main/ofl/ibmplexmono/OFL.txt
```

Declare `assets/fonts/` and the font families in `pubspec.yaml`. Family names: `Barlow`, `Barlow Semi Condensed`, `IBM Plex Mono`.

- [ ] **Step 2: Write the failing session controller tests**

`test/support/fakes.dart` gets `InMemorySessionStore` and `FakeAuthApi`:
```dart
class FakeAuthApi implements AuthApi {
  UserProfile? profile;
  Object? loginError;
  Object? meError;
  @override Future<void> login(String username, String password) async { if (loginError != null) throw loginError!; }
  @override Future<UserProfile> me() async { if (meError != null) throw meError!; return profile!; }
  @override Future<void> logout() async {}
}
```

Tests:
```dart
test('no cookie means unauthenticated', ...);
test('valid cookie restores the profile and persists it', ...);
test('network error with a cached profile restores offline', ...);
test('401 clears the cookie and profile', ...);
test('login stores cookie, profile, and authenticated state', ...);
```

For the 401 test, assert `await store.readCookie()` is null and the state is `SessionUnauthenticated`.

- [ ] **Step 3: Run the tests to verify they fail**

Run: `flutter test test/features/session/session_controller_test.dart`
Expected: FAIL because the controller does not exist.

- [ ] **Step 4: Implement session and auth**

`SessionController.build()` returns `SessionRestoring()`, wires `SessionInterceptor.onUnauthorized = forceLogout`, and does not auto-restore. `restore()` implements the five cases from the spec §8.3. `login` posts, fetches `/auth/me`, persists the profile, sets the token on the interceptor, and sets `SessionAuthenticated`. `logout` calls the API, clears cookie/profile, and keeps per-user files.

- [ ] **Step 5: Build the theme and app shell**

`AppTheme.light()`:
- `ColorScheme.fromSeed(seedColor: AimsColors.blue)` with `primary: blue`, `onPrimary: white`, `error: nonComply`.
- `scaffoldBackgroundColor: paper`, `surface: surface`, `fontFamily: 'Barlow'`.
- `textTheme`: `displaySmall`/`headlineSmall` use `Barlow Semi Condensed` weight 600/700; `bodyMedium` Barlow 16sp with height 1.5; `labelSmall` IBM Plex Mono 12sp.
- `AppBarTheme`: navy background, white foreground, no elevation.
- `FilledButtonThemeData`: height 52, radius 12, Barlow SemiBold 16.
- `InputDecorationTheme`: border `#E2E8F0`, radius 12, content padding 16.
- `ChipTheme`, `DividerTheme` (border color).

`main.dart`:
```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final dir = await getApplicationSupportDirectory();
  runApp(ProviderScope(overrides: [appSupportDirProvider.overrideWithValue(dir)], child: const AimsApp()));
}
```

`AimsApp` uses `MaterialApp.router` with `routerConfig: ref.watch(routerProvider)`, `theme: AppTheme.light()`, `locale: Locale('id', 'ID')`, `supportedLocales: [Locale('id','ID')]`, and `localizationsDelegates` from `flutter_localizations` (add the SDK dependency).

- [ ] **Step 6: Build splash and login**

Splash: navy full screen, white AIMS wordmark, progress indicator, calls `restore()` once in `initState`.

Login: logo (from `BrandingApi.logo()`, fallback to a text mark), app name, NIK field, password field (obscured, visibility toggle), "Masuk" button, inline error text. Validation: NIK required; password required. Button loading state. Keyboard safe area.

Router routes: `/splash`, `/login`, `/audits` (placeholder `Scaffold` for now), `/profile` (placeholder). Redirect logic as in spec §8.3.

- [ ] **Step 7: Write the login widget test**

```dart
testWidgets('validates empty fields and logs in with a valid form', (tester) async {
  final store = InMemorySessionStore();
  final auth = FakeAuthApi()..profile = profileFixture;
  await tester.pumpWidget(ProviderScope(
    overrides: [sessionStoreProvider.overrideWithValue(store), authApiProvider.overrideWithValue(auth)],
    child: const MaterialApp(home: LoginScreen()),
  ));
  await tester.tap(find.text('Masuk'));
  await tester.pump();
  expect(find.text('NIK wajib diisi'), findsOneWidget);
  expect(find.text('Password wajib diisi'), findsOneWidget);

  await tester.enterText(find.byKey(const Key('login-nik')), '1234');
  await tester.enterText(find.byKey(const Key('login-password')), 'secret');
  await tester.tap(find.text('Masuk'));
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(tester.element(find.byType(LoginScreen)));
  expect(container.read(sessionControllerProvider), isA<SessionAuthenticated>());
});
```

Add `test/support/fixtures.dart` with `final profileFixture = UserProfile(...)` used by the auth fakes.

Use a `ProviderContainer` attached to the widget tree or assert via the `SessionController` state through `tester.element(find.byType(LoginScreen))`.

- [ ] **Step 8: Run tests, analyze, commit**

Run:
```bash
flutter test test/features/session test/features/auth
flutter analyze
```
Expected: PASS; no analyzer errors.

```bash
git add pubspec.yaml pubspec.lock assets lib test
git commit -m "feat: add app shell, theme, session and login"
```

---

### Task 4: Local storage, models, audit list

**Files:**
- Create: `lib/core/storage/local_store.dart`
- Create: `lib/core/storage/user_storage.dart`
- Create: `lib/data/models/page_result.dart`
- Create: `lib/data/models/audit_plan.dart`
- Create: `lib/data/models/workflow_action.dart`
- Create: `lib/data/api/audit_api.dart` (plan interface + HTTP implementation for list/detail only)
- Create: `lib/data/cache/audit_cache.dart`
- Create: `lib/data/repositories/audit_plan_repository.dart`
- Create: `lib/features/audits/audit_list_controller.dart`
- Create: `lib/features/audits/audit_list_screen.dart`
- Create: `lib/features/audits/widgets/audit_card.dart`
- Create: `lib/core/widgets/status_badge.dart`
- Create: `lib/core/widgets/async_view.dart`
- Test: `test/core/storage/local_store_test.dart`
- Test: `test/data/models/audit_plan_test.dart`
- Test: `test/features/audits/audit_list_controller_test.dart`

**Interfaces:**
- Produces:
  - `class LocalStore { LocalStore(Directory root); Future<Map<String, dynamic>?> readJson(String relativePath); Future<List<dynamic>?> readJsonList(String relativePath); Future<void> writeJson(String relativePath, Object value); Future<void> delete(String relativePath); File file(String relativePath); }`
  - `class UserStorage { UserStorage(Directory base); LocalStore forUser(String userId); }`
  - `class PageResult<T> { final List<T> items; final int page; final int pageSize; final int total; }`
  - `class AuditPlanSummary` with `id`, `planNo`, `title`, `status`, `plannedStart`, `plannedEnd`, `organizationUnitId`, `leadAuditorUserId`.
  - `class AuditPlanDetail` with all plan fields plus `execution` (`AuditExecutionRef?`), `actions` (`List<WorkflowAction>`), `auditors` (`List<PlanAuditor>`), `schedules`, `scopes`, `findings`, `programme`.
  - `class WorkflowAction { final String actionCode; final String? name; final String toStateCode; final bool requiresComment; final bool requiresEvidence; }`
  - `abstract interface class AuditPlanApi { Future<PageResult<AuditPlanSummary>> listMyPlans({int page = 1, int pageSize = 50}); Future<AuditPlanDetail> detail(String planId); }`
  - `class AuditCache { AuditCache(LocalStore store); Future<void> savePlans(PageResult<AuditPlanSummary> page, {required bool append}); Future<PageResult<AuditPlanSummary>?> loadPlans(); Future<void> savePlan(AuditPlanDetail plan); Future<AuditPlanDetail?> loadPlan(String planId); }`
  - `class AuditPlanRepository` with `cachedPlans()`, `fetchFirstPage()`, `fetchNextPage()`, `detail(planId)`, `cachedDetail(planId)`.
  - Providers: `userStorageProvider`, `auditCacheProvider`, `currentUserIdProvider`, `auditPlanApiProvider`, `auditPlanRepositoryProvider`, `auditListControllerProvider`.

- [ ] **Step 1: Write the failing storage and model tests**

`local_store_test.dart`:
```dart
test('writes and reads json atomically', () async {
  final dir = await Directory.systemTemp.createTemp('aims-store');
  final store = LocalStore(dir);
  await store.writeJson('cache/list.json', {'items': [1, 2]});
  expect(await store.readJson('cache/list.json'), {'items': [1, 2]});
  expect(File('${dir.path}/cache/list.json.tmp').existsSync(), isFalse);
});

test('returns null for a missing file', ...);

test('keeps users isolated', () async {
  final base = await Directory.systemTemp.createTemp('aims-users');
  final storage = UserStorage(base);
  final a = storage.forUser('user-a');
  final b = storage.forUser('user-b');
  await a.writeJson('outbox.json', {'ops': ['a']});
  expect(await b.readJson('outbox.json'), isNull);
});
```

`audit_plan_test.dart`: parse a fixture row with dates/status/actions and assert typed fields; missing optional fields become null; unknown status stays a string.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/core/storage/local_store_test.dart test/data/models/audit_plan_test.dart`
Expected: FAIL because the classes do not exist.

- [ ] **Step 3: Implement storage, models, cache, repository**

`LocalStore.writeJson`:
1. Create the parent directory.
2. Write `<path>.tmp` with `flush: true`.
3. Delete the target if it exists.
4. Rename the temp file to the target.
   Add `// shortcut: Windows rename cannot replace an existing file, so delete first; revisit if atomicity becomes critical.`

`AuditCache` stores `lists/plans.json` with `{page, page_size, total, items}` and `plans/<id>.json` for detail.

`AuditPlanRepository`:
- `fetchFirstPage()` calls `listMyPlans(page: 1)` and saves the page.
- `fetchNextPage()` calls page + 1 and appends by id.
- `cachedPlans()` reads the cache.
- `detail()` tries the network; on network failure returns the cached detail; on other failures rethrows.

- [ ] **Step 4: Write the failing audit list controller tests**

```dart
test('loads cached plans before the network', ...);
test('refreshes and replaces the cache', ...);
test('keeps cached plans when refresh fails with a network error', ...);
test('filters tabs locally', () {
  // planned/scheduled/rescheduled -> upcoming
  // in_progress -> running
  // submitted/verification/completed/closed -> done
});
```
Expose pure functions `List<AuditPlanSummary> filterUpcoming(...)`, `filterRunning(...)`, `filterDone(...)` in the controller file.

- [ ] **Step 5: Implement the controller and screen**

`AuditListController extends AsyncNotifier<AuditListState>`:
```dart
class AuditListState {
  final List<AuditPlanSummary> plans;
  final int total;
  final AppFailure? refreshError;
  bool get hasMore => plans.length < total;
}
```
`build()` loads cache; if empty, fetches the first page. `refresh()` fetches page 1 and replaces. `loadMore()` fetches the next page. When a network error occurs with data present, keep the data and set `refreshError`; otherwise rethrow.

Screen:
- AppBar: title "Audit Saya", profile avatar action.
- Tabs: "Semua", "Akan datang", "Berjalan", "Selesai" (client-side).
- Body: `RefreshIndicator` + `ListView.separated`.
- Card: status rail on the left, `plan_no` in IBM Plex Mono, title, date range, unit name (resolved later; for this task show the unit id or omit), "Lead"/"Anggota" chip based on `leadAuditorUserId == currentUserId`.
- Empty state: "Belum ada audit untuk Anda" + "Tarik ke bawah untuk memuat ulang".
- Error state with "Coba lagi".
- Pending sync badge placeholder for Task 7.

Apply the visual direction: flat rows, hairline dividers, no repeated rounded cards; the status rail is the signature element.

- [ ] **Step 6: Run tests and analyze**

Run:
```bash
flutter test test/core/storage test/data/models test/features/audits/audit_list_controller_test.dart
flutter analyze
```
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add lib test
git commit -m "feat: add audit list with local cache"
```

---

### Task 5: Audit detail, actions, start audit, lookups

**Files:**
- Create: `lib/data/api/lookup_api.dart`
- Create: `lib/data/repositories/lookup_repository.dart`
- Create: `lib/data/models/checklist_template.dart`
- Extend: `lib/data/api/audit_api.dart` (start, checklist templates)
- Extend: `lib/data/repositories/audit_plan_repository.dart`
- Create: `lib/features/audits/audit_detail_controller.dart`
- Create: `lib/features/audits/audit_detail_screen.dart`
- Create: `lib/features/audits/start_audit_sheet.dart`
- Test: `test/features/audits/audit_detail_controller_test.dart`
- Test: `test/data/models/audit_plan_test.dart`

**Interfaces:**
- Produces:
  - `AuditPlanApi.checklistTemplates()` → `List<ChecklistTemplate>` (`id`, `code`, `name`, `currentVersionId`).
  - `AuditPlanApi.startAudit(String planId, {required String versionId, String? auditeeUnitId, String? comment})` → `AuditPlanDetail` (refetch after the transition).
  - `LookupApi.organizationUnits()` → `Map<String, String>`; `LookupApi.users()` → `Map<String, String>`.
  - `LookupRepository` caches both maps in memory for the session.
  - `AuditDetailController` with `AuditPlanDetail? plan`, `bool loading`, `AppFailure? error`, `bool get canStart`, `Future<String?> start({required String versionId, String? auditeeUnitId, String? comment})`.
  - Providers: `lookupApiProvider`, `lookupRepositoryProvider`, `auditDetailControllerProvider.family(planId)`.

- [ ] **Step 1: Write the failing detail controller tests**

```dart
test('start is available only when actions contain start and no execution exists', ...);
test('start is hidden when the plan is only planned', ...);
test('start calls the API, refetches detail, and returns the execution id', ...);
test('checklist picker auto-selects the only published template', ...);
```

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/audits/audit_detail_controller_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement the detail API, controller, and screen**

Detail screen sections:
1. Header: title, `plan_no` (mono), status badge, date range.
2. "Ringkasan": objective, audit type, unit (resolved name), lead/team chips.
3. "Jadwal": scheduled start/end.
4. "Scope": list of scope unit names.
5. "Temuan": `finding_no` + status list, or empty text.
6. Bottom action bar:
   - If `canStart`: "Mulai Audit" (filled button).
   - Else if `plan.execution != null`: "Buka Checklist".
   - Else: no action, show the status explanation.

Start sheet:
- Checklist dropdown/list. If exactly one template with a non-null `currentVersionId`, preselect it. If none, show "Belum ada checklist published" and disable submit.
- Optional auditee unit picker (searchable list from lookup).
- Optional comment field.
- On submit: call `start`, refetch detail, pop with the execution id.
- On server 400 with ISO mismatch, show "Checklist tidak cocok dengan standar program audit ini."

- [ ] **Step 4: Wire lookups**

`LookupRepository` fetches `GET /organization-units?page_size=500` and `GET /users?page_size=500`. The audit detail uses unit names; the start sheet uses the unit picker; the team display uses user full names. If a lookup fails, fall back to the id's first 8 characters.

- [ ] **Step 5: Write/complete the model test and run tests**

Extend `audit_plan_test.dart` for `actions`, `execution`, `auditors`, and missing `programme`.

Run:
```bash
flutter test test/features/audits/audit_detail_controller_test.dart test/data/models/audit_plan_test.dart
flutter analyze
```
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib test
git commit -m "feat: add audit detail and start flow"
```

---

### Task 6: Execution checklist and progress

**Files:**
- Create: `lib/data/models/audit_execution.dart`
- Extend: `lib/data/api/audit_api.dart` (`execution(id)`)
- Extend: `lib/data/cache/audit_cache.dart` (execution save/load)
- Create: `lib/data/repositories/audit_execution_repository.dart`
- Create: `lib/features/audits/checklist_controller.dart`
- Create: `lib/features/audits/checklist_screen.dart`
- Create: `lib/features/audits/widgets/checklist_item_tile.dart`
- Create: `lib/features/audits/widgets/response_rail.dart`
- Test: `test/data/models/audit_execution_test.dart`
- Test: `test/features/audits/checklist_controller_test.dart`

**Interfaces:**
- Produces:
  - `class AuditExecution { final String id; final String? executionNo; final String status; final AuditExecutionPlanRef plan; final List<AuditExecutionItem> items; }`
  - `class AuditExecutionItem { final String id; final String? itemNo; final String? sectionTitle; final String questionText; final String? guidance; final AuditResponse? response; final int evidenceCount; final AuditFindingRef? finding; }`
  - `class AuditResponse { final String id; final String response; final String? remarks; final String? respondedAt; }`
  - `AuditExecutionApi.execution(String id)` → `AuditExecution`.
  - `AuditExecutionRepository.cached(id)`, `refresh(id)`, `updateLocalResponse(executionId, itemId, response, remarks)`.
  - `ChecklistController` with `AuditExecution? execution`, `bool loading`, `AppFailure? error`, `int answered`, `int total`, `double progress`, `List<ItemSection> sections`, `Future<void> refresh()`.
  - `class ItemSection { final String? title; final List<AuditExecutionItem> items; }`
  - Provider: `auditExecutionApiProvider`, `auditExecutionRepositoryProvider`, `checklistControllerProvider.family(executionId)`.

- [ ] **Step 1: Write the failing model and controller tests**

Parse a fixture execution with two sections, one answered and one unanswered. Assert:
- `answered == 1`, `total == 2`, `progress == 0.5`.
- `sections` preserve API order and group by `section_title`.
- `refresh` falls back to the cache on a network error.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/data/models/audit_execution_test.dart test/features/audits/checklist_controller_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement the execution model, repository, and controller**

Repository refresh saves to `executions/<id>.json`; cached load returns it. `updateLocalResponse` mutates the cached execution and returns the updated item.

- [ ] **Step 4: Build the checklist screen**

- AppBar: plan title, progress text `12/38 terjawab`, sync indicator placeholder.
- Sticky progress bar (brand blue).
- `CustomScrollView` with per-section headers and item rows.
- Item row: 4dp status rail (green/red/grey/dashed amber for pending), `item_no` mono, question max 2 lines, photo count icon, finding chip.
- Tap → item screen (Task 7). For this task, the tap can be disabled with a TODO-free placeholder; Task 7 wires it.
- Empty state only if no items.

- [ ] **Step 5: Run tests and analyze**

Run:
```bash
flutter test test/data/models/audit_execution_test.dart test/features/audits/checklist_controller_test.dart
flutter analyze
```
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib test
git commit -m "feat: add execution checklist with progress"
```

---

### Task 7: Outbox, respond, item screen, sync

**Files:**
- Create: `lib/data/outbox/outbox_operation.dart`
- Create: `lib/data/outbox/outbox_store.dart`
- Create: `lib/data/outbox/outbox_queue.dart`
- Create: `lib/data/outbox/sync_engine.dart`
- Create: `lib/core/connectivity/connectivity_monitor.dart`
- Create: `lib/core/connectivity/connectivity_plus_monitor.dart`
- Extend: `lib/data/api/audit_api.dart` (`respond`)
- Extend: `lib/data/repositories/audit_execution_repository.dart`
- Create: `lib/features/sync/sync_controller.dart`
- Create: `lib/features/sync/sync_banner.dart`
- Create: `lib/features/sync/sync_sheet.dart`
- Create: `lib/features/audits/item_controller.dart`
- Create: `lib/features/audits/item_screen.dart`
- Create: `lib/features/audits/widgets/response_selector.dart`
- Test: `test/data/outbox/outbox_queue_test.dart`
- Test: `test/data/outbox/sync_engine_test.dart`
- Test: `test/features/audits/item_controller_test.dart`

**Interfaces:**
- Produces:
  - `enum OutboxKind { respond, evidence, finding }`
  - `class OutboxOperation { final String id; final OutboxKind kind; final String executionId; final String entityId; final Map<String, dynamic> payload; final String? mediaPath; final String? fileName; final String? contentType; final String? idempotencyKey; final DateTime createdAt; final int attempts; final String? lastError; final bool failed; }`
  - `class OutboxStore { Future<List<OutboxOperation>> load(); Future<void> save(List<OutboxOperation> operations); }`
  - `class OutboxQueue` with `ensureLoaded()`, `operations`, `pendingCount`, `pendingForItem(itemId)`, `enqueueRespond(executionId, itemId, response, remarks)`, `enqueueEvidence(...)`, `enqueueFinding(...)`, `remove(id)`, `removeDependentsForItem(itemId)`, `markFailed(id, message)`, `retry(id)`.
  - `class SyncEngine` with `SyncEngine({required OutboxQueue queue, required AuditExecutionApi executionApi, required AuditCache cache})` and `Future<SyncOutcome> flush()`.
  - `class SyncOutcome { final SyncStatus status; final Set<String> changedExecutionIds; final OutboxOperation? operation; final AppFailure? failure; }`; `enum SyncStatus { idle, done, offline, unauthorized, transient, failed }`.
  - `abstract interface class ConnectivityMonitor { Stream<bool> get onOnline; Future<bool> isOnline(); }`; `ConnectivityPlusMonitor` implementation.
  - `SyncController` with `SyncState { bool syncing; int pending; SyncStatus lastStatus; AppFailure? failure; }`, `Future<void> syncNow()`.
  - `ItemController` with `AuditExecutionItem? item`, `String? draftRemarks`, `bool saving`, `Future<void> selectResponse(String value)`, `Future<void> saveRemarks(String text)`.
  - Providers: `connectivityMonitorProvider`, `outboxQueueProvider`, `syncEngineProvider`, `syncControllerProvider`, `itemControllerProvider.family((executionId, itemId))` (use a record key).

- [ ] **Step 1: Write the failing outbox queue tests**

```dart
test('coalesces repeated responses in the original queue position', () async {
  final queue = OutboxQueue(OutboxStore(store));
  await queue.ensureLoaded();
  await queue.enqueueRespond('exec-1', 'item-1', 'non_comply', 'A');
  await queue.enqueueRespond('exec-1', 'item-2', 'comply', null);
  await queue.enqueueRespond('exec-1', 'item-1', 'comply', 'B');
  expect(queue.operations.map((op) => op.entityId), ['item-1', 'item-2']);
  expect(queue.operations.first.payload['response'], 'comply');
  expect(queue.operations.first.payload['remarks'], 'B');
});

test('persists the queue across instances', ...);
test('removing a respond also removes its dependent finding and evidence', ...);
```

- [ ] **Step 2: Write the failing sync tests**

Use fakes for `AuditExecutionApi` and a temp `AuditCache`.

```dart
test('flush stops on a network error and keeps the queue', ...);
test('a 401 pauses the flush and preserves the queue', ...);
test('a successful respond removes the op and reports the execution id', ...);
test('a business error marks the op failed and stops the flush', ...);
```

- [ ] **Step 3: Run to verify failure**

Run: `flutter test test/data/outbox`
Expected: FAIL.

- [ ] **Step 4: Implement the outbox, sync engine, and controller**

`OutboxQueue.enqueueRespond` replaces an existing respond for the same item **in place**; otherwise appends. Evidence/finding append. Persist after each mutation.

`SyncEngine.flush`:
- Process operations in order; skip nothing.
- On success: remove, update cache, delete media for evidence.
- On network error: return `offline`, keep the queue.
- On 401: return `unauthorized`, keep the queue.
- On evidence 409 containing `still being processed`: return `transient`, keep the op.
- On other 4xx/5xx: `markFailed`, return `failed` with the op.
- `changedExecutionIds` accumulates for cache refresh.

`SyncController` builds with pending count from the queue, listens to connectivity, and triggers `syncNow()` when online and authenticated. It invalidates the checklist/item providers for changed execution ids.

- [ ] **Step 5: Build the item screen and response selector**

- Full question + guidance.
- Three large segmented buttons: "Sesuai", "Tidak sesuai", "N/A". Selecting updates the local cache, enqueues, and triggers sync if online.
- Remarks textarea; saves on debounce 500 ms or on field blur; enqueues a respond only if a response is selected.
- Per-item status: "Tersimpan", "Menunggu sinkron", "Gagal — coba lagi".
- Evidence strip placeholder for Task 8.
- Finding button placeholder for Task 9.
- If the item has a finding, disable changing away from `non_comply` and show a lock note.

- [ ] **Step 6: Sync banner and sheet**

Banner at the top of the audit list/checklist when `pending > 0` or offline/failed. Tap opens `SyncSheet`: pending count, failed operation message, "Sinkron sekarang", "Coba lagi", "Buang" (confirm; discarding a respond also removes its dependents).

- [ ] **Step 7: Run tests and analyze**

Run:
```bash
flutter test test/data/outbox test/features/audits/item_controller_test.dart
flutter analyze
```
Expected: PASS.

- [ ] **Step 8: Commit**

```bash
git add lib test
git commit -m "feat: add offline response outbox and sync"
```

---

### Task 8: Photo evidence

**Files:**
- Create: `lib/data/models/attachment.dart`
- Create: `lib/data/media/media_storage.dart`
- Create: `lib/data/media/media_picker.dart`
- Extend: `lib/data/api/audit_api.dart` (`EvidenceApi`)
- Extend: `lib/data/outbox/sync_engine.dart`
- Create: `lib/data/repositories/evidence_repository.dart`
- Create: `lib/features/audits/widgets/evidence_strip.dart`
- Create: `lib/features/audits/evidence_viewer.dart`
- Test: `test/data/outbox/evidence_sync_test.dart`
- Test: `test/data/media/media_picker_test.dart`

**Interfaces:**
- Produces:
  - `class Attachment { final String attachmentId; final String fileName; final String contentType; final int sizeBytes; final String createdAt; }`
  - `abstract interface class EvidenceApi { Future<Attachment> upload(String itemId, File file, {required String idempotencyKey, required String fileName, required String contentType}); Future<List<Attachment>> list(String itemId); Future<Uint8List> download(String attachmentId); }`
  - `abstract interface class MediaPicker { Future<File?> camera(); Future<File?> gallery(); }`
  - `class MediaStorage { Future<File> save(File source); Future<void> delete(String path); Future<File?> file(String path); }`
  - `EvidenceRepository` with `pickAndQueue(executionId, itemId, source)`, `list(itemId)`, `download(attachmentId)`.
  - Providers: `mediaPickerProvider`, `mediaStorageProvider`, `evidenceApiProvider`, `evidenceRepositoryProvider`.

- [ ] **Step 1: Write the failing evidence sync tests**

```dart
test('uploads bytes with the persisted idempotency key and x-file-name', ...);
test('deletes the local media file after a successful upload', ...);
test('keeps the operation and reports transient on a 409 still being processed', ...);
test('a retry reuses the same idempotency key', ...);
```

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/data/outbox/evidence_sync_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement media storage, picker, API, and upload**

Compression:
```dart
final compressed = await FlutterImageCompress.compressAndGetFile(
  source.path,
  targetPath,
  minWidth: 1600,
  minHeight: 1600,
  quality: 80,
  format: CompressFormat.jpeg,
);
```
If the source is smaller, still copy it. Name the file `audit-<itemId>-<timestamp>.jpg`.

Upload with Dio:
```dart
final length = await file.length();
await dio.post(
  '/audit-execution-items/$itemId/evidence',
  data: file.openRead(),
  options: Options(headers: {
    Headers.contentLengthHeader: length,
    Headers.contentTypeHeader: contentType,
    'x-file-name': fileName,
    'idempotency-key': idempotencyKey,
  }),
);
```
Parse `AttachmentView`.

- [ ] **Step 4: Queue integration**

`EvidenceRepository.pickAndQueue` compresses, copies to the user media dir, creates the op with a new UUID key, and enqueues. The evidence button is disabled until a response exists (server rule). After sync success, increment the cached item's `evidence_count`, delete the local file, and refresh the item.

- [ ] **Step 5: Evidence strip and viewer**

- Thumbnails for local pending files (from the outbox) and server attachments (downloaded on demand).
- Camera and gallery buttons.
- Full-screen viewer with `InteractiveViewer`; download bytes through Dio with the cookie.
- Delete only local pending photos; confirm.

- [ ] **Step 6: Run tests and analyze**

Run:
```bash
flutter test test/data/outbox/evidence_sync_test.dart test/data/media
flutter analyze
```
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add lib test
git commit -m "feat: add photo evidence with compressed upload queue"
```

---

### Task 9: Findings

**Files:**
- Create: `lib/data/models/finding.dart`
- Extend: `lib/data/api/audit_api.dart` (`raiseFinding`)
- Extend: `lib/data/outbox/outbox_queue.dart` (finding helpers)
- Extend: `lib/data/outbox/sync_engine.dart` (finding reconcile)
- Create: `lib/features/audits/finding_controller.dart`
- Create: `lib/features/audits/finding_form_screen.dart`
- Extend: `lib/features/audits/item_screen.dart` (button gating)
- Test: `test/data/outbox/finding_sync_test.dart`
- Test: `test/features/audits/finding_controller_test.dart`

**Interfaces:**
- Produces:
  - `class Finding { final String id; final String? findingNo; final String title; final String status; }`
  - `class FindingDraft { final String? title; final String? description; final String? findingTypeId; final String? findingClassificationId; final String? conditionFound; final String? criteria; final String? causeSummary; final String? impact; final String? recommendation; final String? dueDate; }`
  - `AuditExecutionApi.raiseFinding(String itemId, FindingDraft draft)` → `Finding`.
  - `FindingController` with `Future<Finding> submit(String itemId, FindingDraft draft)`.
  - `canRaiseFinding(item, responseConfirmed)` pure function.

- [ ] **Step 1: Write the failing finding tests**

```dart
test('finding is not queued while its response is still pending sync', ...);
test('a 409 already-has-finding is reconciled by refreshing the item', ...);
test('a reconciled finding is removed from the queue without duplicating', ...);
test('finding form omits empty optional fields', ...);
```

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/data/outbox/finding_sync_test.dart test/features/audits/finding_controller_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement the finding flow**

- `canRaiseFinding`: `item.response?.response == 'non_comply' && item.finding == null && responseIsServerConfirmed`. A response is server-confirmed when `OutboxQueue.pendingForItem(itemId)` contains no `respond` operation.
- Button label: "Buat Temuan"; when the response is pending, show "Sinkronkan jawaban dulu" disabled.
- If a finding already exists (including auto-created), show "Lihat temuan" with the finding number/status.
- Form fields: title, description, finding type, classification, and an expandable "Detail tambahan" (condition, criteria, cause, impact, recommendation, due date). Omit empty strings from the payload.
- After success: update the cached item's finding, pop, refresh the checklist.

- [ ] **Step 4: Finding sync reconcile**

On a 409 from `POST .../finding`, fetch the item's execution, find the item; if `finding != null`, remove the op and update the cache; otherwise mark failed with the server message. Never create a second finding.

- [ ] **Step 5: Run tests and analyze**

Run:
```bash
flutter test test/data/outbox/finding_sync_test.dart test/features/audits/finding_controller_test.dart
flutter analyze
```
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib test
git commit -m "feat: add findings from checklist items"
```

---

### Task 10: Submit, profile, logout, per-user isolation

**Files:**
- Extend: `lib/data/api/audit_api.dart` (`submitAudit`)
- Extend: `lib/data/repositories/audit_plan_repository.dart`
- Create: `lib/features/audits/submit_dialog.dart`
- Extend: `lib/features/audits/audit_detail_screen.dart` (submit action)
- Create: `lib/features/profile/profile_screen.dart`
- Create: `lib/features/profile/profile_controller.dart`
- Extend: `lib/features/session/session_controller.dart` (logout)
- Test: `test/features/audits/submit_test.dart`
- Test: `test/features/profile/profile_test.dart`
- Test: `test/core/storage/user_storage_test.dart`

**Interfaces:**
- Produces:
  - `AuditPlanApi.submitAudit(String planId, {String? comment})` → `AuditPlanDetail` (refetch after transition).
  - `SubmitGuard.canSubmit(execution, pendingCount)` → `SubmitGuardResult` with `allowed`, `unanswered`, `reason`.
  - `ProfileController` with profile data and `Future<void> logout({required bool discardPending})`.
  - `ProfileController.logout` deletes only the current user's cache/outbox when `discardPending` is true, then calls `SessionController.logout()`.

- [ ] **Step 1: Write the failing submit tests**

```dart
test('submit is blocked while the outbox has pending operations', ...);
test('submit is allowed with unanswered items but shows a confirmation count', ...);
test('submit calls the transition and refreshes detail', ...);
test('a 400 requiring all answers is shown as a readable message', ...);
```

- [ ] **Step 2: Write the failing isolation tests**

```dart
test('two users have separate cache and outbox directories', ...);
test('logging out keeps the current user outbox on disk', ...);
test('logging out with discardPending removes only the current user outbox', ...);
test('a second user cannot see the first user queue', ...);
```

- [ ] **Step 3: Run to verify failure**

Run: `flutter test test/features/audits/submit_test.dart test/features/profile/profile_test.dart test/core/storage/user_storage_test.dart`
Expected: FAIL.

- [ ] **Step 4: Implement submit and profile**

Submit dialog:
- Summary: `x/y` answered, `n` photos, `m` findings.
- If pending > 0: "Sinkronkan dulu" disabled button; list pending count.
- If unanswered > 0: warning "Masih ada N item belum dijawab. Server akan menolak jika semua item wajib dijawab." with "Tetap ajukan" / "Batal".
- On success: refresh detail, show status "submitted", pop back.
- On 400: show the server message.

Profile screen:
- Avatar from `/auth/me/avatar` (Dio bytes), name, username, roles, app version, pending count, "Sinkron sekarang".
- Logout: if pending > 0, dialog "Keluar dan pertahankan data" / "Keluar dan buang data" / "Batal".
- After logout, router goes to login; per-user files remain unless discarded.

- [ ] **Step 5: Run tests and analyze**

Run:
```bash
flutter test test/features/audits/submit_test.dart test/features/profile test/core/storage
flutter analyze
```
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib test
git commit -m "feat: add submit, profile and per-user isolation"
```

---

### Task 11: Android release config, README, manual E2E

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `android/app/src/debug/AndroidManifest.xml`
- Modify: `android/app/build.gradle.kts`
- Modify: `README.md`
- Create: `docs/manual-e2e.md`

- [ ] **Step 1: Android config**

- Add `<uses-permission android:name="android.permission.INTERNET"/>` to the main manifest.
- Set `android:label="AIMS Mobile"`.
- Add `android:screenOrientation="portrait"` to the activity.
- In `debug/AndroidManifest.xml`, add `<application android:usesCleartextTraffic="true" />` so the LAN HTTP API works in debug. Do not enable cleartext in release.
- In `build.gradle.kts`, set `applicationId = "com.aims.mobile"`; keep the namespace.

- [ ] **Step 2: README**

Cover:
- What the app does and v1 scope.
- Prerequisites: Flutter 3.50+, Android device/emulator, backend running, `mine=true` deployed.
- Run: `flutter run --dart-define=API_BASE_URL=http://<LAN-IP>:4000`.
- Emulator default: `http://10.0.2.2:4000`.
- Test: `flutter test`.
- Build: `flutter build apk --release --dart-define=API_BASE_URL=https://...`.
- Storage layout and per-user isolation.
- Backend prerequisite: auditors need `ALL` or unit scope.
- Known v1 limits: no offline findings, no push, no verify/close.

- [ ] **Step 3: Manual E2E checklist**

`docs/manual-e2e.md`:
1. Login with a NIK/password that has the `AUDITOR` role.
2. List shows only assigned audits.
3. Start a scheduled audit with the published checklist.
4. Answer an item `non_comply`; add remarks.
5. Turn WiFi off; answer two more items; take a photo; verify badges show pending.
6. Kill the app; reopen offline; verify the audit opens from cache with pending answers.
7. Turn WiFi on; verify auto-sync and no duplicates on the server.
8. Raise a finding; verify the item shows the finding number.
9. Submit; verify status changes and the queue is empty.
10. Log out; log in as another auditor; verify no data from the first user appears.

- [ ] **Step 4: Run the full suite and analyze**

Run:
```bash
flutter test
flutter analyze
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:4000
```
Expected: tests pass, analyzer clean, APK builds.

- [ ] **Step 5: Commit**

```bash
git add android README.md docs
git commit -m "chore: add android release config and field test docs"
```

---

## Self-Review Notes

- Spec coverage: backend filter (Task 1), session/auth/offline identity (Task 2–3), list (Task 4), detail/start/actions (Task 5), checklist (Task 6), outbox/respond/sync (Task 7), evidence (Task 8), findings (Task 9), submit/profile/isolation (Task 10), Android/README/E2E (Task 11).
- Every Review Focus item has a test in its owning task.
- Types and names are consistent across tasks: `OutboxOperation`, `SyncOutcome`, `AuditPlanDetail`, `AuditExecution`, `AuditExecutionItem`, `FindingDraft`.
- Deliberately left to the implementer: exact widget spacing beyond the token values, icon choices within Material Symbols, test fixture contents, and the final `applicationId` confirmation before release.
