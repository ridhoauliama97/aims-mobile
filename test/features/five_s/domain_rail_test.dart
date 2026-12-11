import 'package:aims_mobile/data/models/five_s_assessment.dart';
import 'package:aims_mobile/features/five_s/widgets/domain_rail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows five domains and selects one', (tester) async {
    final domains = [
      const FiveSDomain(id: 'd1', code: 'SORT', name: 'Sort', sequenceNo: 1),
      const FiveSDomain(
        id: 'd2',
        code: 'SET_IN_ORDER',
        name: 'Set in Order',
        sequenceNo: 2,
      ),
      const FiveSDomain(id: 'd3', code: 'SHINE', name: 'Shine', sequenceNo: 3),
      const FiveSDomain(
        id: 'd4',
        code: 'STANDARDIZE',
        name: 'Standardize',
        sequenceNo: 4,
      ),
      const FiveSDomain(
        id: 'd5',
        code: 'SUSTAIN',
        name: 'Sustain',
        sequenceNo: 5,
      ),
    ];
    var selected = -1;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DomainRail(
            domains: domains,
            activeIndex: 0,
            progressFor: (domain) => (done: 1, total: 5),
            onSelected: (index) => selected = index,
          ),
        ),
      ),
    );

    expect(find.text('Sort'), findsOneWidget);
    expect(find.text('Set in Order'), findsOneWidget);
    expect(find.text('Shine'), findsOneWidget);
    expect(find.text('Standardize'), findsOneWidget);
    expect(find.text('Sustain'), findsOneWidget);

    await tester.ensureVisible(find.text('Shine'));
    await tester.tap(find.text('Shine'));
    expect(selected, 2);
  });
}
