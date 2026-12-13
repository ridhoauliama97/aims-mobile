# AIMS Mobile — UI Refresh, Home Dashboard, and Tutorial Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship phase 1 of the visual refresh: Plus Jakarta Sans, the warm editorial-industrial theme, a custom bottom bar, a Home header with a personal status chart and last-workday task, and a five-step guided tutorial, while preserving the existing module/report flows.

**Architecture:** Theme-first: new bundled fonts and tokens update every screen. A `HomeApi`/`HomeRepository` fetches the accessible module lists (raw rows with `updated_at`), produces per-module snapshots, and powers a `HomeHeader` with a custom stacked bar chart and a last-task card. The header is shown above the module list for single-module users and above the filtered hub for multi-module users. `showcaseview` highlights the bottom bar and header sections through provider-owned `GlobalKey`s; a per-user `shared_preferences` flag gates the first run, and Profil can replay it.

**Tech Stack:** Flutter 3.50 / Dart 3.14, Riverpod 3.5, go_router 18, Dio, `material_ui`, path_provider, shared_preferences. New dependency: `showcaseview: ^5.1.0`. Fonts: bundled Plus Jakarta Sans + existing IBM Plex Mono.

**Spec:** `docs/superpowers/specs/2026-12-13-aims-mobile-ui-refresh-dashboard-design.md`

## Global Constraints

- Plus Jakarta Sans 400/500/600/700 bundled in `assets/fonts`; OFL license
  `OFL-PlusJakartaSans.txt`. Remove Barlow/Barlow Semi Condensed assets, pubspec entries, and
  their OFL files. IBM Plex Mono remains for `labelSmall`/codes/counts/timestamps.
- Palette: paper `#F5F2EC`, surface `#FFFFFF`, ink `#111C2E`, slate `#344054`, muted `#667085`,
  border `#E4E0D6`, navy `#1E3A5F`, blue `#2563EB`, comply `#15803D`, nonComply `#B42318`,
  pending `#B54708`, notApplicable `#667085`.
- Type: display 30/36 700; headline 24/30 700; titleLarge 18/24 700; titleMedium 15/20 600;
  bodyLarge 16/24 400; bodyMedium 14/20 400; bodySmall 12/16 400; labelLarge 14/20 600;
  labelSmall IBM Plex Mono 11/14 500. Section kicker: 11/14 600 uppercase, tracking 1.2, muted.
- Shape: cards/inputs/buttons 10; badges 999; sheet top 16. No elevation/shadows. Motion
  150 ms ease-out, no bounce/scale.
- App bar: paper background, ink text, 1 px bottom hairline, no surface tint, title 20/26 600.
- Tabs: ink labels, muted unselected, navy 2 px indicator, hairline divider.
- Bottom bar: custom, surface, 1 px top hairline, three items, 22 px outline icons, 11/14 600
  labels, active navy + 2 px top rule 24 px wide, inactive muted, safe-area padding.
- Home landing: exactly one module → that module's list route with the header; two or more
  (non-admin union or `SYSTEM_ADMIN`) → `/home` filtered hub with the header; zero → existing
  empty state, no header, no auto tutorial.
- Dashboard data: only accessible modules. Queries:
  - `/audit-plans?mine=true&page=1&page_size=500`
  - `/five-s-schedules?assessor_user_id=<me>&page=1&page_size=500`
  - `/p3-schedules?assessor_user_id=<me>&page=1&page_size=500`
  - `/corrective-actions?page=1&page_size=500`
  Parse `updated_at`; local time WIB. One module failure must not hide the others.
- Status buckets:
  - Audit: done completed/closed; active in_progress; waiting submitted/verification.
  - 5S: done completed/gap_evaluated; active in_progress/assessment/score_calculation; waiting
    submitted/verification.
  - P3: done completed; active in_progress; waiting submitted/verification.
  - CAPA: done closed; active open/root_cause_analysis/action_planned/implementation/rejected;
    waiting submitted_for_verification/verification.
  - Everything else → other.
- Previous working day: previous Mon–Fri date in local time; weekends skipped; no holidays in
  phase 1. Last task = max local `updated_at` on that date; ties by module order Audit, 5S, P3,
  CAPA.
- Tutorial: five steps (Beranda, chart, last task, Laporan, Profil), auto once per user,
  `tutorial.seen.<userId>`, skip/finish marks seen, replay from Profil navigates to Home first.
  No auto-start for zero modules or seen users.
- Phase 1 only: no structural redesign of detail/form screens, no dark mode/landscape, no
  backend changes, no offline dashboard history.
- Version: `1.0.0+5`. Tests/builds: `TEMP=D:/tmp TMP=D:/tmp`; release with
  `GRADLE_USER_HOME=D:/gradle-home`.
- UI copy Bahasa Indonesia; existing report/module behavior and tests stay green.

## Review Focus

1. **Fonts are really bundled.** The app must render PJS offline; no Barlow font family or asset
   references remain; theme roles include PJS except mono labels. Test in Task 1.
2. **The single-module list still works with the header.** Tabs, paging, pull-to-refresh, and
   the app bar stay usable; a multi-module user opening a module list from the hub must not see
   the header. Test in Task 4 and Task 8.
