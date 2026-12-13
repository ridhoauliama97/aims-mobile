import 'package:aims_mobile/features/tutorial/tutorial_content.dart';
import 'package:aims_mobile/features/tutorial/widgets/tutorial_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpCard(
  WidgetTester tester,
  TutorialStep step, {
  VoidCallback? onNext,
  VoidCallback? onSkip,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: TutorialCard(
          step: step,
          onNext: onNext ?? () {},
          onSkip: onSkip ?? () {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the counter and Lanjut on step 1', (tester) async {
    var next = 0;
    await pumpCard(tester, tutorialSteps.first, onNext: () => next += 1);

    expect(find.text('01 / 05'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    expect(next, 1);
  });

  testWidgets('shows Selesai on the last step', (tester) async {
    var finished = 0;
    await pumpCard(tester, tutorialSteps.last, onNext: () => finished += 1);

    expect(find.text('05 / 05'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);

    await tester.tap(find.text('Selesai'));
    expect(finished, 1);
  });

  testWidgets('Lewati calls the skip callback', (tester) async {
    var skipped = 0;
    await pumpCard(tester, tutorialSteps.first, onSkip: () => skipped += 1);

    await tester.tap(find.text('Lewati'));
    expect(skipped, 1);
  });
}
