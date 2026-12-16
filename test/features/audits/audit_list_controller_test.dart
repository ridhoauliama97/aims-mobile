import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/repositories/audit_plan_repository.dart';
import 'package:aims_mobile/features/audits/audit_list_controller.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late AuditCache cache;
  late FakeAuditPlanApi api;
  late AuditPlanRepository repository;
  late ProviderContainer container;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-list');
    cache = AuditCache(LocalStore(dir));
    api = FakeAuditPlanApi();
    repository = AuditPlanRepository(api, cache);
    container = ProviderContainer(
      overrides: [
        auditPlanRepositoryProvider.overrideWithValue(repository),
        currentUserProfileProvider.overrideWithValue(profileWith()),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await dir.delete(recursive: true);
  });

  test('loads cached plans before the network', () async {
    await cache.savePlans(
      PageResult(items: [planFixture('p1')], page: 1, pageSize: 50, total: 1),
      append: false,
    );

    final state = await container.read(auditListControllerProvider.future);

    expect(state.plans.single.id, 'p1');
    expect(api.listCalls, 0);
  });

  test('refreshes and replaces the cache', () async {
    api.firstPage = PageResult(
      items: [planFixture('p2')],
      page: 1,
      pageSize: 50,
      total: 1,
    );
    await container.read(auditListControllerProvider.future);

    await container.read(auditListControllerProvider.notifier).refresh();
    final state = container.read(auditListControllerProvider).value!;

    expect(state.plans.single.id, 'p2');
    final cached = await cache.loadPlans();
    expect(cached!.items.single.id, 'p2');
  });

  test('keeps cached plans when refresh fails with a network error', () async {
    await cache.savePlans(
      PageResult(items: [planFixture('p1')], page: 1, pageSize: 50, total: 1),
      append: false,
    );
    await container.read(auditListControllerProvider.future);
    api.error = const AppFailure(message: 'offline', isNetwork: true);

    await container.read(auditListControllerProvider.notifier).refresh();
    final state = container.read(auditListControllerProvider).value!;

    expect(state.plans.single.id, 'p1');
    expect(state.refreshError?.isNetwork, isTrue);
  });

  test('loads more and appends the next page', () async {
    api.firstPage = PageResult(
      items: [planFixture('p1')],
      page: 1,
      pageSize: 1,
      total: 2,
    );
    api.nextPage = PageResult(
      items: [planFixture('p2')],
      page: 2,
      pageSize: 1,
      total: 2,
    );
    await container.read(auditListControllerProvider.future);

    await container.read(auditListControllerProvider.notifier).loadMore();
    final state = container.read(auditListControllerProvider).value!;

    expect(state.plans.map((plan) => plan.id), ['p1', 'p2']);
    expect(state.hasMore, isFalse);
  });

  test('an auditor lists only their plans', () async {
    await container.read(auditListControllerProvider.future);

    expect(api.lastMine, isTrue);
  });

  test('an audit manager lists all plans in scope', () async {
    final manager = ProviderContainer(
      overrides: [
        auditPlanRepositoryProvider.overrideWithValue(repository),
        currentUserProfileProvider.overrideWithValue(
          profileWith(roles: ['AUDIT_MANAGER']),
        ),
      ],
    );
    addTearDown(manager.dispose);

    await manager.read(auditListControllerProvider.future);
    expect(api.lastMine, isFalse);

    await manager.read(auditListControllerProvider.notifier).refresh();
    expect(api.lastMine, isFalse);
  });

  test('filters tabs locally', () {
    final plans = [
      planFixture('a', status: 'planned'),
      planFixture('b', status: 'rescheduled'),
      planFixture('c', status: 'in_progress'),
      planFixture('d', status: 'closed'),
      planFixture('e', status: 'verification'),
      planFixture('f', status: 'draft'),
      planFixture('g', status: 'scheduled'),
      planFixture('h', status: 'submitted'),
      planFixture('i', status: 'completed'),
      planFixture('j', status: 'cancelled'),
    ];

    expect(filterUpcoming(plans).map((plan) => plan.id), ['a', 'b', 'f', 'g']);
    expect(filterRunning(plans).map((plan) => plan.id), ['c']);
    expect(filterDone(plans).map((plan) => plan.id), ['d', 'i', 'j']);
  });
}
