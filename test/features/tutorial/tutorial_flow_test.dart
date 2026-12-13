import 'package:aims_mobile/features/tutorial/tutorial_content.dart';
import 'package:aims_mobile/features/tutorial/tutorial_keys.dart';
import 'package:aims_mobile/features/tutorial/widgets/tutorial_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:showcaseview/showcaseview.dart';

void main() {
  testWidgets('shows the overlay and finishes on Selesai', (tester) async {
    final keys = TutorialKeys();
    var finishes = 0;
    final showcase = ShowcaseView.register(onFinish: () => finishes += 1);
    addTearDown(showcase.unregister);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Showcase.withWidget(
              key: keys.chart,
              container: TutorialCard(
                step: tutorialSteps.last,
                onNext: () => ShowcaseView.get().next(),
                onSkip: () => ShowcaseView.get().dismiss(),
              ),
              child: const Text('target'),
            ),
          ),
        ),
      ),
    );

    ShowcaseView.get().startShowCase([keys.chart]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('05 / 05'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);

    await tester.tap(find.text('Selesai'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(finishes, 1);
    expect(find.text('Status pekerjaan'), findsNothing);
  });
}
