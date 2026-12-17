import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/models/lookup_option.dart';
import 'package:aims_mobile/data/repositories/finding_repository.dart';
import 'package:aims_mobile/data/repositories/lookup_repository.dart';
import 'package:aims_mobile/features/capa/finding_edit_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

Future<(FakeFindingApi, LookupRepository)> pumpEdit(WidgetTester tester) async {
  final api = FakeFindingApi()
    ..detailResult = findingDetailFixture()
    ..updateResult = findingFixture(title: 'Judul baru');
  final lookupApi = FakeLookupApi()
    ..optionsResult['/finding-types'] = const [
      LookupOption(id: 'type-1', label: 'Nonconformity', raw: {}),
    ]
    ..optionsResult['/finding-classifications'] = const [
      LookupOption(id: 'class-1', label: 'Major', raw: {}),
    ];
  final lookups = LookupRepository(lookupApi);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        findingRepositoryProvider.overrideWithValue(FindingRepository(api)),
        lookupRepositoryProvider.overrideWithValue(lookups),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const FindingEditScreen(findingId: 'f1'),
                  ),
                ),
                child: const Text('Buka edit'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka edit'));
  await tester.pumpAndSettle();
  return (api, lookups);
}

void main() {
  testWidgets('edits a finding and clears empty optional fields to null', (
    tester,
  ) async {
    final (api, _) = await pumpEdit(tester);

    expect(
      tester
          .widget<TextField>(find.byKey(const Key('finding-edit-title')))
          .controller!
          .text,
      'Log shift belum lengkap',
    );
    await tester.enterText(
      find.byKey(const Key('finding-edit-title')),
      'Judul baru',
    );
    await tester.enterText(
      find.byKey(const Key('finding-edit-description')),
      'Deskripsi baru',
    );
    await tester.enterText(find.byType(TextField).at(2), '');
    await tester.enterText(find.byType(TextField).at(3), '');
    await tester.enterText(find.byType(TextField).at(4), '');
    await tester.enterText(find.byType(TextField).at(5), '');
    await tester.enterText(find.byType(TextField).at(6), '');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(api.updateCalls, 1);
    expect(api.lastUpdate!['title'], 'Judul baru');
    expect(api.lastUpdate!['description'], 'Deskripsi baru');
    expect(api.lastUpdate!['condition_found'], isNull);
    expect(api.lastUpdate!['criteria'], isNull);
    expect(api.lastUpdate!['cause_summary'], isNull);
    expect(api.lastUpdate!['impact'], isNull);
    expect(api.lastUpdate!['recommendation'], isNull);
    expect(api.lastUpdate!['due_date'], '2026-12-20');
    expect(find.text('Buka edit'), findsOneWidget);
  });

  testWidgets('requires a title and description before updating', (
    tester,
  ) async {
    final (api, _) = await pumpEdit(tester);

    await tester.enterText(find.byKey(const Key('finding-edit-title')), '');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(api.updateCalls, 0);
    expect(find.text('Judul dan deskripsi wajib diisi.'), findsOneWidget);
  });

  testWidgets('saves selected finding type and classification', (tester) async {
    final (api, _) = await pumpEdit(tester);

    await tester.tap(find.byKey(const Key('finding-edit-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nonconformity'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('finding-edit-classification')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Major'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(api.updateCalls, 1);
    expect(api.lastUpdate!['finding_type_id'], 'type-1');
    expect(api.lastUpdate!['finding_classification_id'], 'class-1');
  });
}
