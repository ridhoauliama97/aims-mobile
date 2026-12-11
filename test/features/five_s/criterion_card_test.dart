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

  testWidgets('scoring shows score and conformity', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CriterionCard(
            item: fiveSItemFixture(),
            stage: FiveSStage.scoring,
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
    expect(find.text('Skor'), findsOneWidget);
    expect(find.text('Hasil kesesuaian'), findsOneWidget);
  });

  testWidgets('not applicable shows the justification field', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CriterionCard(
            item: fiveSItemFixture(conformity: 'not_applicable'),
            stage: FiveSStage.scoring,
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
    expect(find.text('Alasan tidak berlaku'), findsOneWidget);
  });

  testWidgets('a failed item shows retry and discard', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CriterionCard(
            item: fiveSItemFixture(),
            stage: FiveSStage.observation,
            pending: true,
            failed: true,
            onChanged: (_) {},
            onRetry: () {},
            onDiscard: () {},
            evidence: const SizedBox(),
          ),
        ),
      ),
    );
    expect(find.text('Gagal disinkronkan.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Buang'), findsOneWidget);
  });
}
