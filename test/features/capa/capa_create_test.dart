import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/capa_cache.dart';
import 'package:aims_mobile/data/repositories/capa_repository.dart';
import 'package:aims_mobile/features/capa/capa_create_screen.dart';
import 'package:aims_mobile/features/capa/capa_list_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _FakeCapaListController extends CapaListController {
  int refreshCalls = 0;

  @override
  Future<CapaListState> build() async =>
      const CapaListState(items: [], total: 0, page: 1);

  @override
  Future<void> refresh({bool silent = false}) async {
    refreshCalls += 1;
  }
}

Future<({FakeCapaApi api, _FakeCapaListController controller})> pumpCreate(
  WidgetTester tester,
) async {
  final dir = Directory.systemTemp.createTempSync('aims-capa-create');
  addTearDown(() => dir.delete(recursive: true));
  final api = FakeCapaApi()..createCapaResult = capaSummaryFixture();
  final controller = _FakeCapaListController();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        capaRepositoryProvider.overrideWithValue(
          CapaRepository(api, CapaCache(LocalStore(dir))),
        ),
        capaListControllerProvider.overrideWith(() => controller),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CapaCreateScreen(findingId: 'f1'),
                  ),
                ),
                child: const Text('Buka form'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka form'));
  await tester.pumpAndSettle();
  return (api: api, controller: controller);
}

void main() {
  testWidgets('creates a CAPA and an optional root cause', (tester) async {
    final result = await pumpCreate(tester);

    await tester.enterText(
      find.byKey(const Key('capa-title')),
      'Perbaiki log shift',
    );
    await tester.enterText(
      find.byKey(const Key('capa-root-cause')),
      'Standar shift belum diperbarui.',
    );
    await tester.enterText(
      find.byKey(const Key('capa-root-cause-method')),
      '5 Why',
    );

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(result.api.createCapaCalls, 1);
    expect(result.api.createCapaFindingId, 'f1');
    expect(result.api.lastCreateCapaPayload!['title'], 'Perbaiki log shift');
    expect(result.api.lastCreateCapaPayload!['action_type'], 'Corrective');
    expect(
      result.api.lastCreateCapaPayload!['planned_start'],
      hasLength(10),
    );
    expect(result.api.lastCreateCapaPayload!['due_date'], hasLength(10));
    expect(result.api.rootCauseCalls, 1);
    expect(
      result.api.lastRootCause!['cause_description'],
      'Standar shift belum diperbarui.',
    );
    expect(result.api.lastRootCause!['method'], '5 Why');
    expect(result.controller.refreshCalls, 1);
    expect(find.text('Buka form'), findsOneWidget);
  });

  testWidgets('requires a title before creating', (tester) async {
    final result = await pumpCreate(tester);

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(result.api.createCapaCalls, 0);
    expect(
      find.text('Judul dan jenis tindakan wajib diisi.'),
      findsOneWidget,
    );
  });

  testWidgets('retries a failed root cause without creating a second CAPA', (
    tester,
  ) async {
    final result = await pumpCreate(tester);
    result.api.rootCauseError = const AppFailure(
      message: 'Jaringan putus',
    );

    await tester.enterText(
      find.byKey(const Key('capa-title')),
      'Perbaiki log shift',
    );
    await tester.enterText(
      find.byKey(const Key('capa-root-cause')),
      'Standar belum diperbarui.',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(result.api.createCapaCalls, 1);
    expect(result.api.rootCauseCalls, 1);
    expect(find.textContaining('CAPA sudah dibuat'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    result.api.rootCauseError = null;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(result.api.createCapaCalls, 1);
    expect(result.api.rootCauseCalls, 2);
    expect(result.controller.refreshCalls, 1);
    expect(find.text('Buka form'), findsOneWidget);
  });
}