3. **Dashboard scope and isolation.** Only accessible modules appear; a failed module shows an
   error row without hiding others; status buckets and the previous-workday selection (Sunday →
   Friday, local time) are correct. Test in Task 3.
4. **Tutorial gating.** Once per user, never for zero modules or already-seen users; skip/finish
   marks seen; replay from Profil starts on Home for both Home variants; a loading dashboard
   does not break the start. Test in Task 8.
5. **No regressions in Reports, Profil, Login, or the bottom bar.** Existing tests and the
   report run/download flow keep passing; navigation/back state is unchanged. Test in Tasks 2,
   5, 6, 7.
6. **Contrast and touch targets.** Ink/muted/status colors meet 4.5:1 on paper/white; nav items
   and rows keep 48 dp targets; text scaling up to 1.3× does not clip the header/tutorial.

---

### Task 1: Fonts, theme tokens, and status badge

**Files:**
- Create: `assets/fonts/PlusJakartaSans-Regular.ttf`, `PlusJakartaSans-Medium.ttf`,
  `PlusJakartaSans-SemiBold.ttf`, `PlusJakartaSans-Bold.ttf`, `OFL-PlusJakartaSans.txt`
- Delete: `assets/fonts/Barlow-*.ttf`, `BarlowSemiCondensed-*.ttf`, `OFL-Barlow*.txt`
- Modify: `pubspec.yaml`
- Modify: `lib/app/theme.dart`
- Modify: `lib/core/widgets/status_badge.dart`
- Test: `test/app/theme_test.dart`, `test/core/status_badge_test.dart`

**Interfaces:**
- `AimsColors` gains the new values listed in Global Constraints; existing names kept.
- `AppTheme.light()` returns the PJS text theme, light app bar, tab bar, 10 radius cards,
  buttons/inputs, and the existing snack/dialog themes.
- `StatusBadge` renders an outlined pill with a 6 px dot and the existing label.

- [ ] **Step 1: Add the font assets**

Run:
```bash
mkdir -p assets/fonts
curl -L -o assets/fonts/PlusJakartaSans-Regular.ttf "https://fonts.gstatic.com/s/plusjakartasans/v12/LDIbaomQNQcsA88c7O9yZ4KMCoOg4IA6-91aHEjcWuA_qU7NSg.ttf"
curl -L -o assets/fonts/PlusJakartaSans-Medium.ttf "https://fonts.gstatic.com/s/plusjakartasans/v12/LDIbaomQNQcsA88c7O9yZ4KMCoOg4IA6-91aHEjcWuA_m07NSg.ttf"
curl -L -o assets/fonts/PlusJakartaSans-SemiBold.ttf "https://fonts.gstatic.com/s/plusjakartasans/v12/LDIbaomQNQcsA88c7O9yZ4KMCoOg4IA6-91aHEjcWuA_d0nNSg.ttf"
curl -L -o assets/fonts/PlusJakartaSans-Bold.ttf "https://fonts.gstatic.com/s/plusjakartasans/v12/LDIbaomQNQcsA88c7O9yZ4KMCoOg4IA6-91aHEjcWuA_TknNSg.ttf"
curl -L -o assets/fonts/OFL-PlusJakartaSans.txt "https://raw.githubusercontent.com/google/fonts/main/ofl/plusjakartasans/OFL.txt"
rm assets/fonts/Barlow-*.ttf assets/fonts/BarlowSemiCondensed-*.ttf assets/fonts/OFL-Barlow*.txt
```

- [ ] **Step 2: Update pubspec fonts and write the failing theme tests**

Replace the Barlow families in `pubspec.yaml` with:

```yaml
  fonts:
    - family: Plus Jakarta Sans
      fonts:
        - asset: assets/fonts/PlusJakartaSans-Regular.ttf
        - asset: assets/fonts/PlusJakartaSans-Medium.ttf
          weight: 500
        - asset: assets/fonts/PlusJakartaSans-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/PlusJakartaSans-Bold.ttf
          weight: 700
    - family: IBM Plex Mono
      fonts:
        - asset: assets/fonts/IBMPlexMono-Regular.ttf
        - asset: assets/fonts/IBMPlexMono-Medium.ttf
          weight: 500
```

Update the assets list to include `assets/fonts/OFL-PlusJakartaSans.txt` and remove the Barlow
OFL entries.

`test/app/theme_test.dart`:

```dart
test('theme uses the bundled Plus Jakarta Sans and IBM Plex Mono roles', () {
  final theme = AppTheme.light();
  expect(theme.textTheme.bodyMedium!.fontFamily, 'Plus Jakarta Sans');
  expect(theme.textTheme.titleLarge!.fontFamily, 'Plus Jakarta Sans');
  expect(theme.textTheme.labelSmall!.fontFamily, 'IBM Plex Mono');
  expect(theme.scaffoldBackgroundColor, AimsColors.paper);
  expect(theme.appBarTheme.backgroundColor, AimsColors.paper);
  expect(theme.cardTheme.shape, isA<RoundedRectangleBorder>());
});

test('the four Plus Jakarta Sans weights and the license are bundled', () {
  for (final name in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    expect(File('assets/fonts/PlusJakartaSans-$name.ttf').existsSync(), isTrue);
  }
  expect(File('assets/fonts/OFL-PlusJakartaSans.txt').existsSync(), isTrue);
  expect(File('assets/fonts/Barlow-Regular.ttf').existsSync(), isFalse);
});
```

