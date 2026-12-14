import 'package:aims_mobile/core/widgets/mobile_page_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows the eyebrow, title, and description at 1.3x', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MobilePageHeader(
            eyebrow: 'AUDIT INTERNAL',
            title: 'Audit Internal',
            description: 'Rencana, jadwal, dan tim audit.',
          ),
        ),
      ),
    );

    expect(find.text('AUDIT INTERNAL'), findsOneWidget);
    expect(find.text('Audit Internal'), findsOneWidget);
    expect(find.text('Rencana, jadwal, dan tim audit.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps an optional action beside the title', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MobilePageHeader(
            title: 'Temuan',
            action: FilledButton(onPressed: () {}, child: const Text('Buat')),
          ),
        ),
      ),
    );

    expect(find.text('Temuan'), findsOneWidget);
    expect(find.text('Buat'), findsOneWidget);
  });
}
