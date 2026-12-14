import 'package:aims_mobile/features/capa/capa_list_controller.dart';
import 'package:aims_mobile/features/capa/capa_list_screen.dart';
import 'package:aims_mobile/features/capa/finding_list_view.dart';
import 'package:aims_mobile/features/home/module_access.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _FakeCapaListController extends CapaListController {
  @override
  Future<CapaListState> build() async => CapaListState(
    items: [capaSummaryFixture()],
    total: 1,
    page: 1,
  );

  @override
  Future<void> refresh({bool silent = false}) async {}
}

class _EmptyPagedCapaListController extends CapaListController {
  int loadMoreCalls = 0;

  @override
  Future<CapaListState> build() async =>
      const CapaListState(items: [], total: 2, page: 1);

  @override
  Future<void> refresh({bool silent = false}) async {}

  @override
  Future<void> loadMore() async {
    loadMoreCalls += 1;
  }
}

void main() {
  testWidgets('shows the tabs and a CAPA card', (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const CapaListScreen()),
        GoRoute(path: '/capa/:id', builder: (_, _) => const Text('capa')),
        GoRoute(path: '/profile', builder: (_, _) => const Text('profile')),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(FakeSessionController.new),
          accessibleModulesProvider.overrideWithValue(const [
            MobileModule.audit,
            MobileModule.capa,
          ]),
          syncControllerProvider.overrideWith(FakeSyncController.new),
          capaListControllerProvider.overrideWith(_FakeCapaListController.new),
          findingListProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Temuan'), findsOneWidget);
    expect(find.text('CAPA'), findsOneWidget);

    await tester.tap(find.text('CAPA'));
    await tester.pumpAndSettle();

    expect(find.text('Aktif'), findsOneWidget);
    expect(find.text('Verifikasi'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('CAPA-2026-0001'), findsOneWidget);
    expect(find.text('Terbuka'), findsOneWidget);
  });

  testWidgets('offers paging from an empty tab', (tester) async {
    final controller = _EmptyPagedCapaListController();
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const CapaListScreen()),
        GoRoute(path: '/profile', builder: (_, _) => const Text('profile')),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(FakeSessionController.new),
          accessibleModulesProvider.overrideWithValue(const [
            MobileModule.audit,
            MobileModule.capa,
          ]),
          syncControllerProvider.overrideWith(FakeSyncController.new),
          capaListControllerProvider.overrideWith(() => controller),
          findingListProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('CAPA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muat lebih banyak').first);
    await tester.pump();

    expect(controller.loadMoreCalls, 1);
  });
}