`test/core/status_badge_test.dart`:

```dart
testWidgets('status badge shows the label and a status dot', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: Scaffold(body: StatusBadge(status: 'completed'))));
  expect(find.text('Selesai'), findsOneWidget);
  expect(find.byKey(const Key('status-dot')), findsOneWidget);
});
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/app/theme_test.dart test/core/status_badge_test.dart`
Expected: FAIL — PJS families/assets and the badge dot are missing.

- [ ] **Step 4: Implement the theme and badge**

`theme.dart`: set the new palette constants, `fontFamily: 'Plus Jakarta Sans'`, the type scale,
`appBarTheme` (paper, ink, 1 px bottom border via `shape: Border(bottom: BorderSide(...))`,
`scrolledUnderElevation: 0`, `surfaceTintColor: Colors.transparent`, PJS title), `tabBarTheme`
(ink/muted, navy indicator, hairline divider, PJS 14/20 600), `filledButtonTheme` (blue, radius
10, height 48, PJS 14/20 600), `outlinedButtonTheme`, `textButtonTheme`, `inputDecorationTheme`
(surface, border, radius 10, focus blue/navy 1.5), `cardTheme` (surface, radius 10, hairline),
`dividerTheme`, `snackBarTheme`. Keep the existing dialog theme compatible.
`StatusBadge`: white/transparent surface, status-colored border at 35% alpha, 6 px dot keyed
`status-dot`, label PJS 11/14 600, status color text.

