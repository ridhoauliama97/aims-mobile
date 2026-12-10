import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/repositories/audit_plan_repository.dart';
import 'package:aims_mobile/features/audits/audit_detail_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late FakeAuditPlanApi api;
  late ProviderContainer container;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-detail');
    api = FakeAuditPlanApi();
    final repository = AuditPlanRepository(api, AuditCache(LocalStore(dir)));
    container = ProviderContainer(
      overrides: [auditPlanRepositoryProvider.overrideWithValue(repository)],
    );
  });

  tearDown(() async {
    container.dispose();
    await dir.delete(recursive: true);
  });

  test('start is available only when actions contain start and no execution exists', () async {
    api.detailResult = detailFixture();
    final state = await container.read(auditDetailControllerProvider('p1').future);

    expect(state.canStart, isTrue);
  });

  test('start is hidden when the plan is only planned', () async {
    api.detailResult = detailFixture(status: 'planned', actions: []);
    final state = await container.read(auditDetailControllerProvider('p1').future);

    expect(state.canStart, isFalse);
  });

  test('start calls the API, refetches detail, and returns the execution id', () async {
    api.detailResult = detailFixture();
    api.startResult = detailFixture(
      status: 'in_progress',
      withExecution: true,
      actions: ['submit'],
    );
    await container.read(auditDetailControllerProvider('p1').future);

    final executionId = await container
        .read(auditDetailControllerProvider('p1').notifier)
        .start(versionId: 'v1');

    expect(executionId, 'e1');
    expect(api.startCalls, 1);
    final state = container.read(auditDetailControllerProvider('p1')).value!;
    expect(state.canStart, isFalse);
    expect(state.plan.execution?.id, 'e1');
  });

  test('a failed start exposes the server message', () async {
    api.detailResult = detailFixture();
    api.startError = const AppFailure(
      message: 'Checklist tidak cocok dengan standar program audit ini.',
      statusCode: 400,
    );
    await container.read(auditDetailControllerProvider('p1').future);

    final executionId = await container
        .read(auditDetailControllerProvider('p1').notifier)
        .start(versionId: 'v1');

    expect(executionId, isNull);
    final state = container.read(auditDetailControllerProvider('p1')).value!;
    expect(state.startError?.message, contains('tidak cocok'));
  });

  test('checklist picker auto-selects only a single published template', () {
    expect(autoSelectedVersion([templateFixture('a')]), 'v1');
    expect(autoSelectedVersion([templateFixture('a'), templateFixture('b')]), isNull);
    expect(autoSelectedVersion([templateFixture('a', versionId: null)]), isNull);
  });
}
