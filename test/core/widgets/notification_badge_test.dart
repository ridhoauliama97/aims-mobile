import 'package:aims_mobile/core/widgets/notification_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders numeric badge and caps at 99+', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              NotificationCountBadge(count: 3, showNotch: true),
              NotificationCountBadge(count: 120),
              NotificationCountBadge(count: 0),
            ],
          ),
        ),
      ),
    );
    expect(find.text('3'), findsOneWidget);
    expect(find.text('99+'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });
}
