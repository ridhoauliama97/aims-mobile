import 'package:aims_mobile/features/capa/widgets/capa_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void main() {
  testWidgets('shows the source, finding status and audit plan', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CapaCard(
            capa: capaSummaryFixture(
              sourceModule: 'audit',
              findingStatus: 'assigned',
              auditPlanNo: 'AP-2026-0003',
              auditPlanStatus: 'submitted',
            ),
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Sumber: Audit · Temuan: Ditugaskan'), findsOneWidget);
    expect(
      find.text('AP-2026-0003 · Diajukan'),
      findsOneWidget,
    );
  });
}
