# AIMS Mobile — Report Center and Bottom Navigation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a Beranda / Laporan / Profil bottom bar, land single-module users on their module page, and make the Report tab mirror the external report catalog with parameter forms, async jobs, and PDF download.

**Architecture:** Flutter/Riverpod/Dio on the existing foundation. A pure `module_access` resolver maps role codes to the four mobile modules and report categories. The report flow adds models → Dio API → repository → providers → list screen → parameter sheet → `ReportRunController` (poll + download + open). `StatefulShellRoute.indexedStack` hosts the three tabs; module lists live in the Home branch and detail routes stay above the shell. No backend code changes; the role-permission grants are already applied in the deployed database.

**Tech Stack:** Flutter 3.50.2 / Dart 3.14.2, Material 3, flutter_riverpod 3.5, go_router 18.2, dio 5.11, path_provider, package_info_plus, intl. One new dependency: `open_filex`.

**Spec:** `docs/superpowers/specs/2026-12-12-aims-mobile-report-center-design.md`

## Global Constraints

- Android only, portrait only, minSdk 24. One new dependency: `open_filex: ^5.0.0`.
- API base `${API_BASE_URL}/api/v1`; cookie `aims_session`; no Bearer token.
- Timeouts: connect 10 s, receive 20 s, send 60 s.
- Report endpoints:
  - `GET /reports/external-endpoints`
  - `GET /reports/external-endpoints/:id/catalog`
  - `POST /reports/external-endpoints/:id/run` body `{type, params}`
  - `GET /reports/external-endpoints/:id/jobs/:jobId`
  - `GET /reports/external-endpoints/:id/jobs/:jobId/download`
- The deployed endpoint is `aims`, mode `async_job`, at `http://192.168.10.100:5007/reports`.
- Catalog categories and mobile modules:
  - `Internal Audit` = Audit Internal.
  - `5S Management` = 5S.
  - `P3 Leadership` = P3.
  - `Findings, NCR & CAPA` = CAPA.
- Role → module:
  - `SYSTEM_ADMIN` → all four.
  - `AUDIT_MANAGER`, `AUDITOR`, `AUDIT_VERIFIER` → Audit.
  - `FIVE_S_COORDINATOR`, `FIVE_S_ASSESSOR` → 5S.
  - `P3_COORDINATOR`, `P3_ASSESSOR`, `P3_VERIFIER`, `P3_LEADER` → P3.
  - `CAPA_VERIFIER`, `FINDING_OWNER` → CAPA.
  - `EXECUTIVE_VIEWER` alone adds no category.
- Module read guards: Audit `audit_plans:read`; 5S any of `five_s_schedules:read`,
  `five_s_assessments:read`; P3 any of `p3_schedules:read`, `p3_assessments:read`; CAPA
  `corrective_actions:read`.
- Report tab requires `reports:read`. Applied in the deployed DB for the module roles;
  `audit_programs:read` applied for `AUDITOR`/`AUDIT_VERIFIER`. Do not re-grant in code.
- Parameter defaults: `status=completed`; `period_start=Jan 1` and `period_end=Dec 31` of the
  current year; `organization_unit_id` must be chosen; `audit_program_id` must be chosen when
  required.
- Report jobs are online-only. No offline cache, no outbox, no scheduled reports.
- PDF opens with the system viewer; if no viewer exists, show the saved path.
- UI copy Bahasa Indonesia. Bottom labels: `Beranda`, `Laporan`, `Profil`.
- Demo user: `demo_ia_report` / `Demo3230!` (audit manager; report category Internal Audit
  only). Admin: `admin` / `Nokia3230` (four categories).
- Run tests/builds with `TEMP=D:/tmp TMP=D:/tmp`; release builds with
  `GRADLE_USER_HOME=D:/gradle-home`.
- Do not change existing CAPA/5S/P3/audit flows except removing the profile icons and wiring
  the router/home landing.
- Version for this release: `1.0.0+4`.
- Backend source of truth: `Z:/aims/aims` + live server. Do not use `D:/Projects/panen/aims`.

## Review Focus

1. **A role without `reports:read` opens Laporan.** It must show a clear no-access message
   with a retry-free state, not a crash or an endless spinner. Test in Task 6.
2. **An audit-only user sees categories outside Audit.** The catalog contains all 253 reports;
   only the category mapped to the user's modules may render. Test in Task 6.
3. **The report server is down (503).** The screen must show the backend message and a
   `Coba lagi` action, not a blank list. Test in Task 6.
4. **Run is pressed without an organization unit.** Validation must block the request; never
   send a null/empty unit. Test in Task 7.
5. **A job fails or times out.** The sheet must stay usable, show the message, and never open
   an empty/partial PDF. Test in Task 5 and Task 7.

---

### Task 1: Module access resolver

**Files:**
- Create: `lib/features/home/module_access.dart`
- Modify: `test/support/fixtures.dart`
- Modify: `test/support/fakes.dart`
- Test: `test/features/home/module_access_test.dart`

**Interfaces:**
- Produces: `enum MobileModule { audit, fiveS, p3, capa }`.
- Produces: `extension MobileModuleInfo` with `String label`, `String route`,
  `String reportCategory`.
- Produces: `List<MobileModule> mobileModulesFor(UserProfile profile)`.
- Produces: `String? homeLandingLocation(List<MobileModule> modules)` — the single module's
  route, or null.
