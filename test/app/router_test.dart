import 'package:aims_mobile/app/router.dart';
import 'package:aims_mobile/features/audits/audit_list_controller.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

class _FakeAuditListController extends AuditListController {
  @override
  Future<AuditListState> build() async =>
      const AuditListState(plans: [], total: 0, page: 1);

  @override
  Future<void> refresh({bool silent = false}) async {}

  @override
  Future<void> loadMore() async {}
}

void main() {
  testWidgets('an audit-only user lands on Audit Saya with the bottom bar', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWith(FakeSessionController.new),
        auditListControllerProvider.overrideWith(
          _FakeAuditListController.new,
        ),
        syncControllerProvider.overrideWith(FakeSyncController.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: container.read(routerProvider),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Audit Saya'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('AIMS'), findsNothing);
  });
}
