import 'package:aims_mobile/core/widgets/scrollable_page.dart';
import 'package:aims_mobile/core/widgets/sticky_action_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpPage(WidgetTester tester, double height, {Widget? footer}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ScrollablePage(
          stickyFooter: footer,
          child: SizedBox(height: height),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('does not show a scrollbar or cue when the content fits', (tester) async {
    await pumpPage(tester, 200);

    expect(find.byType(Scrollbar), findsNothing);
    expect(find.text('Gulir'), findsNothing);
  });

  testWidgets('shows a scrollbar and cue when the content overflows', (tester) async {
    await pumpPage(tester, 1200);

    expect(find.byType(Scrollbar), findsOneWidget);
    expect(find.text('Gulir'), findsOneWidget);
  });

  testWidgets('hides the cue after scrolling', (tester) async {
    await pumpPage(tester, 1200);

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -80));
    await tester.pumpAndSettle();

    expect(find.text('Gulir'), findsNothing);
  });

  testWidgets('keeps the sticky footer visible', (tester) async {
    await pumpPage(
      tester,
      1200,
      footer: const StickyActionBar(
        child: SizedBox(height: 48, child: Text('Simpan')),
      ),
    );

    expect(find.text('Simpan'), findsOneWidget);
  });
}
