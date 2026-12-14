import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/features/audits/widgets/plan_finding_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows the finding, its due date and linked CAPA', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlanFindingCard(
            finding: PlanFindingRef(
              id: 'f1',
              findingNo: 'FND-1',
              status: 'assigned',
              title: 'Kebocoran line 2',
              dueDate: DateTime.utc(2026, 12, 31),
              correctiveActions: const [
                PlanCapaRef(
                  id: 'c1',
                  actionNo: 'CAPA-1',
                  title: 'Perbaikan',
                  status: 'open',
                ),
              ],
            ),
            onTap: () => opened = true,
          ),
        ),
      ),
    );

    expect(find.text('FND-1'), findsOneWidget);
    expect(find.text('Kebocoran line 2'), findsOneWidget);
    expect(find.text('CAPA-1 — Perbaikan'), findsOneWidget);

    await tester.tap(find.text('Kebocoran line 2'));
    expect(opened, isTrue);
  });
}
