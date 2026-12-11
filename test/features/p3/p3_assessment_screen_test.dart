import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/features/p3/p3_assessment_controller.dart';
import 'package:aims_mobile/features/p3/p3_assessment_screen.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _FakeP3AssessmentController extends P3AssessmentController {
  _FakeP3AssessmentController(super.assessmentId);

  int submitCalls = 0;

  @override
  Future<P3AssessmentState> build() async =>
      P3AssessmentState(assessment: p3AssessmentFixture());

  @override
  Future<bool> submit() async {
    submitCalls += 1;
    return false;
  }
}

void main() {
  testWidgets('shows the guard sheet instead of submitting incomplete items', (
    tester,
  ) async {
    final controller = _FakeP3AssessmentController('a1');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          syncControllerProvider.overrideWith(FakeSyncController.new),
          connectivityOnlineProvider.overrideWith(
            (ref) => Stream.value(true),
          ),
          p3EmployeesProvider.overrideWith((ref) async => const {}),
          p3AssessmentControllerProvider.overrideWith2((id) => controller),
        ],
        child: const MaterialApp(
          home: P3AssessmentScreen(assessmentId: 'a1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Kirim Penilaian'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Lengkapi sebelum kirim'), findsOneWidget);
    expect(find.text('Skor belum diisi.'), findsWidgets);
    expect(controller.submitCalls, 0);
  });

  testWidgets('disables submit while offline', (tester) async {
    final controller = _FakeP3AssessmentController('a1');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          syncControllerProvider.overrideWith(FakeSyncController.new),
          connectivityOnlineProvider.overrideWith(
            (ref) => Stream.value(false),
          ),
          p3EmployeesProvider.overrideWith((ref) async => const {}),
          p3AssessmentControllerProvider.overrideWith2((id) => controller),
        ],
        child: const MaterialApp(
          home: P3AssessmentScreen(assessmentId: 'a1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Butuh koneksi untuk mengirim.'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Kirim Penilaian'),
    );
    expect(button.onPressed, isNull);
  });
}