- Produces: `bool canReadReports(UserProfile profile)`.
- Produces: `accessibleModulesProvider` (`Provider<List<MobileModule>>`) and
  `canReadReportsProvider` (`Provider<bool>`).
- Adds `systemAdminProfileFixture` (`roles: ['SYSTEM_ADMIN']`, permissions empty).
- `FakeSessionController` gains `FakeSessionController({SessionState? session})`.

- [ ] **Step 1: Write the failing resolver tests**

`test/features/home/module_access_test.dart`:

```dart
import 'package:aims_mobile/data/models/user_profile.dart';
import 'package:aims_mobile/features/home/module_access.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

UserProfile profileWith({
  required List<String> roles,
  required List<String> permissions,
}) => UserProfile(
  id: 'u1', username: 'u1', fullname: 'U', email: null, phone: null,
  division: null, company: null, avatarUrl: null, signatureUrl: null,
  roles: roles, permissions: permissions, scopeKind: 'all',
);

void main() {
  test('audit roles map to audit only', () {
    expect(
      mobileModulesFor(profileWith(
        roles: ['AUDITOR'],
        permissions: ['audit_plans:read', 'corrective_actions:read'],
      )),
      [MobileModule.audit],
    );
  });

  test('system admin gets all four', () {
    expect(mobileModulesFor(systemAdminProfileFixture), MobileModule.values);
  });

  test('a role without its read permission is hidden', () {
    expect(
      mobileModulesFor(profileWith(
        roles: ['FIVE_S_ASSESSOR'],
        permissions: ['audit_plans:read'],
      )),
      isEmpty,
    );
  });

  test('union order is audit, 5S, P3, CAPA', () {
    expect(
      mobileModulesFor(profileWith(
        roles: ['P3_ASSESSOR', 'AUDITOR', 'CAPA_VERIFIER', 'FIVE_S_ASSESSOR'],
        permissions: [
          'audit_plans:read', 'five_s_schedules:read',
          'p3_schedules:read', 'corrective_actions:read',
        ],
      )),
      [MobileModule.audit, MobileModule.fiveS, MobileModule.p3, MobileModule.capa],
    );
  });

  test('EXECUTIVE_VIEWER alone has no mobile module', () {
    expect(
      mobileModulesFor(profileWith(
        roles: ['EXECUTIVE_VIEWER'],
        permissions: ['reports:read'],
      )),
      isEmpty,
    );
  });

  test('home lands on the single module route', () {
    expect(homeLandingLocation([MobileModule.audit]), '/audits');
    expect(homeLandingLocation(MobileModule.values), isNull);
    expect(homeLandingLocation(const []), isNull);
  });

  test('reports need reports:read', () {
    expect(canReadReports(profileWith(roles: [], permissions: ['reports:read'])), isTrue);
    expect(canReadReports(profileWith(roles: ['AUDITOR'], permissions: ['audit_plans:read'])), isFalse);
  });
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/home/module_access_test.dart`
Expected: FAIL — `module_access.dart` not found.

- [ ] **Step 3: Implement the resolver**

`lib/features/home/module_access.dart`:

```dart
enum MobileModule { audit, fiveS, p3, capa }

extension MobileModuleInfo on MobileModule {
  String get label => switch (this) {
    MobileModule.audit => 'Audit Internal',
    MobileModule.fiveS => '5S',
    MobileModule.p3 => 'P3',
    MobileModule.capa => 'CAPA',
  };

  String get route => switch (this) {
    MobileModule.audit => '/audits',
    MobileModule.fiveS => '/five-s',
    MobileModule.p3 => '/p3',
    MobileModule.capa => '/capa',
  };

  String get reportCategory => switch (this) {
    MobileModule.audit => 'Internal Audit',
    MobileModule.fiveS => '5S Management',
    MobileModule.p3 => 'P3 Leadership',
    MobileModule.capa => 'Findings, NCR & CAPA',
  };
}
```

`mobileModulesFor` returns all values for `SYSTEM_ADMIN`. Otherwise it walks
`MobileModule.values` in order and includes a module when any role in `roles` matches and any
read permission matches. `accessibleModulesProvider` watches the session and returns `const []`
unless authenticated. `canReadReportsProvider` does the same for `reports:read`.
`homeLandingLocation` returns `modules.single.route` when the length is 1.

- [ ] **Step 4: Add fixtures and the fake session constructor**

`test/support/fixtures.dart`:

```dart
final systemAdminProfileFixture = UserProfile(
  id: 'admin-1', username: 'admin', fullname: 'System Administrator',
  email: null, phone: null, division: null, company: null,
  avatarUrl: null, signatureUrl: null,
  roles: const ['SYSTEM_ADMIN'], permissions: const [], scopeKind: 'all',
);
```

`test/support/fakes.dart`:

```dart
class FakeSessionController extends SessionController {
  FakeSessionController({this.session});
  final SessionState? session;
  @override
  SessionState build() => session ?? SessionAuthenticated(profile: profileFixture);
}
```

