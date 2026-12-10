import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/repositories/audit_execution_repository.dart';
import 'package:aims_mobile/features/audits/checklist_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late AuditCache cache;
  late FakeAuditExecutionApi api;
  late ProviderContainer container;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-checklist');
    cache = AuditCache(LocalStore(dir));
    api = FakeAuditExecutionApi();
    final repository = AuditExecutionRepository(api, cache);
    container = ProviderContainer(
      overrides: [auditExecutionRepositoryProvider.overrideWithValue(repository)],
    );
  });

  tearDown(() async {
    container.dispose();
    await dir.delete(recursive: true);
  });

  test('uses the cached execution before the network', () async {
    await cache.saveExecution(executionFixture());

    final state = await container.read(checklistControllerProvider('e1').future);

    expect(state.answered, 1);
    expect(state.total, 2);
    expect(state.progress, 0.5);
    expect(state.sections.map((section) => section.title), ['Kepemimpinan', 'Operasi']);
    expect(api.calls, 0);
  });

  test('refresh updates the execution from the network', () async {
    api.result = executionFixture();

    final state = await container.read(checklistControllerProvider('e1').future);

    expect(api.calls, 1);
    expect(state.execution.id, 'e1');
    final cached = await cache.loadExecution('e1');
    expect(cached?.id, 'e1');
  });

  test('refresh falls back to the cache on a network error', () async {
    await cache.saveExecution(executionFixture());
    await container.read(checklistControllerProvider('e1').future);
    api.error = const AppFailure(message: 'offline', isNetwork: true);

    await container.read(checklistControllerProvider('e1').notifier).refresh();
    final state = container.read(checklistControllerProvider('e1')).value!;

    expect(state.execution.items.length, 2);
    expect(state.refreshError?.isNetwork, isTrue);
  });
}
