import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/features/p3/p3_list_controller.dart';
import 'package:aims_mobile/features/p3/p3_list_screen.dart';
import 'package:aims_mobile/features/home/module_access.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _FakeP3ListController extends P3ListController {
  @override
  Future<P3ListState> build() async => P3ListState(
    schedules: [p3ScheduleSummaryFixture()],
    total: 1,
    page: 1,
  );

  @override
  Future<void> refresh({bool silent = false}) async {}
}

class _EmptyPagedP3ListController extends P3ListController {
  int loadMoreCalls = 0;

  @override
  Future<P3ListState> build() async =>
      const P3ListState(schedules: [], total: 2, page: 1);

  @override
  Future<void> refresh({bool silent = false}) async {}

  @override
  Future<void> loadMore() async {
    loadMoreCalls += 1;
  }
}

void main() {
  testWidgets('shows the three tabs and a leader label', (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const P3ListScreen()),
        GoRoute(
          path: '/p3/schedules/:id',
          builder: (_, _) => const Text('schedule'),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Text('profile'),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(FakeSessionController.new),
          accessibleModulesProvider.overrideWithValue(const [
            MobileModule.audit,
            MobileModule.p3,
          ]),
          syncControllerProvider.overrideWith(FakeSyncController.new),
          p3ListControllerProvider.overrideWith(_FakeP3ListController.new),
          p3EmployeesProvider.overrideWith(
            (ref) async => {'emp-leader': 'Budi'},
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Akan datang'), findsOneWidget);
    expect(find.text('Berjalan'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('P3 Kepala Shift'), findsOneWidget);
  });

  testWidgets('offers paging from an empty tab', (tester) async {
    final controller = _EmptyPagedP3ListController();
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const P3ListScreen()),
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Text('profile'),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(FakeSessionController.new),
          accessibleModulesProvider.overrideWithValue(const [
            MobileModule.audit,
            MobileModule.p3,
          ]),
          syncControllerProvider.overrideWith(FakeSyncController.new),
          p3ListControllerProvider.overrideWith(() => controller),
          p3EmployeesProvider.overrideWith((ref) async => const {}),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Muat lebih banyak').first);
    await tester.pump();

    expect(controller.loadMoreCalls, 1);
  });
}
