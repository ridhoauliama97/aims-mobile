import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/p3_cache.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/repositories/p3_repository.dart';
import 'package:aims_mobile/features/p3/p3_list_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-p3-list');
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('groups statuses into the three tabs', () {
    expect(
      filterP3Upcoming([p3ScheduleSummaryFixture(status: 'scheduled')]),
      hasLength(1),
    );
    expect(
      filterP3Upcoming([p3ScheduleSummaryFixture(status: 'planned')]),
      hasLength(1),
    );
    expect(
      filterP3Running([p3ScheduleSummaryFixture(status: 'in_progress')]),
      hasLength(1),
    );
    expect(
      filterP3Running([p3ScheduleSummaryFixture(status: 'submitted')]),
      hasLength(1),
    );
    expect(
      filterP3Running([p3ScheduleSummaryFixture(status: 'verification')]),
      hasLength(1),
    );
    expect(
      filterP3Done([p3ScheduleSummaryFixture(status: 'completed')]),
      hasLength(1),
    );
    expect(
      filterP3Done([p3ScheduleSummaryFixture(status: 'submitted')]),
      isEmpty,
    );
  });

  test('uses the cache first and refreshes from the API', () async {
    final cache = P3Cache(LocalStore(dir));
    await cache.saveSchedules(
      PageResult(
        items: [p3ScheduleSummaryFixture(status: 'scheduled')],
        page: 1,
        pageSize: 50,
        total: 1,
      ),
      append: false,
    );
    final api = FakeP3Api()
      ..firstPage = PageResult(
        items: [p3ScheduleSummaryFixture(status: 'completed')],
        page: 1,
        pageSize: 50,
        total: 1,
      );
    final repository = P3Repository(api, cache);
    final container = ProviderContainer(
      overrides: [
        p3RepositoryProvider.overrideWithValue(repository),
        currentUserProfileProvider.overrideWithValue(profileWith()),
      ],
    );
    addTearDown(container.dispose);

    final state = await container.read(p3ListControllerProvider.future);
    expect(state.schedules.single.status, 'scheduled');

    await container.read(p3ListControllerProvider.notifier).refresh();
    expect(
      container.read(p3ListControllerProvider).value!.schedules.single.status,
      'completed',
    );
    expect(api.lastAssessorUserId, 'user-1');
  });

  test('a coordinator lists all schedules in scope', () async {
    final cache = P3Cache(LocalStore(dir));
    final api = FakeP3Api();
    final repository = P3Repository(api, cache);
    final container = ProviderContainer(
      overrides: [
        p3RepositoryProvider.overrideWithValue(repository),
        currentUserProfileProvider.overrideWithValue(
          profileWith(roles: ['P3_COORDINATOR']),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(p3ListControllerProvider.future);

    expect(api.listCalls, 1);
    expect(api.lastAssessorUserId, isNull);
  });

  test('loads the next page without duplicates', () async {
    final cache = P3Cache(LocalStore(dir));
    final api = FakeP3Api()
      ..firstPage = PageResult(
        items: [p3ScheduleSummaryFixture()],
        page: 1,
        pageSize: 50,
        total: 2,
      )
      ..nextPage = PageResult(
        items: [p3ScheduleSummaryFixture(id: 's2')],
        page: 2,
        pageSize: 50,
        total: 2,
      );
    final repository = P3Repository(api, cache);
    final container = ProviderContainer(
      overrides: [
        p3RepositoryProvider.overrideWithValue(repository),
        currentUserProfileProvider.overrideWithValue(profileWith()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(p3ListControllerProvider.future);
    await container.read(p3ListControllerProvider.notifier).loadMore();

    expect(
      container.read(p3ListControllerProvider).value!.schedules,
      hasLength(2),
    );
  });
}