- [ ] **Step 5: Run the tests to verify they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter analyze && TEMP=D:/tmp TMP=D:/tmp flutter test`
Expected: analyze clean; full suite green (the new tests included).

- [ ] **Step 6: Commit**

```bash
git add assets/fonts pubspec.yaml pubspec.lock lib/app/theme.dart lib/core/widgets/status_badge.dart test/app/theme_test.dart test/core/status_badge_test.dart
git commit -m "feat: add Plus Jakarta Sans and the editorial theme"
```

---

### Task 2: Custom bottom bar and shell keys

**Files:**
- Create: `lib/features/tutorial/tutorial_keys.dart`
- Modify: `lib/app/app_shell.dart`
- Test: `test/app/app_shell_test.dart`

**Interfaces:**
- Produces `TutorialKeys` with `GlobalKey beranda, chart, lastTask, laporan, profil`.
- Produces `tutorialKeysProvider` (`Provider<TutorialKeys>`).
- `AppShell` stays a `ConsumerWidget` (or becomes a `ConsumerStatefulWidget`; Task 8 adds the
  `ShowcaseView` registration). It renders the custom `_AimsBottomBar` with three items and
  wraps each in a `KeyedSubtree` using the tutorial keys.
- Bottom bar items: Beranda `home_outlined/home`, Laporan `bar_chart_outlined/bar_chart`,
  Profil `person_outline/person`; active navy + 2 px top rule; inactive muted; labels 11/14 600.

- [ ] **Step 1: Write the failing shell test**

Extend `test/app/app_shell_test.dart`:

```dart
testWidgets('bottom bar switches branches and preserves state', (tester) async {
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
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
  expect(find.text('Beranda'), findsOneWidget);
  expect(find.text('Laporan'), findsOneWidget);
  expect(find.text('Profil'), findsOneWidget);
  await tester.enterText(find.byType(TextField), 'x');
  await tester.tap(find.text('Laporan'));
  await tester.pumpAndSettle();
  expect(find.text('laporan'), findsOneWidget);
  await tester.tap(find.text('Beranda'));
  await tester.pumpAndSettle();
  expect(find.text('x'), findsOneWidget);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/app/app_shell_test.dart`
Expected: FAIL — the custom bar/keys are missing (the old test may pass partially; the new
assertions and keys fail).

- [ ] **Step 3: Implement the bar and keys**

`tutorial_keys.dart`:

```dart
class TutorialKeys {
  final beranda = GlobalKey();
  final chart = GlobalKey();
  final lastTask = GlobalKey();
  final laporan = GlobalKey();
  final profil = GlobalKey();
}

final tutorialKeysProvider = Provider<TutorialKeys>((ref) => TutorialKeys());
```

`AppShell`: use a `ConsumerWidget`, read the keys, render the three-item bar with
`KeyedSubtree(key: keys.beranda, child: ...)` etc., `InkWell` per item, `SafeArea`, hairline
top, active rule. `onTap` calls `shell.goBranch(index, initialLocation: index ==
shell.currentIndex)`. Keep the shell body.

- [ ] **Step 4: Run the test to verify it passes**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/app/app_shell_test.dart test/app/router_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/tutorial/tutorial_keys.dart lib/app/app_shell.dart test/app/app_shell_test.dart
git commit -m "feat: add the custom bottom bar and tutorial keys"
```

---

### Task 3: Home dashboard data layer

**Files:**
- Create: `lib/data/models/home_dashboard.dart`
- Create: `lib/data/api/home_api.dart`
- Create: `lib/data/repositories/home_repository.dart`
- Create: `lib/features/home/home_status.dart`
- Create: `lib/features/home/home_last_task.dart`
- Create: `lib/features/home/home_providers.dart`
- Modify: `lib/app/data_providers.dart`
- Modify: `test/support/fakes.dart` (or a test-local fake)
- Test: `test/features/home/home_status_test.dart`,
  `test/features/home/home_last_task_test.dart`,
  `test/data/repositories/home_repository_test.dart`

**Interfaces:**
- `HomeTask {MobileModule module; String id, code, title, status; DateTime? updatedAt}`.
- `HomeModuleSnapshot {MobileModule module; List<HomeTask> tasks; AppFailure? error}`.
- `HomeApi`:
  - `Future<List<Map<String, dynamic>>> auditPlans()`
  - `Future<List<Map<String, dynamic>>> fiveSSchedules(String userId)`
  - `Future<List<Map<String, dynamic>>> p3Schedules(String userId)`
  - `Future<List<Map<String, dynamic>>> correctiveActions()`
- `HomeRepository.fetch(List<MobileModule> modules, String userId)` returns
  `Future<List<HomeModuleSnapshot>>`, catching `AppFailure` per module.
- `enum HomeStatusBucket { done, active, waiting, other }`; `homeBucketFor(MobileModule, String
  status)`; `HomeStatusCounts countsFor(List<HomeTask>)`.
- `DateTime previousWorkingDay(DateTime today)`; `HomeTask? latestTaskOn(List<HomeTask> tasks,
  DateTime localDay)`.
- `homeDashboardProvider` (`FutureProvider<List<HomeModuleSnapshot>>`) watches the accessible
  modules and current user; `homeApiProvider`, `homeRepositoryProvider` in data providers.
- Add `HomeModuleSnapshot homeSnapshotFixture(...)` / `HomeTask homeTaskFixture(...)` to
  `test/support/fixtures.dart`.

- [ ] **Step 1: Write the failing pure-function tests**

`home_status_test.dart`:

```dart
test('maps statuses to buckets per module', () {
  expect(homeBucketFor(MobileModule.audit, 'completed'), HomeStatusBucket.done);
  expect(homeBucketFor(MobileModule.audit, 'submitted'), HomeStatusBucket.waiting);
  expect(homeBucketFor(MobileModule.fiveS, 'score_calculation'), HomeStatusBucket.active);
  expect(homeBucketFor(MobileModule.p3, 'verification'), HomeStatusBucket.waiting);
  expect(homeBucketFor(MobileModule.capa, 'closed'), HomeStatusBucket.done);
  expect(homeBucketFor(MobileModule.capa, 'rejected'), HomeStatusBucket.active);
  expect(homeBucketFor(MobileModule.audit, 'planned'), HomeStatusBucket.other);
});

test('counts all tasks into buckets', () {
  final counts = countsFor([
    homeTaskFixture(module: MobileModule.audit, status: 'completed'),
    homeTaskFixture(module: MobileModule.audit, status: 'submitted'),
    homeTaskFixture(module: MobileModule.audit, status: 'cancelled'),
  ]);
  expect(counts.done, 1);
  expect(counts.waiting, 1);
  expect(counts.other, 1);
  expect(counts.total, 3);
});
```

`home_last_task_test.dart`:

```dart
test('previous working day skips weekends', () {
  expect(previousWorkingDay(DateTime(2026, 12, 13)), DateTime(2026, 12, 11)); // Sun -> Fri
  expect(previousWorkingDay(DateTime(2026, 12, 12)), DateTime(2026, 12, 11)); // Sat -> Fri
  expect(previousWorkingDay(DateTime(2026, 12, 14)), DateTime(2026, 12, 11)); // Mon -> Fri
  expect(previousWorkingDay(DateTime(2026, 12, 16)), DateTime(2026, 12, 15));
});

test('latest task uses the local day and time, ties by module order', () {
  final day = DateTime(2026, 12, 11);
  final tasks = [
    homeTaskFixture(module: MobileModule.audit, title: 'A', updatedAt: DateTime(2026, 12, 11, 9, 50)),
    homeTaskFixture(module: MobileModule.capa, title: 'C', updatedAt: DateTime(2026, 12, 11, 20, 41)),
    homeTaskFixture(module: MobileModule.p3, title: 'P', updatedAt: DateTime(2026, 12, 10, 22)),
    homeTaskFixture(module: MobileModule.fiveS, title: 'F', updatedAt: DateTime(2026, 12, 11, 20, 41)),
  ];
  expect(latestTaskOn(tasks, day)!.title, 'F'); // 5S comes before CAPA in module order
});

test('a UTC timestamp is converted to local time before the day check', () {
  final day = DateTime(2026, 12, 11);
  final task = homeTaskFixture(
    module: MobileModule.audit,
    updatedAt: DateTime.utc(2026, 12, 10, 20, 41), // 11 Dec 03.41 WIB
  );
  expect(latestTaskOn([task], day), isNotNull);
});

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/home/home_status_test.dart test/features/home/home_last_task_test.dart`
Expected: FAIL — files/functions missing.

- [ ] **Step 3: Implement the pure functions and repository**

`home_status.dart`, `home_last_task.dart` as specified. `HomeApi` uses the existing
`ApiClient` Dio and the four paths; parse raw maps. `HomeRepository.fetch` iterates the passed
modules in order, calls the matching API method, maps rows (id, code from
plan_no/schedule_no/action_no, title, status, updated_at), and catches `AppFailure` into
`error`. `homeDashboardProvider` in `home_providers.dart`:

```dart
final homeDashboardProvider = FutureProvider<List<HomeModuleSnapshot>>((ref) async {
  final modules = ref.watch(accessibleModulesProvider);
  final userId = ref.watch(currentUserIdProvider);
  if (modules.isEmpty || userId == null) return const [];
  return ref.watch(homeRepositoryProvider).fetch(modules, userId);
});
```

- [ ] **Step 4: Write the failing repository test**

```dart
test('keeps a failed module isolated and maps the others', () async {
  final api = FakeHomeApi()
    ..auditRows = [
      {'id': 'a1', 'plan_no': 'AP-1', 'title': 'Audit', 'status': 'submitted',
       'updated_at': '2026-12-11T02:50:27Z'},
    ]
    ..fiveSError = const AppFailure(message: 'down');
  final repository = HomeRepository(api);
  final snapshots = await repository.fetch(
    [MobileModule.audit, MobileModule.fiveS],
    'u1',
  );
  expect(snapshots[0].tasks.single.code, 'AP-1');
  expect(snapshots[1].error!.message, 'down');
});

test('passes the assessor id to 5S and P3 queries', () async {
  final api = FakeHomeApi();
  await HomeRepository(api).fetch([MobileModule.fiveS, MobileModule.p3], 'u9');
  expect(api.lastFiveSUserId, 'u9');
  expect(api.lastP3UserId, 'u9');
});
```

- [ ] **Step 5: Run the repository tests and the full suite**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/home test/data/repositories/home_repository_test.dart`
Expected: PASS. Then `flutter test` (full) green.

- [ ] **Step 6: Commit**

```bash
git add lib/data/models/home_dashboard.dart lib/data/api/home_api.dart lib/data/repositories/home_repository.dart lib/features/home/home_status.dart lib/features/home/home_last_task.dart lib/features/home/home_providers.dart lib/app/data_providers.dart test/support/fakes.dart test/features/home test/data/repositories/home_repository_test.dart
git commit -m "feat: add the home dashboard data layer"
```

---

### Task 4: Home header, chart, last task, and landing integration

**Files:**
- Create: `lib/features/home/widgets/home_header.dart`
- Create: `lib/features/home/widgets/home_status_chart.dart`
- Create: `lib/features/home/widgets/home_last_task_card.dart`
- Modify: `lib/features/home/home_screen.dart`
- Modify: `lib/features/audits/audit_list_screen.dart`
- Modify: `lib/features/five_s/five_s_list_screen.dart`
- Modify: `lib/features/p3/p3_list_screen.dart`
- Modify: `lib/features/capa/capa_list_screen.dart`
- Test: `test/features/home/home_header_test.dart`
- Modify: `test/features/home/home_screen_test.dart`, `test/app/router_test.dart`

**Interfaces:**
- `HomeHeader` (`ConsumerWidget`, `{DateTime? now}` for deterministic tests) renders the
  greeting, the `Ringkasan` surface with the `HomeStatusChart` and `HomeLastTaskCard`, a refresh
  action invalidating `homeDashboardProvider`, and the loading/error/empty state. It attaches
  `KeyedSubtree(key: keys.chart/lastTask)` (Task 8 replaces with `Showcase`). The previous
  working day uses `now ?? DateTime.now()`.
- `HomeStatusChart({required List<HomeModuleSnapshot> snapshots})`; one row per snapshot:
  module label, stacked bar, total; legend; failed row `—`; no-data row `0`.
- `HomeLastTaskCard({required List<HomeModuleSnapshot> snapshots, required DateTime previousDay})`;
  max task or the empty copy.
- `HomeScreen`: for `modules.isEmpty`, the existing empty state; otherwise `HomeHeader` followed
  by the 2×2 tiles (filtered), using the tile index 01–04.
- Module list screens: if `ref.watch(accessibleModulesProvider).length == 1`, insert
  `HomeHeader` above the `AsyncView` body; otherwise unchanged.

- [ ] **Step 1: Write the failing header tests**

```dart
testWidgets('renders the chart rows, legend, and the last task', (tester) async {
  final snapshots = [
    homeSnapshotFixture(module: MobileModule.audit, tasks: [
      homeTaskFixture(module: MobileModule.audit, status: 'completed', title: 'Audit Selesai'),
      homeTaskFixture(module: MobileModule.audit, status: 'submitted', title: 'Audit Diajukan',
        updatedAt: DateTime(2026, 12, 11, 9, 50)),
    ]),
  ];
  await tester.pumpWidget(ProviderScope(overrides: [
    homeDashboardProvider.overrideWith((ref) async => snapshots),
    accessibleModulesProvider.overrideWithValue([MobileModule.audit]),
  ], child: MaterialApp(home: Scaffold(body: HomeHeader(now: DateTime(2026, 12, 13))))));
  await tester.pumpAndSettle();
  expect(find.text('Status pekerjaan'), findsOneWidget);
  expect(find.text('Selesai'), findsOneWidget);
  expect(find.text('Berjalan'), findsOneWidget);
  expect(find.text('Menunggu'), findsOneWidget);
  expect(find.text('Audit Diajukan'), findsOneWidget);
  expect(find.textContaining('Jumat, 11 Des'), findsOneWidget);
});

testWidgets('shows the no-task copy when nothing was updated', (tester) async {
  // snapshot with a task on a different day
  expect(find.text('Tidak ada pembaruan di hari kerja sebelumnya.'), findsOneWidget);
});

testWidgets('keeps other modules visible when one module fails', (tester) async {
  // override with an error snapshot and a good snapshot
  expect(find.text('Audit Internal'), findsOneWidget);
  expect(find.text('5S'), findsOneWidget); // failed row remains visible with a dash
});

testWidgets('shows the compact error and retry when the whole dashboard fails', (tester) async {
  // override homeDashboardProvider with AppFailure('Server sibuk.')
  expect(find.text('Server sibuk.'), findsOneWidget);
  expect(find.text('Coba lagi'), findsOneWidget);
});
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/home/home_header_test.dart`
Expected: FAIL — header widgets missing.

- [ ] **Step 3: Implement the header, chart, and last task**

Use the theme tokens; the chart bar is a `Row` of `Expanded` flex segments per bucket, height 8,
radius 4; the total in mono. The last task uses `latestTaskOn` with
`previousWorkingDay(DateTime.now())`, formats the day with the existing `formatDate` or a
weekday formatter, and shows the status badge. The refresh icon invalidates
`homeDashboardProvider`; error state shows `Coba lagi`.
Wrap the chart and last task in `KeyedSubtree` with the tutorial keys for now. The header's
loading state shows two skeleton bars; the error state is compact.

- [ ] **Step 4: Integrate the landing**

`HomeScreen`: remove the old greeting/list structure; use `HomeHeader` then the module tiles
only when modules exist; zero modules keeps the empty state. The tiles are `InkWell` white
surfaces with a mono index, title, description, arrow; 2-column `Wrap` with 12 spacing.
Module list screens: compute `showHeader = ref.watch(accessibleModulesProvider).length == 1`;
render `Column(children: [if (showHeader) const HomeHeader(), Expanded(child: AsyncView(...))])`.
The header is not shown when a multi-module user opens the list from the hub.

- [ ] **Step 5: Run the header/screen/router tests**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/home test/app/router_test.dart`
Expected: PASS. Update the home tests: admin sees four tiles + header; a non-admin role union
sees only its two tiles; audit-only router test lands on Audit Saya with the header (override
`homeDashboardProvider` with fixtures); the zero-module test sees the empty state and no
`Status pekerjaan`. Add a multi-module `/audits` test asserting the header is absent (the
`homeDashboardProvider` can be an error; if the header were present, the error copy would show).

- [ ] **Step 6: Commit**

```bash
git add lib/features/home lib/features/audits/audit_list_screen.dart lib/features/five_s/five_s_list_screen.dart lib/features/p3/p3_list_screen.dart lib/features/capa/capa_list_screen.dart test/features/home test/app/router_test.dart
git commit -m "feat: add the home dashboard header and landing"
```

---

### Task 5: Reports list and sheet polish

**Files:**
- Modify: `lib/features/reports/report_screen.dart`
- Modify: `lib/features/reports/widgets/report_run_sheet.dart`
- Test: `test/features/reports/report_screen_test.dart`,
  `test/features/reports/report_run_sheet_test.dart`

**Interfaces:**
- No behavior changes: categories, no-access/error/empty states, parameter validation, job flow
  stay. Rows are grouped in one white surface per category with hairline dividers; type code in
  IBM Plex Mono 11; title PJS 14/20 600; chevron muted.
- The sheet uses the new surface/inputs; rounded top 16; the title/body PJS; the buttons use the
  theme.

- [ ] **Step 1: Write/keep the failing visual/behavior tests**

Add a widget assertion that the report list renders rows without one `Card` per report:

```dart
testWidgets('report rows live in one surface per category', (tester) async {
  await pumpScreen(tester, modules: const [MobileModule.audit]);
  expect(find.byType(Card), findsNothing);
  expect(find.text('Audit Closure'), findsOneWidget);
});
```

The existing report tests must keep passing.

- [ ] **Step 2: Run the test to verify it fails**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/reports/report_screen_test.dart`
Expected: FAIL — rows are Cards today.

- [ ] **Step 3: Implement the list/sheet polish**

Replace `_ReportList`'s per-report `Card` with a `Container` surface and
`ListView.separated`/`Column` rows with `Divider`; use the theme. The screen's app bar/tabs
inherit the new theme. The sheet: `showModalBottomSheet(..., backgroundColor: surface,
shape: RoundedRectangleBorder(borderRadius: vertical(top: 16)))`; keep the fields/controllers;
apply the label/text tokens.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/reports`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/reports/report_screen.dart lib/features/reports/widgets/report_run_sheet.dart test/features/reports
git commit -m "style: refine the report list and sheet"
```

---

### Task 6: Module list cards polish

**Files:**
- Modify: `lib/features/audits/widgets/audit_card.dart`
- Modify: `lib/features/five_s/widgets/five_s_schedule_card.dart`
- Modify: `lib/features/p3/widgets/p3_schedule_card.dart`
- Modify: `lib/features/capa/widgets/capa_card.dart`
- Test: `test/features/audits/audit_card_test.dart` (new), plus any existing card tests

**Interfaces:**
- Cards keep their content/actions; surfaces become white, 10 radius, 1 px hairline, no shadow;
  titles PJS 15/20 600; meta PJS 12/16 muted or mono where numeric; the left status rule stays
  3 px; badges use the new `StatusBadge`.

- [ ] **Step 1: Write the failing card test**

```dart
testWidgets('audit card shows the plan number, title, and status in the new surface', (tester) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: AuditCard(plan: auditPlanFixture()))));
  expect(find.text('AP-2026-0001'), findsOneWidget);
  expect(find.text('Audit Internal'), findsOneWidget);
  expect(find.byType(StatusBadge), findsOneWidget);
});
```

Use the existing fixture names; adjust to the actual card constructor.

- [ ] **Step 2: Run the test to verify it fails**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/audits/audit_card_test.dart`
Expected: FAIL — the new test file/widget assumptions.

