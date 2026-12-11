import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/features/capa/capa_detail_controller.dart';
import 'package:aims_mobile/features/capa/capa_detail_screen.dart';
import 'package:aims_mobile/features/capa/widgets/capa_evidence_strip.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _FakeCapaDetailController extends CapaDetailController {
  _FakeCapaDetailController(super.capaId, this.detailState);

  final CapaDetailState detailState;
  int transitionCalls = 0;

  @override
  Future<CapaDetailState> build() async => detailState;

  @override
  Future<void> refresh() async {}

  @override
  Future<bool> transition(String action) async {
    transitionCalls += 1;
    return false;
  }
}

void main() {
  Future<void> pumpScreen(
    WidgetTester tester,
    _FakeCapaDetailController controller, {
    bool online = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(FakeSessionController.new),
          syncControllerProvider.overrideWith(FakeSyncController.new),
          outboxQueueProvider.overrideWithValue(null),
          connectivityOnlineProvider.overrideWith(
            (ref) => Stream.value(online),
          ),
          usersProvider.overrideWith((ref) async => const {}),
          p3EmployeesProvider.overrideWith((ref) async => const {}),
          capaEvidenceListProvider.overrideWith(
            (ref, capaId) async => const [],
          ),
          capaDetailControllerProvider.overrideWith2((id) => controller),
        ],
        child: const MaterialApp(
          home: CapaDetailScreen(capaId: 'c1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('plan guard lists missing data and does not transition', (
    tester,
  ) async {
    final controller = _FakeCapaDetailController(
      'c1',
      CapaDetailState(
        detail: capaDetailFixture(
          status: 'root_cause_analysis',
          withDueDate: false,
        ),
      ),
    );
    await pumpScreen(tester, controller);

    await tester.tap(find.text('Tetapkan Rencana'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Lengkapi rencana'), findsOneWidget);
    expect(find.text('• Jatuh tempo belum ditetapkan.'), findsOneWidget);
    expect(controller.transitionCalls, 0);
  });

  testWidgets('disables the action while offline', (tester) async {
    final controller = _FakeCapaDetailController(
      'c1',
      CapaDetailState(detail: capaDetailFixture(status: 'open')),
    );
    await pumpScreen(tester, controller, online: false);

    expect(find.text('Butuh koneksi untuk melanjutkan.'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Mulai Analisis'),
    );
    expect(button.onPressed, isNull);
  });
}
