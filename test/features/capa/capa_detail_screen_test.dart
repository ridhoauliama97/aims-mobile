import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/models/capa_detail.dart';
import 'package:aims_mobile/data/models/workflow_action.dart';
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
  String? lastAction;
  String? lastComment;
  bool evidence = true;

  @override
  Future<CapaDetailState> build() async => detailState;

  @override
  Future<void> refresh() async {}

  @override
  Future<bool?> hasEvidence() async => evidence;

  @override
  Future<bool> transition(String action, {String? comment}) async {
    transitionCalls += 1;
    lastAction = action;
    lastComment = comment;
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
          commentApiProvider.overrideWithValue(EmptyCommentApi()),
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

  testWidgets('shows the action failure message', (tester) async {
    final controller = _FakeCapaDetailController(
      'c1',
      CapaDetailState(
        detail: capaDetailFixture(status: 'open'),
        actionError: const AppFailure(message: 'Tidak berhak'),
      ),
    );
    await pumpScreen(tester, controller);

    expect(find.text('Tidak berhak'), findsOneWidget);
  });

  testWidgets('blocks submit when there is no evidence', (tester) async {
    final controller = _FakeCapaDetailController(
      'c1',
      CapaDetailState(detail: capaDetailFixture(status: 'implementation')),
    )..evidence = false;
    await pumpScreen(tester, controller);

    await tester.tap(find.text('Ajukan Verifikasi'));
    await tester.pump();

    expect(find.text('Bukti belum ada'), findsOneWidget);
    expect(controller.transitionCalls, 0);
  });

  testWidgets('verifier sees close and reject actions and effectiveness step', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = _FakeCapaDetailController(
      'c1',
      CapaDetailState(
        detail: capaDetailFixture(
          status: 'verification',
          effectivenessReviewRequired: true,
        ),
      ),
    );
    await pumpScreen(tester, controller);

    expect(find.text('Tolak'), findsOneWidget);
    expect(find.text('Tutup CAPA'), findsOneWidget);
    expect(find.text('Catat Efektivitas'), findsOneWidget);

    await tester.tap(find.text('Tutup CAPA'));
    await tester.pump();
    expect(find.text('Review efektivitas diperlukan'), findsOneWidget);
    expect(controller.transitionCalls, 0);
  });

  testWidgets('shows the cancel action and requires a comment', (tester) async {
    final controller = _FakeCapaDetailController(
      'c1',
      CapaDetailState(
        detail: capaDetailFixture(
          status: 'open',
          actions: const [
            WorkflowAction(
              actionCode: 'analyze',
              name: 'Analyze',
              toStateCode: 'root_cause_analysis',
              requiresComment: false,
              requiresEvidence: false,
            ),
            WorkflowAction(
              actionCode: 'cancel',
              name: 'Cancel',
              toStateCode: 'cancelled',
              requiresComment: true,
              requiresEvidence: false,
            ),
          ],
        ),
      ),
    );
    await pumpScreen(tester, controller);

    await tester.tap(find.byTooltip('Aksi CAPA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batalkan CAPA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();
    expect(find.text('Komentar wajib diisi.'), findsOneWidget);
    expect(controller.transitionCalls, 0);

    await tester.enterText(
      find.byKey(const Key('capa-cancel-comment')),
      'Duplikat tindakan.',
    );
    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();

    expect(controller.transitionCalls, 1);
    expect(controller.lastAction, 'cancel');
    expect(controller.lastComment, 'Duplikat tindakan.');
  });

  testWidgets('shows verification and effectiveness metadata', (tester) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = _FakeCapaDetailController(
      'c1',
      CapaDetailState(
        detail: capaDetailFixture(
          verifications: [
            CapaVerification(
              id: 'v1',
              decision: 'rejected',
              comment: 'Belum lengkap',
              verifierUserId: 'user-2',
              verifiedAt: DateTime.utc(2026, 12, 10),
            ),
          ],
          effectivenessReviews: [
            CapaEffectivenessReview(
              id: 'er1',
              isEffective: true,
              comment: 'Sesuai harapan',
              reviewerUserId: 'user-3',
              reviewedAt: DateTime.utc(2026, 12, 11),
            ),
          ],
        ),
      ),
    );
    await pumpScreen(tester, controller);

    expect(find.text('Belum lengkap'), findsOneWidget);
    expect(find.text('user-2 · 10 Des 2026'), findsOneWidget);
    expect(find.text('Sesuai harapan'), findsOneWidget);
    expect(find.text('user-3 · 11 Des 2026'), findsOneWidget);
  });
}
