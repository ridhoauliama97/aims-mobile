import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/models/audit_plan_draft.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/repositories/audit_plan_repository.dart';
import 'package:aims_mobile/features/audits/audit_detail_controller.dart';
import 'package:aims_mobile/features/audits/audit_list_controller.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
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
      overrides: [
        auditPlanRepositoryProvider.overrideWithValue(repository),
        currentUserProfileProvider.overrideWithValue(profileWith()),
      ],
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

  test('scheduled audit exposes reschedule and cancel actions', () async {
    api.detailResult = detailFixture(
      status: 'scheduled',
      actions: ['start', 'reschedule', 'cancel'],
    );
    final state = await container.read(
      auditDetailControllerProvider('p1').future,
    );

    expect(state.canReschedule, isTrue);
    expect(state.canCancel, isTrue);
    expect(state.canSchedule, isFalse);
  });

  test('schedule saves a schedule and transitions a planned audit', () async {
    api.detailResult = detailFixture(status: 'planned', actions: ['schedule']);
    await container.read(auditDetailControllerProvider('p1').future);
    api.detailResult = detailFixture(status: 'scheduled', actions: ['start']);

    final ok = await container
        .read(auditDetailControllerProvider('p1').notifier)
        .schedule(
          AuditScheduleDraft(
            scheduledStart: DateTime(2026, 12, 17, 8),
            scheduledEnd: DateTime(2026, 12, 17, 12),
          ),
        );

    expect(ok, isTrue);
    expect(api.schedules, 1);
    expect(api.transitions, ['schedule']);
    expect(
      container.read(auditDetailControllerProvider('p1')).value!.canStart,
      isTrue,
    );
  });

  test('a failed schedule transition retries without adding a duplicate schedule', () async {
    api.detailResult = detailFixture(status: 'planned', actions: ['schedule']);
    await container.read(auditDetailControllerProvider('p1').future);
    final draft = AuditScheduleDraft(
      scheduledStart: DateTime(2026, 12, 17, 8),
      scheduledEnd: DateTime(2026, 12, 17, 12),
    );
    api.transitionErrors['schedule'] = const AppFailure(
      message: 'Jadwal gagal dikonfirmasi.',
    );

    final first = await container
        .read(auditDetailControllerProvider('p1').notifier)
        .schedule(draft);
    expect(first, isFalse);
    expect(api.schedules, 1);

    api.transitionErrors.remove('schedule');
    api.detailResult = detailFixture(status: 'scheduled', actions: ['start']);
    final retry = await container
        .read(auditDetailControllerProvider('p1').notifier)
        .schedule(draft);
    expect(retry, isTrue);
    expect(api.schedules, 1);
    expect(api.transitions, ['schedule', 'schedule']);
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

  test('a start whose request failed after the server applied it recovers execution', () async {
    api.detailResult = detailFixture();
    await container.read(auditDetailControllerProvider('p1').future);
    api.detailResult = detailFixture(
      status: 'in_progress',
      withExecution: true,
      actions: ['submit'],
    );
    api.startError = const AppFailure(message: 'network error', isNetwork: true);

    final executionId = await container
        .read(auditDetailControllerProvider('p1').notifier)
        .start(versionId: 'v1');

    expect(executionId, 'e1');
    final state = container.read(auditDetailControllerProvider('p1')).value!;
    expect(state.plan.execution?.id, 'e1');
    expect(state.startError, isNull);
  });

  test('checklist picker auto-selects only a single published template', () {
    expect(autoSelectedVersion([templateFixture('a')]), 'v1');
    expect(autoSelectedVersion([templateFixture('a'), templateFixture('b')]), isNull);
    expect(autoSelectedVersion([templateFixture('a', versionId: null)]), isNull);
  });

  test('a draft plan exposes the plan approval action', () async {
    api.detailResult = detailFixture(status: 'draft', actions: ['plan']);
    final state = await container.read(
      auditDetailControllerProvider('p1').future,
    );

    expect(state.canPlan, isTrue);
    expect(state.canStart, isFalse);
  });

  test('a completed audit exposes close only to close permission', () async {
    api.detailResult = detailFixture(status: 'completed', actions: ['close']);
    final state = await container.read(
      auditDetailControllerProvider('p1').future,
    );

    expect(state.canClose, isTrue);
    expect(state.canSubmit, isFalse);
  });

  test('transition calls the API and refetches the detail', () async {
    api.detailResult = detailFixture(status: 'draft', actions: ['plan']);
    await container.read(auditDetailControllerProvider('p1').future);
    api.detailResult = detailFixture(status: 'planned', actions: ['schedule']);

    final ok = await container
        .read(auditDetailControllerProvider('p1').notifier)
        .transition('plan');

    expect(ok, isTrue);
    expect(api.transitions, ['plan']);
    final state = container.read(auditDetailControllerProvider('p1')).value!;
    expect(state.canSchedule, isTrue);
    expect(state.transitioning, isFalse);
  });

  test('a failed transition keeps the plan and exposes the server message', () async {
    api.detailResult = detailFixture(status: 'draft', actions: ['plan']);
    await container.read(auditDetailControllerProvider('p1').future);
    api.transitionError = const AppFailure(
      message: 'Transisi tidak diizinkan.',
      statusCode: 403,
    );

    final ok = await container
        .read(auditDetailControllerProvider('p1').notifier)
        .transition('plan');

    expect(ok, isFalse);
    final state = container.read(auditDetailControllerProvider('p1')).value!;
    expect(state.plan.summary.status, 'draft');
    expect(state.transitionError?.message, 'Transisi tidak diizinkan.');
  });

  test('a successful start refreshes the audit list', () async {
    api.detailResult = detailFixture();
    api.startResult = detailFixture(
      status: 'in_progress',
      withExecution: true,
      actions: ['submit'],
    );
    api.firstPage = PageResult(
      items: [planFixture('p1', status: 'scheduled')],
      page: 1,
      pageSize: 50,
      total: 1,
    );
    await container.read(auditListControllerProvider.future);
    await container.read(auditDetailControllerProvider('p1').future);
    api.firstPage = PageResult(
      items: [planFixture('p1', status: 'in_progress')],
      page: 1,
      pageSize: 50,
      total: 1,
    );

    await container
        .read(auditDetailControllerProvider('p1').notifier)
        .start(versionId: 'v1');

    final list = container.read(auditListControllerProvider).value!;
    expect(list.plans.single.status, 'in_progress');
  });
}