- [ ] **Step 3: Implement the card token pass**

Replace the explicit 12 radii with 10, use `AimsColors.surface/border`, remove any shadows,
use the theme text styles (or explicit PJS styles for custom text), and keep the existing
status rule/badges. Apply the same to the 5S, P3, and CAPA cards. Do not change actions/taps.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/audits test/features/five_s test/features/p3 test/features/capa`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/audits/widgets/audit_card.dart lib/features/five_s/widgets/five_s_schedule_card.dart lib/features/p3/widgets/p3_schedule_card.dart lib/features/capa/widgets/capa_card.dart test/features/audits/audit_card_test.dart
git commit -m "style: refresh the module list cards"
```

---

### Task 7: Profile and login polish

**Files:**
- Modify: `lib/features/profile/profile_screen.dart`
- Modify: `lib/features/auth/login_screen.dart`
- Test: `test/features/auth/login_screen_test.dart`, `test/features/profile/profile_test.dart`

**Interfaces:**
- Profile/Login keep all behavior (remember NIK, logout, version, sync). Surfaces use the theme;
  the login card is 10 radius with the new inputs/button; the profile sections use the theme
  cards/dividers. No new rows yet (the tutorial row is Task 8).

- [ ] **Step 1: Run the existing tests to confirm the baseline**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/auth/login_screen_test.dart test/features/profile/profile_test.dart`
Expected: PASS before the polish.

- [ ] **Step 2: Implement the token polish**

Update explicit Barlow/navy/card values to the theme tokens; ensure the login card/buttons use
the new radius/inputs; the profile header/sections use PJS/the new palette. Keep all text and
behavior.

- [ ] **Step 3: Run the tests to verify they pass**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/auth/login_screen_test.dart test/features/profile/profile_test.dart`
Expected: PASS.

