import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/capa_cache.dart';
import 'package:aims_mobile/data/models/capa_detail.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/capa_repository.dart';
import 'package:aims_mobile/features/capa/capa_detail_controller.dart';
import 'package:aims_mobile/features/capa/widgets/capa_due_date_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late CapaCache cache;
  late OutboxQueue queue;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-capa-due');
    cache = CapaCache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('changeDueDate calls the API and refreshes the detail', () async {
    await cache.saveDetail(capaDetailFixture());
    final api = FakeCapaApi()
      ..updateResult = capaSummaryFixture()
      ..detailResult = capaDetailFixture(withDueDate: true);
    final container = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
        outboxQueueProvider.overrideWithValue(queue),
      ],
    );
    addTearDown(container.dispose);
    await container.read(capaDetailControllerProvider('c1').future);

    final ok = await container
        .read(capaDetailControllerProvider('c1').notifier)
        .changeDueDate(DateTime.utc(2026, 12, 20), 'Perpanjangan');

    expect(ok, isTrue);
    expect(api.dueDateCalls, 1);
  });

  test('a due date error is displayed', () async {
    await cache.saveDetail(capaDetailFixture());
    final api = FakeCapaApi()
      ..dueDateError = const AppFailure(message: 'frozen', statusCode: 409);
    final container = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
        outboxQueueProvider.overrideWithValue(queue),
      ],
    );
    addTearDown(container.dispose);
    await container.read(capaDetailControllerProvider('c1').future);

    final ok = await container
        .read(capaDetailControllerProvider('c1').notifier)
        .changeDueDate(DateTime.utc(2026, 12, 20), 'Perpanjangan');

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

  test('due date history shows both dates, reason, and changed date', () {
    final widgets = capaDueDateHistoryWidgets([
      CapaDueDateChange(
        id: 'd1',
        previousDueDate: DateTime.utc(2026, 11, 30),
        newDueDate: DateTime.utc(2026, 12, 20),
        reason: 'Perpanjangan',
        changedAt: DateTime.utc(2026, 12, 11),
      ),
    ]);
    final text = (widgets.single as Padding).child! as Text;
    expect(
      text.data,
      '30 Nov 2026 → 20 Des 2026 · Perpanjangan · 11 Des 2026',
    );
  });

  testWidgets('due date dialog requires a reason', (tester) async {
    ({DateTime dueDate, String reason})? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await showCapaDueDateDialog(
                  context,
                  current: DateTime.utc(2026, 12, 20),
                );
              },
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(find.text('Alasan wajib diisi.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Perpanjangan');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(result?.reason, 'Perpanjangan');
    expect(result?.dueDate, DateTime.utc(2026, 12, 20));
  });
}
