import 'package:aims_mobile/data/models/capa_detail.dart';
import 'package:aims_mobile/features/capa/capa_detail_controller.dart';
import 'package:aims_mobile/features/capa/widgets/capa_plan_form.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void main() {
  test('capaCanUpdate follows the profile permission', () {
    expect(
      capaCanUpdate(
        SessionAuthenticated(profile: profileFixture),
      ),
      isTrue,
    );
    expect(
      capaCanUpdate(const SessionUnauthenticated()),
      isFalse,
    );
    expect(
      capaCanUpdate(SessionAuthenticated(profile: secondProfileFixture)),
      isFalse,
    );
  });

  testWidgets('typing description saves after the debounce', (tester) async {
    final updates = <CapaFieldUpdate>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CapaPlanForm(
            detail: capaDetailFixture(),
            editable: true,
            onChanged: updates.add,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(1), 'Baru');
    expect(updates, isEmpty);
    await tester.pump(const Duration(milliseconds: 600));

    expect(updates, hasLength(1));
    expect(updates.single.toJson(), {'description': 'Baru'});
  });

  testWidgets('flushes a pending edit when the form is removed', (tester) async {
    final updates = <CapaFieldUpdate>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CapaPlanForm(
            detail: capaDetailFixture(),
            editable: true,
            onChanged: updates.add,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(1), 'Baru');
    await tester.pump();
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));

    expect(
      updates.map((update) => update.toJson()['description']),
      contains('Baru'),
    );
  });

  testWidgets('an empty title shows an error and emits nothing', (tester) async {
    final updates = <CapaFieldUpdate>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CapaPlanForm(
            detail: capaDetailFixture(),
            editable: true,
            onChanged: updates.add,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).first, '');
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Judul wajib diisi.'), findsOneWidget);
    expect(updates, isEmpty);
  });

  testWidgets('read-only disables the plan fields', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CapaPlanForm(
            detail: capaDetailFixture(),
            editable: false,
            onChanged: (_) {},
          ),
        ),
      ),
    );

    final title = tester.widget<TextFormField>(
      find.byType(TextFormField).first,
    );
    expect(title.enabled, isFalse);
  });
}
