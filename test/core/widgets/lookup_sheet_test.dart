import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/widgets/lookup_sheet.dart';
import 'package:aims_mobile/data/models/lookup_option.dart';
import 'package:aims_mobile/data/repositories/lookup_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

void main() {
  testWidgets('searches and returns a selection', (tester) async {
    final api = FakeLookupApi()
      ..optionsResult['/users'] = const [
        LookupOption(
          id: 'u1',
          label: 'demo.audit.head — Demo User - Kepala Audit',
          raw: {},
        ),
        LookupOption(
          id: 'u2',
          label: 'demo.5s.assessor — Demo User - Assessor 5S',
          raw: {},
        ),
      ];
    LookupOption? picked;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lookupRepositoryProvider.overrideWithValue(LookupRepository(api)),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    picked = await showLookupSheet(
                      context,
                      path: '/users',
                      title: 'Pilih auditor',
                    );
                  },
                  child: const Text('Buka'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih auditor'), findsOneWidget);
    expect(find.textContaining('demo.audit.head'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '5s');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.textContaining('demo.audit.head'), findsNothing);
    expect(find.textContaining('demo.5s.assessor'), findsOneWidget);
    expect(api.lastOptionQuery, '5s');

    await tester.tap(find.textContaining('demo.5s.assessor'));
    await tester.pumpAndSettle();

    expect(picked?.id, 'u2');
  });

  testWidgets('shows an empty state when the search finds nothing', (
    tester,
  ) async {
    final api = FakeLookupApi()
      ..optionsResult['/users'] = const [
        LookupOption(id: 'u1', label: 'demo.audit.head', raw: {}),
      ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lookupRepositoryProvider.overrideWithValue(LookupRepository(api)),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showLookupSheet(
                    context,
                    path: '/users',
                    title: 'Pilih auditor',
                  ),
                  child: const Text('Buka'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'tidak-ada');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada hasil.'), findsOneWidget);
  });
}
