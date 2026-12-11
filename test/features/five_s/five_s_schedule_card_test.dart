import 'package:aims_mobile/features/five_s/widgets/five_s_schedule_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void main() {
  testWidgets('shows area, title, and status', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FiveSScheduleCard(
            schedule: fiveSScheduleSummaryFixture(status: 'scheduled'),
            areaLabel: 'Area Produksi A',
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Area Produksi A'), findsOneWidget);
    expect(find.text('Patroli 5S'), findsOneWidget);
    expect(find.text('Dijadwalkan'), findsOneWidget);
  });
}
