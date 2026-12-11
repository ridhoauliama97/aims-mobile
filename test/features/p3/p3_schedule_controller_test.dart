import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/p3_cache.dart';
import 'package:aims_mobile/data/repositories/p3_repository.dart';
import 'package:aims_mobile/features/p3/p3_schedule_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late P3Cache cache;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-p3-schedule');
    cache = P3Cache(LocalStore(dir));
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('start refreshes the schedule and returns the assessment id', () async {
    final api = FakeP3Api()
      ..detailResult = p3ScheduleDetailFixture(status: 'scheduled')
      ..startResult = p3ScheduleDetailFixture(
        status: 'in_progress',
        assessmentId: 'a1',
      );
    final repository = P3Repository(api, cache);
    final container = ProviderContainer(
      overrides: [p3RepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await container.read(p3ScheduleControllerProvider('s1').future);

    final id = await container
        .read(p3ScheduleControllerProvider('s1').notifier)
        .start();

    expect(id, 'a1');
    expect(api.startCalls, 1);
  });

  test('start failure keeps the schedule and sets an error', () async {
    final api = FakeP3Api()
      ..detailResult = p3ScheduleDetailFixture(status: 'scheduled')
      ..startError = const AppFailure(message: 'Tidak berhak');
    final repository = P3Repository(api, cache);
    final container = ProviderContainer(
      overrides: [p3RepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await container.read(p3ScheduleControllerProvider('s1').future);

    final id = await container
        .read(p3ScheduleControllerProvider('s1').notifier)
        .start();

    expect(id, isNull);
    expect(
      container
          .read(p3ScheduleControllerProvider('s1'))
          .value!
          .startError!
          .message,
      'Tidak berhak',
    );
  });

  test('canStart only when scheduled and the start action exists', () {
    expect(p3ScheduleDetailFixture(status: 'scheduled').canStart, isTrue);
    expect(p3ScheduleDetailFixture(status: 'in_progress').canStart, isFalse);
  });
}
