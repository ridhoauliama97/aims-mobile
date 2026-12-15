import 'package:aims_mobile/app/theme.dart';
import 'package:aims_mobile/core/widgets/status_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('status badge shows the label and a status dot', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: StatusBadge(status: 'completed')),
      ),
    );
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.byKey(const Key('status-dot')), findsOneWidget);
  });

  test('closed is red and labelled Ditutup', () {
    expect(statusLabel('closed'), 'Ditutup');
    expect(statusColor('closed'), AimsColors.nonComply);
  });
}