- [ ] **Step 4: Commit**

```bash
git add lib/features/profile/profile_screen.dart lib/features/auth/login_screen.dart
git commit -m "style: refresh the profile and login screens"
```

---

### Task 8: Guided tutorial

**Files:**
- Modify: `pubspec.yaml` (`showcaseview: ^5.1.0`)
- Create: `lib/features/tutorial/tutorial_content.dart`
- Create: `lib/features/tutorial/tutorial_preferences.dart`
- Create: `lib/features/tutorial/tutorial_controller.dart`
- Create: `lib/features/tutorial/widgets/tutorial_card.dart`
- Modify: `lib/app/app_shell.dart` (register/unregister + wrap nav items in `Showcase.withWidget`)
- Modify: `lib/features/home/widgets/home_header.dart` (wrap chart/task + launcher)
- Modify: `lib/features/profile/profile_screen.dart` (Panduan aplikasi row)
- Test: `test/features/tutorial/tutorial_test.dart`,
  `test/features/tutorial/tutorial_card_test.dart`

**Interfaces:**
- `TutorialStep {int index, total; String title, description; bool isLast}`.
- `tutorialSteps` content for the five keys: Beranda, Status pekerjaan, Tugas terakhir,
  Laporan, Profil.
- `TutorialPreferences` with `Future<bool> isSeen(String userId)` and
  `Future<void> markSeen(String userId)`; key `tutorial.seen.<userId>`.