- [ ] **Step 5: Run the tests to verify they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/home/module_access_test.dart`
Expected: PASS (7 tests).

- [ ] **Step 6: Commit**

```bash
git add lib/features/home/module_access.dart test/support test/features/home/module_access_test.dart
git commit -m "feat: add mobile module access resolver"
```

---

### Task 2: Report catalog models

**Files:**
- Create: `lib/data/models/report_center.dart`
- Modify: `test/support/fixtures.dart`
- Test: `test/data/models/report_center_test.dart`

**Interfaces:**
- Produces: `ReportEndpoint {String id, name, systemCode, mode}`.
- Produces: `ReportCatalogItem {String endpointId, type, title; String? category; List<ReportParam> params}`
  — `fromJson(json, {String endpointId = ''})` so the API attaches the owning endpoint.
- Produces: `ReportParam {String name; String? label; String? kind; bool required; List<ReportParamOption> options}`.
- Produces: `ReportParamOption {String value, label}`.
- Produces: `ReportJob {String id, type, status; int? progress; String? fileName; int? sizeBytes}` with
  `bool get isDone`, `bool get isFailed`.
- Produces fixtures: `reportEndpointFixture({String id = 'e1'})`, `reportCatalogItemFixture({String
  endpointId = 'e1', String type, String title, String category, List<ReportParam> params})`,
  `reportJobFixture({String status, int progress, String? fileName})`.

- [ ] **Step 1: Write the failing model test**

`test/data/models/report_center_test.dart`:

```dart
import 'package:aims_mobile/data/models/report_center.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses an endpoint', () {
    final endpoint = ReportEndpoint.fromJson({
      'id': 'e1', 'name': 'aims', 'endpoint_mode': 'async_job',
      'system_code': 'aims', 'base_url': 'http://host/reports',
    });
    expect(endpoint.name, 'aims');
    expect(endpoint.mode, 'async_job');
  });

  test('parses a catalog item with params and its endpoint', () {
    final item = ReportCatalogItem.fromJson({
      'type': 'audit-closure', 'title': 'Audit Closure', 'category': 'Internal Audit',
      'params': [
        {'name': 'organization_unit_id', 'required': true, 'options': <Map>[]},
      ],
    }, endpointId: 'e1');
    expect(item.endpointId, 'e1');
    expect(item.title, 'Audit Closure');
    expect(item.category, 'Internal Audit');
    expect(item.params.single.name, 'organization_unit_id');
    expect(item.params.single.required, isTrue);
  });

  test('parses run and status job payloads', () {
    final run = ReportJob.fromJson({'job_id': 'j1', 'status': 'pending'});
    expect(run.id, 'j1');
    final done = ReportJob.fromJson({
      'id': 'j1', 'type': 'audit-closure', 'status': 'completed', 'progress': 100,
      'result': {'fileName': 'out.pdf', 'size': 2600},
    });
    expect(done.isDone, isTrue);
    expect(done.fileName, 'out.pdf');
    expect(done.sizeBytes, 2600);
    expect(reportJobFixture(status: 'failed').isFailed, isTrue);
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/models/report_center_test.dart`
Expected: FAIL — `report_center.dart` not found.

- [ ] **Step 3: Implement the models**

`fromJson` reads snake_case (`system_code`, `endpoint_mode`) and the job payload handles both
`id` and `job_id`, plus `result.fileName`/`result.size`. `isDone` is
`status == 'completed' || status == 'succeeded'`; `isFailed` is `status == 'failed' ||
status == 'error'`.

- [ ] **Step 4: Add fixtures and run the test**

Add the three fixtures to `test/support/fixtures.dart`. Run the test; expect PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/models/report_center.dart test/support/fixtures.dart test/data/models/report_center_test.dart
git commit -m "feat: add report catalog models"
```

---

### Task 3: Report API, repository, and providers

**Files:**
- Create: `lib/data/api/report_center_api.dart`
- Create: `lib/data/repositories/report_center_repository.dart`
- Modify: `lib/app/data_providers.dart`
- Modify: `test/support/fakes.dart`
- Test: `test/data/repositories/report_center_repository_test.dart`

**Interfaces:**
- Produces: `ReportCenterApi`:
  - `Future<List<ReportEndpoint>> endpoints()`
  - `Future<List<ReportCatalogItem>> catalog(String endpointId)`
  - `Future<ReportJob> run(String endpointId, String type, Map<String, dynamic> params)`
  - `Future<ReportJob> job(String endpointId, String jobId)`
  - `Future<Uint8List> download(String endpointId, String jobId)`
- Produces: `ReportCenterRepository` with `catalog()` (fetch endpoints, then every catalog,
  de-duplicate by `category|type`), `run`, `job`, `download` (all via `mapDioFailure`).
- Produces providers: `reportCenterApiProvider`, `reportCenterRepositoryProvider`.
- Produces `FakeReportCenterApi` in `test/support/fakes.dart` with fields:
  `endpointsResult`, `endpointsError`, `catalogs`, `catalogError`, `runResult`, `runError`,
  `jobResults` (consumed in order), `jobError`, `downloadResult`, `downloadError`,
  `runCalls`, `jobCalls`, `downloadCalls`, `lastType`, `lastParams`.

- [ ] **Step 1: Write the failing repository test**

```dart
test('merges endpoint catalogs and de-duplicates category+type', () async {
  final api = FakeReportCenterApi()
    ..endpointsResult = [
      reportEndpointFixture(id: 'e1'),
      reportEndpointFixture(id: 'e2'),
    ]
    ..catalogs = {
      'e1': [reportCatalogItemFixture(endpointId: 'e1', type: 'audit-closure')],
      'e2': [
        reportCatalogItemFixture(endpointId: 'e2', type: 'audit-closure'),
        reportCatalogItemFixture(endpointId: 'e2', type: 'execution'),
      ],
    };
  final repository = ReportCenterRepository(api);
  final catalog = await repository.catalog();
  expect(catalog.map((item) => item.type), ['audit-closure', 'execution']);
});

test('maps endpoint failures', () async {
  final api = FakeReportCenterApi()
    ..endpointsError = const AppFailure(message: 'Server laporan tidak dapat dihubungi.');
  final repository = ReportCenterRepository(api);
  await expectLater(repository.catalog(), throwsA(isA<AppFailure>()));
});

test('downloads bytes with the report endpoint', () async {
  final api = FakeReportCenterApi();
  final repository = ReportCenterRepository(api);
  expect(await repository.download('e1', 'j1'), [1, 2, 3]);
  expect(api.downloadCalls, 1);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/data/repositories/report_center_repository_test.dart`
Expected: FAIL — `report_center_api.dart` not found.

- [ ] **Step 3: Implement the API and repository**

`HttpReportCenterApi` uses the existing `ApiClient` Dio and the five paths above. The run body
is `{'type': type, 'params': params}`. `catalog(endpointId)` parses each row with
`ReportCatalogItem.fromJson(row, endpointId: endpointId)`. The catalog dedupe key is
`'${item.category}|${item.type}'`. The repository's `catalog()` returns endpoints in order and
catalog items in catalog order, keeping the first item when two endpoints expose the same
category+type.

- [ ] **Step 4: Add providers**

In `lib/app/data_providers.dart`:

```dart
final reportCenterApiProvider = Provider<ReportCenterApi>(
  (ref) => HttpReportCenterApi(ref.watch(apiClientProvider).dio),
);

final reportCenterRepositoryProvider = Provider<ReportCenterRepository>(
  (ref) => ReportCenterRepository(ref.watch(reportCenterApiProvider)),
);
```

- [ ] **Step 5: Add `FakeReportCenterApi` and run the test**

The fake returns `runResult ?? ReportJob(id: 'j1', type: type, status: 'pending')`; `job`
pops the first `jobResults` entry; `download` returns `downloadResult` (default `[1,2,3]`).
Run the test; expect PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/data/api/report_center_api.dart lib/data/repositories/report_center_repository.dart lib/app/data_providers.dart test/support/fakes.dart test/data/repositories/report_center_repository_test.dart
git commit -m "feat: add report center API and repository"
```

---

### Task 4: Parameter inference and audit-program lookup

**Files:**
- Create: `lib/features/reports/report_fields.dart`
- Modify: `lib/data/api/lookup_api.dart`
- Modify: `lib/data/repositories/lookup_repository.dart`
- Modify: `lib/app/data_providers.dart`
- Modify: `test/support/fakes.dart`
- Test: `test/features/reports/report_fields_test.dart`
- Test: `test/data/repositories/lookup_repository_test.dart`

**Interfaces:**
- Produces: `enum ReportFieldKind { organizationUnit, date, status, auditProgram, text }`.
- Produces: `ReportField {String name; ReportFieldKind kind; bool required}`.
- Produces: `List<ReportField> reportFieldsFor(ReportCatalogItem item)`.
- Produces: `Map<String, String?> defaultReportValues(List<ReportField> fields, {required DateTime now})`.
- Produces: `String? validateReportValues(List<ReportField> fields, Map<String, String?> values)`
  — returns the first message or null.
- Produces: `Map<String, dynamic> reportPayload(Map<String, String?> values)`.
- Produces: `const reportStatusOptions = ['completed','closed','submitted','in_progress','draft','approved','cancelled','inactive']`.
- Adds `LookupApi.auditPrograms()`, `LookupRepository.auditPrograms()`, and
  `auditProgramsProvider` (`FutureProvider<Map<String, String>>`).
- Adds `FakeLookupApi` with `organizationUnitsResult`, `usersResult`, `auditProgramsResult`,
  and `auditProgramCalls`.

- [ ] **Step 1: Write the failing field tests**

```dart
test('maps the five live parameter families', () {
  final item = reportCatalogItemFixture(params: const [
    ReportParam(name: 'organization_unit_id', label: null, kind: null, required: true, options: []),
    ReportParam(name: 'period_start', label: null, kind: null, required: true, options: []),
    ReportParam(name: 'period_end', label: null, kind: null, required: true, options: []),
    ReportParam(name: 'status', label: null, kind: null, required: true, options: []),
    ReportParam(name: 'audit_program_id', label: null, kind: null, required: true, options: []),
  ]);
  expect(reportFieldsFor(item).map((f) => f.kind), [
    ReportFieldKind.organizationUnit, ReportFieldKind.date, ReportFieldKind.date,
    ReportFieldKind.status, ReportFieldKind.auditProgram,
  ]);
});

test('defaults status and the current year', () {
  final values = defaultReportValues(
    const [
      ReportField(name: 'period_start', kind: ReportFieldKind.date, required: true),
      ReportField(name: 'period_end', kind: ReportFieldKind.date, required: true),
      ReportField(name: 'status', kind: ReportFieldKind.status, required: true),
    ],
    now: DateTime.utc(2026, 12, 12),
  );
  expect(values, {'period_start': '2026-01-01', 'period_end': '2026-12-31', 'status': 'completed'});
});

test('required unit blocks validation', () {
  final fields = [
    const ReportField(name: 'organization_unit_id', kind: ReportFieldKind.organizationUnit, required: true),
  ];
  expect(validateReportValues(fields, {}), 'Unit organisasi wajib dipilih.');
  expect(validateReportValues(fields, {'organization_unit_id': 'u1'}), isNull);
});

test('payload sends the selected values verbatim', () {
  expect(reportPayload({'organization_unit_id': 'u1', 'status': 'completed'}),
      {'organization_unit_id': 'u1', 'status': 'completed'});
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/reports/report_fields_test.dart`
Expected: FAIL — `report_fields.dart` not found.

- [ ] **Step 3: Implement `report_fields.dart`**

Name mapping: `organization_unit_id` → organizationUnit; `period_start`/`period_end` → date;
`status` → status; `audit_program_id` → auditProgram; anything else → text. Defaults: dates use
`yyyy-MM-dd` (Jan 1 / Dec 31 of `now`), status is `completed`. Validation copy:
`Unit organisasi wajib dipilih.`, `Periode mulai wajib diisi.`, `Periode akhir wajib diisi.`,
`Status wajib dipilih.`, `Program audit wajib dipilih.`, `${name} wajib diisi.` for text.

- [ ] **Step 4: Write the failing lookup test**

```dart
test('loads and caches audit programs', () async {
  final api = FakeLookupApi()..auditProgramsResult = {'p1': 'Program Audit 2026'};
  final repository = LookupRepository(api);
  expect(await repository.auditPrograms(), {'p1': 'Program Audit 2026'});
  expect(await repository.auditPrograms(), {'p1': 'Program Audit 2026'});
  expect(api.auditProgramCalls, 1);
});
```

- [ ] **Step 5: Implement the lookup and provider**

`HttpLookupApi.auditPrograms` calls `GET /audit-programs` with `page_size: 500` and maps
`id → name`. `LookupRepository.auditPrograms` caches like `organizationUnits`.
`auditProgramsProvider` mirrors `organizationUnitsProvider`.

- [ ] **Step 6: Run the tests to verify they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/reports/report_fields_test.dart test/data/repositories/lookup_repository_test.dart`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add lib/features/reports/report_fields.dart lib/data/api/lookup_api.dart lib/data/repositories/lookup_repository.dart lib/app/data_providers.dart test/support/fakes.dart test/features/reports/report_fields_test.dart test/data/repositories/lookup_repository_test.dart
git commit -m "feat: add report parameters and audit program lookup"
```

---

### Task 5: Report run controller and PDF file

**Files:**
- Create: `lib/features/reports/report_run_controller.dart`
- Modify: `pubspec.yaml` (`open_filex: ^5.0.0`)
- Test: `test/features/reports/report_run_controller_test.dart`

**Interfaces:**
- Produces: `ReportRunState {bool running; double? progress; String? error; String? filePath; ReportJob? job}`.
- Produces: `ReportRunConfig {Duration pollInterval; Duration timeout; Future<void> Function(String path) openFile; Future<Directory> Function() temporaryDirectory}`.
- Produces: `reportRunConfigProvider` (`Provider<ReportRunConfig>`), default 2 s poll, 120 s
  timeout, `OpenFilex.open` and `getTemporaryDirectory`.
- Produces: `ReportRunController extends Notifier<ReportRunState>` with
  `Future<void> run(String endpointId, String type, Map<String, dynamic> params)`.
- Produces: `reportRunControllerProvider` (`NotifierProvider.family<ReportRunController,
  ReportRunState, String>`).

- [ ] **Step 1: Add the dependency**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter pub add open_filex` → expect `open_filex: ^5.0.0` in
`pubspec.yaml`.

- [ ] **Step 2: Write the failing controller tests**

```dart
test('runs, polls, downloads, and opens the PDF', () async {
  final dir = await Directory.systemTemp.createTemp('aims-report-run');
  addTearDown(() => dir.delete(recursive: true));
  final opened = <String>[];
  final api = FakeReportCenterApi()
    ..runResult = reportJobFixture(status: 'pending')
    ..jobResults = [
      reportJobFixture(status: 'processing', progress: 50),
      reportJobFixture(status: 'completed', fileName: 'out.pdf'),
    ];
  final container = ProviderContainer(overrides: [
    reportCenterRepositoryProvider.overrideWithValue(ReportCenterRepository(api)),
    reportRunConfigProvider.overrideWithValue(ReportRunConfig(
      pollInterval: const Duration(milliseconds: 1),
      timeout: const Duration(milliseconds: 100),
      openFile: (path) async => opened.add(path),
      temporaryDirectory: () async => dir,
    )),
  ]);
  addTearDown(container.dispose);

  await container.read(reportRunControllerProvider('audit-closure').notifier)
      .run('e1', 'audit-closure', {'status': 'completed'});

  final state = container.read(reportRunControllerProvider('audit-closure'));
  expect(state.error, isNull);
  expect(opened, hasLength(1));
  expect(File(opened.single).existsSync(), isTrue);
});

test('a failed job sets an error and opens nothing', () async {
  final opened = <String>[];
  final api = FakeReportCenterApi()
    ..runResult = reportJobFixture(status: 'pending')
    ..jobResults = [reportJobFixture(status: 'failed')];
  final container = ProviderContainer(overrides: [...]); // same config with open capture
  await container.read(reportRunControllerProvider('x').notifier)
      .run('e1', 'x', {});
  final state = container.read(reportRunControllerProvider('x'));
  expect(state.error, isNotNull);
  expect(opened, isEmpty);
});

test('a timeout sets an error and opens nothing', () async {
  final api = FakeReportCenterApi()
    ..runResult = reportJobFixture(status: 'processing')
    ..jobResults = [for (var i = 0; i < 50; i++) reportJobFixture(status: 'processing')];
  // config with 1 ms poll and 5 ms timeout
  ...
  expect(state.error, 'Laporan terlalu lama dibuat.');
  expect(opened, isEmpty);
});

test('an open failure keeps the saved path', () async {
  final api = FakeReportCenterApi()
    ..runResult = reportJobFixture(status: 'pending')
    ..jobResults = [reportJobFixture(status: 'completed')];
  // config openFile throws Exception('no viewer')
  await container.read(reportRunControllerProvider('x').notifier).run('e1', 'x', {});
  final state = container.read(reportRunControllerProvider('x'));
  expect(state.filePath, isNotNull);
  expect(state.error, contains(state.filePath!));
  expect(File(state.filePath!).existsSync(), isTrue);
});
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/reports/report_run_controller_test.dart`
Expected: FAIL — file not found.

- [ ] **Step 4: Implement the controller**

`run` sets `running: true`, calls `repository.run`, then checks the job status in a loop:
`isDone` → break; `isFailed` → `AppFailure('Laporan gagal dibuat.')`; after
`timeout ~/ pollInterval` attempts → `AppFailure('Laporan terlalu lama dibuat.')`; otherwise
delay and poll `repository.job`, updating `progress = job.progress / 100`. On success:
`download`, write to `<temp>/reports/<job.fileName ?? '$type-${job.id}.pdf'>` (create the
directory), then try `openFile`. If the open throws, keep `filePath` and set `error =
'PDF tersimpan di $path'`; the sheet shows the path. Catch `AppFailure` and generic errors
into `state.error`; never rethrow to the sheet.

- [ ] **Step 5: Run the tests to verify they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/reports/report_run_controller_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/features/reports/report_run_controller.dart test/features/reports/report_run_controller_test.dart
git commit -m "feat: add report job runner and PDF open"
```

---

### Task 6: Report list screen

**Files:**
- Create: `lib/features/reports/report_providers.dart`
- Create: `lib/features/reports/report_screen.dart`
- Test: `test/features/reports/report_screen_test.dart`

**Interfaces:**
- Produces: `reportCatalogProvider` (`FutureProvider<List<ReportCatalogItem>>`).
- Produces: `List<ReportCatalogItem> reportsForModules(List<MobileModule> modules,
  List<ReportCatalogItem> catalog)`.
- Produces: `ReportScreen` (`ConsumerWidget`).

- [ ] **Step 1: Write the failing screen tests**

```dart
final catalog = [
  reportCatalogItemFixture(type: 'audit-closure', title: 'Audit Closure', category: 'Internal Audit'),
  reportCatalogItemFixture(type: 'five-s-assessment', title: '5S Assessment', category: '5S Management'),
  reportCatalogItemFixture(type: 'assessment', title: 'P3 Assessment', category: 'P3 Leadership'),
  reportCatalogItemFixture(type: 'capa-monitoring', title: 'CAPA Monitoring', category: 'Findings, NCR & CAPA'),
];

testWidgets('admin sees the four mobile categories', (tester) async {
  await tester.pumpWidget(ProviderScope(overrides: [
    accessibleModulesProvider.overrideWithValue(MobileModule.values),
    canReadReportsProvider.overrideWithValue(true),
    reportCatalogProvider.overrideWith((ref) async => catalog),
  ], child: const MaterialApp(home: ReportScreen())));
  await tester.pumpAndSettle();
  expect(find.text('Internal Audit'), findsOneWidget);
  expect(find.text('5S Management'), findsOneWidget);
  expect(find.text('P3 Leadership'), findsOneWidget);
  expect(find.text('Findings, NCR & CAPA'), findsOneWidget);
});

testWidgets('an audit-only user sees only Internal Audit', (tester) async {
  // override modules with [MobileModule.audit]
  await tester.pumpAndSettle();
  expect(find.text('Audit Closure'), findsOneWidget);
  expect(find.text('5S Assessment'), findsNothing);
  expect(find.text('5S Management'), findsNothing);
});

testWidgets('no reports:read shows the no-access state', (tester) async {
  // canReadReportsProvider false
  expect(find.text('Akun Anda belum memiliki akses laporan.'), findsOneWidget);
});

testWidgets('a catalog failure shows the message and retry', (tester) async {
  // reportCatalogProvider throws AppFailure('Server laporan tidak dapat dihubungi.')
  expect(find.text('Server laporan tidak dapat dihubungi.'), findsOneWidget);
  expect(find.text('Coba lagi'), findsOneWidget);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/reports/report_screen_test.dart`
Expected: FAIL — `report_screen.dart` not found.

- [ ] **Step 3: Implement the screen**

`ReportScreen` watches the three providers. No access → centered message. Error → message card
with `Coba lagi` (invalidate `reportCatalogProvider`). Empty/filtered-empty → `Belum ada
laporan untuk modul ini.`. One module → the filtered report list with the category as a
subtitle. Multiple modules → `DefaultTabController` with `TabBar(isScrollable: true)` and a
list per category. Rows show title + type code and a chevron; tapping calls
`showReportRunSheet(context, endpointId: item.endpointId, report: item)` (Task 7). Add
`RefreshIndicator` around each list; its `onRefresh` invalidates the catalog and waits for the
new future.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/reports/report_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/reports/report_providers.dart lib/features/reports/report_screen.dart test/features/reports/report_screen_test.dart
git commit -m "feat: add report catalog screen"
```

---

### Task 7: Report parameter sheet

**Files:**
- Create: `lib/features/reports/widgets/report_run_sheet.dart`
- Modify: `lib/features/reports/report_screen.dart` (row onTap)
- Test: `test/features/reports/report_run_sheet_test.dart`

**Interfaces:**
- Produces: `Future<void> showReportRunSheet(BuildContext context, {required String endpointId,
  required ReportCatalogItem report})`.
- Consumes: `reportRunControllerProvider`, `organizationUnitsProvider`, `auditProgramsProvider`,
  `reportFieldsFor`, `defaultReportValues`, `validateReportValues`, `reportPayload`.

- [ ] **Step 1: Write the failing sheet tests**

```dart
testWidgets('defaults status and runs the report', (tester) async {
  final opened = <String>[];
  final api = FakeReportCenterApi()
    ..runResult = reportJobFixture(status: 'pending')
    ..jobResults = [reportJobFixture(status: 'completed')];
  // overrides: reportCenterRepositoryProvider + reportRunConfigProvider + organizationUnitsProvider
  await tester.pumpWidget(/* MaterialApp with a button that opens the sheet for
    reportCatalogItemFixture(type: 'mst-11', params: [status]) */);
  await tester.tap(find.text('Buka laporan'));
  await tester.pumpAndSettle();
  expect(find.text('completed'), findsOneWidget);
  await tester.tap(find.text('Jalankan'));
  await tester.pumpAndSettle();
  expect(api.runCalls, 1);
  expect(api.lastParams, {'status': 'completed'});
  expect(find.text('PDF berhasil dibuat.'), findsOneWidget);
});

testWidgets('a missing organization unit blocks Run', (tester) async {
  // report with organization_unit_id
  await tester.tap(find.text('Jalankan'));
  await tester.pump();
  expect(find.text('Unit organisasi wajib dipilih.'), findsOneWidget);
  expect(api.runCalls, 0);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/reports/report_run_sheet_test.dart`
Expected: FAIL — file not found.

- [ ] **Step 3: Implement the sheet**

`ConsumerStatefulWidget` in a `showModalBottomSheet(isScrollControlled: true)`. Fields per
`reportFieldsFor`: org unit and program are read-only text fields that open a searchable
picker sheet; dates use `showDatePicker`; status is a dropdown with `reportStatusOptions`;
text uses `TextField`. Defaults from `defaultReportValues`. Run validates; if valid, calls
`ref.read(reportRunControllerProvider(report.type).notifier).run(endpointId, report.type,
reportPayload(values))`. UI copy: title = report title; labels `Unit organisasi`,
`Program audit`, `Periode mulai`, `Periode akhir`, `Status`; button `Jalankan`; running text
`Membuat laporan…`; success `PDF berhasil dibuat.` with `Buka PDF`; program permission error
`Tidak berhak melihat program audit.`. Wire the report screen row's onTap to call
`showReportRunSheet(context, endpointId: item.endpointId, report: item)`.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/reports/report_run_sheet_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/reports/widgets/report_run_sheet.dart lib/features/reports/report_screen.dart test/features/reports/report_run_sheet_test.dart
git commit -m "feat: add report parameters and run sheet"
```

---

### Task 8: Bottom bar, router shell, and home landing

**Files:**
- Create: `lib/app/app_shell.dart`
- Modify: `lib/app/router.dart`
- Modify: `lib/features/home/home_screen.dart`
- Modify: `lib/features/audits/audit_list_screen.dart`
- Modify: `lib/features/five_s/five_s_list_screen.dart`
- Modify: `lib/features/p3/p3_list_screen.dart`
- Modify: `lib/features/capa/capa_list_screen.dart`
- Modify: `test/features/home/home_screen_test.dart`
- Test: `test/app/app_shell_test.dart`

**Interfaces:**
- Produces: `AppShell {StatefulNavigationShell shell}` with a `NavigationBar`.
- Router: `StatefulShellRoute.indexedStack` with branches Home (`/home`, `/audits`,
  `/five-s`, `/p3`, `/capa`), Laporan (`/reports`), Profil (`/profile`).
- `/home` redirects via `homeLandingLocation(ref.read(accessibleModulesProvider))`.
- Existing detail routes stay root-level.
- Home cards filtered by `accessibleModulesProvider`; profile icons removed from Home and the
  four module list app bars.

- [ ] **Step 1: Write the failing home tests**

Update `test/features/home/home_screen_test.dart`:

```dart
testWidgets('admin sees the four modules', (tester) async {
  // session override with systemAdminProfileFixture
  expect(find.text('Audit Internal'), findsOneWidget);
  expect(find.text('5S'), findsOneWidget);
  expect(find.text('P3'), findsOneWidget);
  expect(find.text('CAPA'), findsOneWidget);
});

testWidgets('an audit-only user sees only Audit', (tester) async {
  // default FakeSessionController (profileFixture)
  expect(find.text('Audit Internal'), findsOneWidget);
  expect(find.text('5S'), findsNothing);
  expect(find.text('P3'), findsNothing);
  expect(find.text('CAPA'), findsNothing);
});

testWidgets('no module shows the empty state', (tester) async {
  // EXECUTIVE_VIEWER profile
  expect(find.text('Tidak ada modul untuk peran Anda.'), findsOneWidget);
});
```

- [ ] **Step 2: Write the failing shell test**

```dart
testWidgets('switches branches and preserves state', (tester) async {
  final router = GoRouter(initialLocation: '/home', routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const TextField())]),
        StatefulShellBranch(routes: [GoRoute(path: '/reports', builder: (_, _) => const Text('laporan'))]),
        StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, _) => const Text('profil'))]),
      ],
    ),
  ]);
  // pump MaterialApp.router; enter 'x' in the TextField; tap 'Laporan'; tap 'Beranda';
  // expect find.text('x') still visible.
});
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/home/home_screen_test.dart test/app/app_shell_test.dart`
Expected: FAIL — `AppShell` and the filtered home are missing.

- [ ] **Step 4: Implement the shell and router**

`AppShell` builds `Scaffold(body: shell, bottomNavigationBar: NavigationBar(...))` with
destinations Beranda (`Icons.home_outlined`/`Icons.home`), Laporan
(`Icons.bar_chart_outlined`/`Icons.bar_chart`), Profil (`Icons.person_outline`/`Icons.person`).
`onDestinationSelected` calls `shell.goBranch(index, initialLocation: index ==
shell.currentIndex)`. Restructure the router as described; keep `/splash`, `/login`, and all
detail routes root-level. Add `redirect` on `/home`. Remove the top-level module/profile
routes that moved into branches.

- [ ] **Step 5: Implement the home filtering and remove profile icons**

Build a `const _modules` list of `(module, title, description, icon)` and filter by
`accessibleModulesProvider`. If empty, render `Tidak ada modul untuk peran Anda.`. Remove the
`IconButton` with tooltip `Profil` from `HomeScreen`, `AuditListScreen`, `FiveSListScreen`,
`P3ListScreen`, and `CapaListScreen`.

- [ ] **Step 6: Run the tests to verify they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/home/home_screen_test.dart test/app/app_shell_test.dart`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add lib/app/app_shell.dart lib/app/router.dart lib/features/home/home_screen.dart lib/features/audits/audit_list_screen.dart lib/features/five_s/five_s_list_screen.dart lib/features/p3/p3_list_screen.dart lib/features/capa/capa_list_screen.dart test/features/home/home_screen_test.dart test/app/app_shell_test.dart
git commit -m "feat: add bottom navigation and module landing"
```

---

### Task 9: Device E2E, docs, release build

**Files:**
- Modify: `README.md`
- Modify: `pubspec.yaml` (`version: 1.0.0+4`)
- Test: manual device E2E

- [ ] **Step 1: Update the README**

Add the bottom bar, report tab behavior, `open_filex`, the role-permission prerequisite, and
the demo user credentials. Keep the existing module docs.

- [ ] **Step 2: Bump the version**

Change `version: 1.0.0+3` → `version: 1.0.0+4`.

- [ ] **Step 3: Run the full suite and analyze**

Run:
```bash
TEMP=D:/tmp TMP=D:/tmp flutter analyze
TEMP=D:/tmp TMP=D:/tmp flutter test
```
Expected: analyze clean; all tests pass (246 existing + the new report/module tests).

- [ ] **Step 4: Build and install the signed APK**

Run:
```bash
GRADLE_USER_HOME=D:/gradle-home TEMP=D:/tmp TMP=D:/tmp bash tool/build_release.sh
D:/platform-tools/adb.exe -s c320a869 install -r build/app/outputs/flutter-apk/aims-mobile-1.0.0+4.apk
```
Expected: versioned APK built; install succeeds over the existing signed app (no uninstall).

- [ ] **Step 5: Run the device E2E**

1. Login `demo_ia_report` / `Demo3230!`.
2. Home shows `Audit Saya` directly (no hub) and the bottom bar with Beranda/Laporan/Profil.
3. Tap Laporan: the Internal Audit category with 26 reports; no 5S/P3/CAPA categories.
4. Open `Audit Closure`, choose organization unit `Internal Audit`, Run, wait for completion,
   download/open the PDF; verify the file opens or the saved path is shown.
5. Logout and login `admin`/`Nokia3230`: Home is the 4-module hub; Laporan shows the four
   categories; each category lists its reports.
6. Verify the audit-only user can still use the Audit module and the bottom bar switches tabs
   without losing list state.

- [ ] **Step 6: Commit and push**

```bash
git add README.md pubspec.yaml pubspec.lock
git commit -m "docs: document report center and bump release"
git push origin main
```

---

## Self-Review

- **Spec coverage:** module access (Task 1), catalog models (Task 2), API/proxy (Task 3),
  parameters and program lookup (Task 4), job/PDF (Task 5), report list (Task 6), parameter
  sheet (Task 7), bottom bar/home landing/router (Task 8), E2E/docs/build (Task 9).
- **Type consistency:** `MobileModule`, `ReportCatalogItem`, `ReportField`,
  `ReportRunState`, `ReportRunConfig`, `reportRunControllerProvider`, `AppShell`, and
  `homeLandingLocation` are defined once and reused.
- **Review Focus tests:** no-access and category leakage (Task 6), catalog failure (Task 6),
  required unit (Task 7), failed/timeout job and no PDF (Task 5, Task 7).
- **Non-goals respected:** no backend code, no offline report cache, no in-app PDF viewer, no
  categories outside the four mobile modules.
