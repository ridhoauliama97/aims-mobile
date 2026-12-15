import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/repositories/audit_plan_repository.dart';
import 'package:aims_mobile/features/audits/audit_detail_controller.dart';
import 'package:aims_mobile/features/audits/submit_guard.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late FakeAuditPlanApi api;
  late ProviderContainer container;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-submit');
    api = FakeAuditPlanApi();
    final repository = AuditPlanRepository(api, AuditCache(LocalStore(dir)));
    container = ProviderContainer(
      overrides: [auditPlanRepositoryProvider.overrideWithValue(repository)],
    );
  });

  tearDown(() async {
    container.dispose();
    for (var attempt = 0; attempt < 5; attempt++) {
      try {
        await dir.delete(recursive: true);
        return;
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
    await dir.delete(recursive: true);
  });

  test('submit is blocked while the outbox has pending operations', () {
    final result = SubmitGuard.canSubmit(execution: executionFixture(), pendingCount: 2);

    expect(result.allowed, isFalse);
    expect(result.pending, 2);
    expect(result.reason, contains('Sinkronkan'));
  });

  test('submit is allowed with unanswered items and reports the count', () {
    final result = SubmitGuard.canSubmit(execution: executionFixture(), pendingCount: 0);

    expect(result.allowed, isTrue);
    expect(result.unanswered, 1);
  });

  test('submit calls the transition and refreshes detail', () async {
    api.detailResult = detailFixture(
      status: 'in_progress',
      withExecution: true,
      actions: ['submit'],
    );
    api.submitResult = detailFixture(
      status: 'submitted',
      withExecution: true,
      actions: [],
    );
    await container.read(auditDetailControllerProvider('p1').future);

    final saved = await container
        .read(auditDetailControllerProvider('p1').notifier)
        .submit(comment: 'Selesai');

    expect(saved, isTrue);
    expect(api.submitCalls, 1);
    final state = container.read(auditDetailControllerProvider('p1')).value!;
    expect(state.plan.summary.status, 'submitted');
    expect(state.canSubmit, isFalse);
  });

  test('a 400 requiring all answers is surfaced', () async {
    api.detailResult = detailFixture(
      status: 'in_progress',
      withExecution: true,
      actions: ['submit'],
    );
    api.submitError = const AppFailure(
      message: '3 checklist item(s) are not answered yet',
      statusCode: 400,
    );
    await container.read(auditDetailControllerProvider('p1').future);

    final saved = await container
        .read(auditDetailControllerProvider('p1').notifier)
        .submit(comment: 'Selesai');

    expect(saved, isFalse);
    final state = container.read(auditDetailControllerProvider('p1')).value!;
    expect(state.submitError?.message, contains('not answered'));
  });
}