- `TutorialController` (Notifier) with `Future<void> maybeStart()`, `void replay()`,
  `Future<void> markSeen()`; `shouldAutoStart({required bool seen, required int moduleCount})`.
- `TutorialCard({required TutorialStep step, required VoidCallback onNext, required VoidCallback
  onSkip})` custom tooltip.
- `ShowcaseView.register(onFinish: markSeen, onDismiss: markSeen, overlayColor: ink,
  overlayOpacity: 0.72, disableScaleAnimation: true, disableMovingAnimation: true,
  skipIfTargetNotPresent: true)` in `AppShell`; `unregister` on dispose.
- The bottom bar/header `KeyedSubtree` wrappers become `Showcase.withWidget` with the custom
  `TutorialCard`; `onNext` calls `ShowcaseView.get().next()`, `onSkip`/last calls `.dismiss()`.
- The header has a `TutorialLauncher` post-frame calling `maybeStart()`; the controller waits 2 s
  before `startShowCase([beranda, chart, lastTask, laporan, profil])`.
- Profil row `Panduan aplikasi` calls `replay()` then `context.go('/home')`.

- [ ] **Step 1: Add the dependency and write the failing tests**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter pub add showcaseview` → expect `showcaseview: ^5.1.0`.

`test/features/tutorial/tutorial_test.dart`:

```dart
test('auto-start only for unseen users with at least one module', () {
  expect(shouldAutoStart(seen: false, moduleCount: 1), isTrue);
  expect(shouldAutoStart(seen: true, moduleCount: 1), isFalse);
  expect(shouldAutoStart(seen: false, moduleCount: 0), isFalse);
});

