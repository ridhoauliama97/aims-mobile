import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/capa_cache.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/capa_repository.dart';
import 'package:aims_mobile/features/capa/capa_detail_controller.dart';
import 'package:aims_mobile/features/capa/widgets/capa_root_causes_card.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late CapaCache cache;
  late OutboxQueue queue;
  late ProviderContainer container;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-capa-root');
    cache = CapaCache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
  });

  tearDown(() async {
    container.dispose();
    await dir.delete(recursive: true);
  });

  ProviderContainer makeContainer(FakeCapaApi api) {
    final value = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
        outboxQueueProvider.overrideWithValue(queue),
        syncControllerProvider.overrideWith(FakeSyncController.new),
      ],
    );
    return value;
  }

  test('addRootCause calls the API and refreshes the detail', () async {
    await cache.saveDetail(capaDetailFixture());
    final api = FakeCapaApi()
      ..detailResult = capaDetailFixture(withRootCause: true)
      ..rootCauseResult = capaRootCauseFixture();
    container = makeContainer(api);
    await container.read(capaDetailControllerProvider('c1').future);

    final ok = await container
        .read(capaDetailControllerProvider('c1').notifier)
        .addRootCause('Tidak ada PIC', method: '5 Why', isPrimary: true);

    expect(ok, isTrue);
    expect(api.rootCauseCalls, 1);
    expect(
      container
          .read(capaDetailControllerProvider('c1'))
          .value!
          .detail
          .rootCauses,
      isNotEmpty,
    );
  });

  test('addRootCause error is displayed', () async {
    await cache.saveDetail(capaDetailFixture());
    final api = FakeCapaApi()
      ..rootCauseError = const AppFailure(message: 'frozen', statusCode: 409);
    container = makeContainer(api);
    await container.read(capaDetailControllerProvider('c1').future);

    final ok = await container
        .read(capaDetailControllerProvider('c1').notifier)
        .addRootCause('Tidak ada PIC');

    expect(ok, isFalse);
    expect(
      container
          .read(capaDetailControllerProvider('c1'))
          .value!
          .actionError!
          .message,
      'frozen',
    );
  });

  test('updateRootCause calls the API and refreshes the detail', () async {
    await cache.saveDetail(capaDetailFixture(withRootCause: true));
    final api = FakeCapaApi()
      ..detailResult = capaDetailFixture(withRootCause: true);
    container = makeContainer(api);
    await container.read(capaDetailControllerProvider('c1').future);

    final ok = await container
        .read(capaDetailControllerProvider('c1').notifier)
        .updateRootCause(
          'r1',
          'Akar masalah baru',
          method: 'Fishbone',
          isPrimary: true,
        );

    expect(ok, isTrue);
    expect(api.updateRootCauseCalls, 1);
    expect(api.lastUpdateRootCauseId, 'r1');
    expect(api.lastUpdateRootCause, {
      'cause_description': 'Akar masalah baru',
      'method': 'Fishbone',
      'is_primary': true,
    });
  });

  testWidgets('add dialog validates and returns the root cause', (tester) async {
    final added = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CapaRootCausesCard(
            rootCauses: const [],
            enabled: true,
            onAdd: (description, {method, isPrimary = false}) async {
              added.add(description);
              return true;
            },
            onDelete: (_) async => true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(find.text('Akar masalah wajib diisi.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Tidak ada PIC');
    await tester.tap(find.text('Penyebab utama'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(added, ['Tidak ada PIC']);
  });

  testWidgets('edit asks for a new cause and returns the changes', (
    tester,
  ) async {
    final edited = <({String id, String description, String? method, bool primary})>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CapaRootCausesCard(
            rootCauses: [capaRootCauseFixture()],
            enabled: true,
            onAdd: (_, {method, isPrimary = false}) async => true,
            onEdit: (id, description, {method, isPrimary = false}) async {
              edited.add((
                id: id,
                description: description,
                method: method,
                primary: isPrimary,
              ));
              return true;
            },
            onDelete: (_) async => true,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Ubah akar masalah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Akar masalah baru');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(edited.single.id, 'r1');
    expect(edited.single.description, 'Akar masalah baru');
    expect(edited.single.primary, isTrue);
  });

  testWidgets('delete asks for confirmation', (tester) async {
    final deleted = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CapaRootCausesCard(
            rootCauses: [capaRootCauseFixture()],
            enabled: true,
            onAdd: (_, {method, isPrimary = false}) async => true,
            onDelete: (id) async {
              deleted.add(id);
              return true;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Hapus akar masalah'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus akar masalah?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(deleted, isEmpty);

    await tester.tap(find.byTooltip('Hapus akar masalah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(deleted, ['r1']);
  });

  testWidgets('disabled card shows the connection message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CapaRootCausesCard(
            rootCauses: const [],
            enabled: false,
            disabledMessage: 'Butuh koneksi untuk mengubah akar masalah.',
            onAdd: (_, {method, isPrimary = false}) async => false,
            onDelete: (_) async => false,
          ),
        ),
      ),
    );
    expect(
      find.text('Butuh koneksi untuk mengubah akar masalah.'),
      findsOneWidget,
    );
    final button = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Tambah'),
    );
    expect(button.onPressed, isNull);
  });
}
