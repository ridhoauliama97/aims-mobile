import 'package:aims_mobile/core/widgets/scrollable_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _ShrinkablePage extends StatefulWidget {
  const _ShrinkablePage({required this.node});

  final FocusNode node;

  @override
  State<_ShrinkablePage> createState() => _ShrinkablePageState();
}

class _ShrinkablePageState extends State<_ShrinkablePage> {
  double height = 520;

  void shrink() => setState(() => height = 300);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          SizedBox(
            height: height,
            child: ScrollablePage(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  TextField(focusNode: widget.node),
                  const SizedBox(height: 400),
                ],
              ),
            ),
          ),
          TextButton(onPressed: shrink, child: const Text('shrink')),
        ],
      ),
    );
  }
}

void main() {
  testWidgets('a text field inside ScrollablePage receives taps', (tester) async {
    final controller = TextEditingController();
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScrollablePage(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                const SizedBox(height: 40),
                TextField(controller: controller, focusNode: node),
                const SizedBox(height: 40),
                TextField(controller: TextEditingController()),
                const SizedBox(height: 1200),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    expect(node.hasFocus, isTrue);
  });

  testWidgets('keeps text field focus when the viewport shrinks', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(MaterialApp(home: _ShrinkablePage(node: node)));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(node.hasFocus, isTrue);
    expect(find.byType(Scrollbar), findsNothing);

    await tester.tap(find.text('shrink'));
    await tester.pumpAndSettle();

    expect(node.hasFocus, isTrue);
    expect(find.byType(Scrollbar), findsOneWidget);
  });
}
