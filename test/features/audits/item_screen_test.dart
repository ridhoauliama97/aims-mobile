import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/audit_execution_repository.dart';
import 'package:aims_mobile/features/audits/item_screen.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _MemoryAuditExecutionRepository extends AuditExecutionRepository {
  _MemoryAuditExecutionRepository(this.execution, AuditCache cache)
    : super(FakeAuditExecutionApi(), cache);

  final AuditExecution execution;

  @override
  Future<AuditExecution?> cached(String executionId) async => execution;

  @override
  Future<AuditExecution> refresh(String executionId) async => execution;
}

void main() {
  late Directory dir;
  late OutboxQueue queue;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-item-screen');
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  Future<void> pumpItem(WidgetTester tester, AuditExecution execution) async {
    final repository = _MemoryAuditExecutionRepository(
      execution,
      AuditCache(LocalStore(dir)),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          auditExecutionRepositoryProvider.overrideWithValue(repository),
          outboxQueueProvider.overrideWithValue(queue),
          syncControllerProvider.overrideWith(FakeSyncController.new),
        ],
        child: const MaterialApp(
          home: ItemScreen(executionId: 'e1', itemId: 'i1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('completed audit item is read-only', (tester) async {
    await pumpItem(tester, executionFixture(status: 'completed'));

    expect(
      find.text('Audit sudah selesai. Checklist hanya dapat dilihat.'),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(
      tester
          .widgetList<OutlinedButton>(find.byType(OutlinedButton))
          .every((button) => button.onPressed == null),
      isTrue,
    );

    await tester.tap(find.text('Tidak sesuai'));
    await tester.pump();
    expect(queue.pendingCount, 0);
  });

  testWidgets('in-progress audit item stays editable', (tester) async {
    await pumpItem(tester, executionFixture());

    expect(
      find.text('Audit sudah selesai. Checklist hanya dapat dilihat.'),
      findsNothing,
    );
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
  });
}