test('seen flag is per user', () async {
  SharedPreferences.setMockInitialValues({});
  final prefs = TutorialPreferences();
  expect(await prefs.isSeen('u1'), isFalse);
  await prefs.markSeen('u1');
  expect(await prefs.isSeen('u1'), isTrue);
  expect(await prefs.isSeen('u2'), isFalse);
});
```

`test/features/tutorial/tutorial_card_test.dart`: pump the card for step 1 and step 5; tap
`Lanjut`/`Selesai`/`Lewati`; assert the callbacks.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/tutorial`
Expected: FAIL — files missing.

- [ ] **Step 3: Implement the tutorial**

Write the content/prefs/controller/card. Register `ShowcaseView` in the `AppShell`
(`ConsumerStatefulWidget` now); the keys from `tutorialKeysProvider`; wrap nav items with
`Showcase.withWidget`; wrap the header chart/task; add the `TutorialLauncher` (post-frame,
2 s delay) and the Profil replay row. The custom card uses the theme: white surface, 10 radius,
mono `01 / 05`, PJS title/body, `Lewati` text, `Lanjut`/`Selesai` filled blue. The `Showcase`
targets use `targetShapeBorder: RoundedRectangleBorder(borderRadius: 10)` and the scrim/opacity
above.

- [ ] **Step 4: Run the tutorial tests and the full suite**

Run: `TEMP=D:/tmp TMP=D:/tmp flutter test test/features/tutorial && TEMP=D:/tmp TMP=D:/tmp flutter test`
Expected: PASS; full suite green.

- [ ] **Step 5: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/features/tutorial lib/app/app_shell.dart lib/features/home/widgets/home_header.dart lib/features/profile/profile_screen.dart test/features/tutorial
git commit -m "feat: add the five-step guided tutorial"
```

---

### Task 9: Device E2E, docs, release build

**Files:**
- Modify: `README.md`
- Modify: `pubspec.yaml` (`1.0.0+5`)
- Test: manual device E2E

- [ ] **Step 1: Update the README**

Document Plus Jakarta Sans, the warm theme, the Home dashboard (chart + previous-workday task),
the landing matrix, the tutorial (first run + replay), and the new version. Keep the existing
module/report docs.

- [ ] **Step 2: Bump the version**

Change `version: 1.0.0+4` → `version: 1.0.0+5`.

- [ ] **Step 3: Run analyze and the full suite**

Run:
```bash
TEMP=D:/tmp TMP=D:/tmp flutter analyze
TEMP=D:/tmp TMP=D:/tmp flutter test
```
Expected: clean; all tests pass.

- [ ] **Step 4: Build and install the signed APK**

Run:
```bash
GRADLE_USER_HOME=D:/gradle-home TEMP=D:/tmp TMP=D:/tmp bash tool/build_release.sh
D:/platform-tools/adb.exe -s c320a869 install -r build/app/outputs/flutter-apk/aims-mobile-1.0.0+5.apk
```
Expected: versioned APK built; install over `1.0.0+4` succeeds without uninstall.

- [ ] **Step 5: Device E2E**

1. Login `demo_ia_report` / `Demo3230!`: Home = Audit Saya with the Ringkasan header; chart
   Audit total 2 (Selesai 1, Menunggu 1); last task `AP-2026-0002` from Jumat 11 Des; PJS
   rendering; custom bottom bar.
2. The tutorial auto-starts once; verify five steps, skip, finish; reopen the app and confirm it
   does not auto-start again; Profil → Panduan aplikasi replays on Home.
3. Login admin: four-module hub with the header; chart rows for the admin's audit/5S/P3/CAPA
   lists; last task is the latest 11 Dec update across them; tutorial steps.
4. Reports: category tabs/list rows in the new surface; open a report/sheet and run a job to
   PDF (existing behavior).
5. Offline dashboard: disable WiFi; refresh the header; verify the compact error without hiding
   the module content; reconnect/retry.
6. Text scale 1.3×: header, last task, and tutorial card do not clip.
7. Multi-module (non-admin) and zero-module landing are covered by the Task 4 widget tests;
   the device run uses the demo audit-only user and the admin.

- [ ] **Step 6: Commit and push**

```bash
git add README.md pubspec.yaml pubspec.lock
git commit -m "docs: document the UI refresh and bump release"
git push origin main
```
