import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/five_s_cache.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/five_s_repository.dart';
import 'package:aims_mobile/features/five_s/five_s_list_controller.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late FiveSCache cache;
  late FakeFiveSApi api;
  late FiveSRepository repository;
  late OutboxQueue queue;
  late ProviderContainer container;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-5s-list');
    cache = FiveSCache(LocalStore(dir));
    api = FakeFiveSApi();
    repository = FiveSRepository(api, cache);
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    container = ProviderContainer(
      overrides: [
        fiveSRepositoryProvider.overrideWithValue(repository),
        outboxQueueProvider.overrideWithValue(queue),
        syncControllerProvider.overrideWith(FakeSyncController.new),
        currentUserProfileProvider.overrideWithValue(profileWith()),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await dir.delete(recursive: true);
  });

  test('loads cached schedules before the network', () async {
    await cache.saveSchedules(
      PageResult(
        items: [fiveSScheduleSummaryFixture()],
        page: 1,
        pageSize: 50,
        total: 1,
      ),
      append: false,
    );

    final state = await container.read(fiveSListControllerProvider.future);

    expect(state.schedules.single.id, 's1');
    expect(api.listCalls, 0);
  });

  test('refreshes and replaces the cache', () async {
    api.firstPage = PageResult(
      items: [fiveSScheduleSummaryFixture(id: 's2')],
      page: 1,
      pageSize: 50,
      total: 1,
    );
    await container.read(fiveSListControllerProvider.future);

    await container.read(fiveSListControllerProvider.notifier).refresh();
    final state = container.read(fiveSListControllerProvider).value!;

    expect(state.schedules.single.id, 's2');
    final cached = await cache.loadSchedules();
    expect(cached!.items.single.id, 's2');
  });

  test('keeps cached schedules when refresh fails with a network error', () async {
    await cache.saveSchedules(
      PageResult(
        items: [fiveSScheduleSummaryFixture()],
        page: 1,
        pageSize: 50,
        total: 1,
      ),
      append: false,
    );
    await container.read(fiveSListControllerProvider.future);
    api.error = const AppFailure(message: 'offline', isNetwork: true);

    await container.read(fiveSListControllerProvider.notifier).refresh();
    final state = container.read(fiveSListControllerProvider).value!;

    expect(state.schedules.single.id, 's1');
    expect(state.refreshError?.isNetwork, isTrue);
  });

  test('loads more and appends the next page', () async {
    api.firstPage = PageResult(
      items: [fiveSScheduleSummaryFixture(id: 's1')],
      page: 1,
      pageSize: 1,
      total: 2,
    );
    api.nextPage = PageResult(
      items: [fiveSScheduleSummaryFixture(id: 's2')],
      page: 2,
      pageSize: 1,
      total: 2,
    );
    await container.read(fiveSListControllerProvider.future);

    await container.read(fiveSListControllerProvider.notifier).loadMore();
    final state = container.read(fiveSListControllerProvider).value!;

    expect(state.schedules.map((schedule) => schedule.id), ['s1', 's2']);
    expect(state.hasMore, isFalse);
  });

  test('an assessor lists only their schedules', () async {
    await container.read(fiveSListControllerProvider.future);

    expect(api.lastAssessorUserId, 'user-1');
  });

  test('a coordinator lists all schedules in scope', () async {
    final coordinator = ProviderContainer(
      overrides: [
        fiveSRepositoryProvider.overrideWithValue(repository),
        currentUserProfileProvider.overrideWithValue(
          profileWith(roles: ['FIVE_S_COORDINATOR']),
        ),
      ],
    );
    addTearDown(coordinator.dispose);

    await coordinator.read(fiveSListControllerProvider.future);

    expect(api.listCalls, 1);
    expect(api.lastAssessorUserId, isNull);
  });

  test('filters tabs locally', () {
    final schedules = [
      fiveSScheduleSummaryFixture(status: 'scheduled'),
      fiveSScheduleSummaryFixture(status: 'in_progress'),
      fiveSScheduleSummaryFixture(status: 'assessment'),
      fiveSScheduleSummaryFixture(status: 'score_calculation'),
      fiveSScheduleSummaryFixture(status: 'completed'),
      fiveSScheduleSummaryFixture(status: 'gap_evaluated'),
    ];

    expect(
      filterFiveSUpcoming(schedules).map((schedule) => schedule.status),
      ['scheduled'],
    );
    expect(
      filterFiveSRunning(schedules).map((schedule) => schedule.status),
      ['in_progress', 'assessment', 'score_calculation'],
    );
    expect(
      filterFiveSDone(schedules).map((schedule) => schedule.status),
      ['completed', 'gap_evaluated'],
    );
  });
}
