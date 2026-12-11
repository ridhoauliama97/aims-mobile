import 'package:aims_mobile/data/models/p3_item.dart';
import 'package:aims_mobile/features/p3/widgets/p3_criterion_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void main() {
  testWidgets('read-only disables score and text fields', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: P3CriterionCard(
            item: p3ItemFixture(score: 4, conformity: 'conforming'),
            editable: false,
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

    final score = tester.widget<TextFormField>(
      find.byType(TextFormField).first,
    );
    expect(score.enabled, isFalse);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('typing saves after the debounce without leaving the field', (
    tester,
  ) async {
    final updates = <P3ItemUpdate>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: P3CriterionCard(
            item: p3ItemFixture(),
            editable: true,
            pending: false,
            failed: false,
            onChanged: updates.add,
            onRetry: () {},
            onDiscard: () {},
            evidence: const SizedBox(),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(1), 'Baru');
    expect(updates, isEmpty);
    await tester.pump(const Duration(milliseconds: 600));

    expect(updates, hasLength(1));
    expect(updates.single.toJson(), {'remarks': 'Baru'});
  });

  testWidgets('an invalid score reports the invalid state', (tester) async {
    final flags = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: P3CriterionCard(
            item: p3ItemFixture(),
            editable: true,
            pending: false,
            failed: false,
            onChanged: (_) {},
            onRetry: () {},
            onDiscard: () {},
            evidence: const SizedBox(),
            onInvalidChanged: flags.add,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).first, '9');
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Skor harus 0–5.'), findsOneWidget);
    expect(flags, contains(true));
  });

  testWidgets('a failed item shows retry and discard', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: P3CriterionCard(
            item: p3ItemFixture(),
            editable: true,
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

  testWidgets('reports validity on mount and after correction', (tester) async {
    final flags = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: P3CriterionCard(
            item: p3ItemFixture(),
            editable: true,
            pending: false,
            failed: false,
            onChanged: (_) {},
            onRetry: () {},
            onDiscard: () {},
            evidence: const SizedBox(),
            onInvalidChanged: flags.add,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(flags, contains(false));

    await tester.enterText(find.byType(TextFormField).first, '9');
    await tester.pump(const Duration(milliseconds: 600));
    expect(flags.last, isTrue);

    await tester.enterText(find.byType(TextFormField).first, '4');
    await tester.pump(const Duration(milliseconds: 600));
    expect(flags.last, isFalse);
  });
}
