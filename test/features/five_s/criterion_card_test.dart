import 'package:aims_mobile/features/five_s/widgets/criterion_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void main() {
  testWidgets('observation hides score and conformity', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CriterionCard(
            item: fiveSItemFixture(),
            stage: FiveSStage.observation,
            pending: false,
            failed: false,
            onChanged: (_) {},
            onRetry: () {},
            onDiscard: () {},
            evidence: const SizedBox(),
          ),
        ),
      ),
    );
    expect(find.text('Catatan pengamatan'), findsOneWidget);
    expect(find.text('Skor'), findsNothing);
    expect(find.text('Hasil kesesuaian'), findsNothing);
  });
}
