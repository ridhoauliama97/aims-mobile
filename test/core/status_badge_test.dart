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
}
