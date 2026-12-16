import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/five_s_cache.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/five_s_repository.dart';
import 'package:aims_mobile/features/five_s/five_s_schedule_controller.dart';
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
    dir = await Directory.systemTemp.createTemp('aims-5s-schedule');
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
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await dir.delete(recursive: true);
  });

  test('start refreshes the schedule and returns the assessment id', () async {
    api.detailResult = fiveSScheduleFixture(status: 'scheduled');
    api.startResult = fiveSScheduleFixture(
      status: 'in_progress',
      assessmentId: 'ae1',
    );
    final state = await container
        .read(fiveSScheduleControllerProvider('s1').future);
    expect(state.schedule.canStart, isTrue);

    final id = await container
        .read(fiveSScheduleControllerProvider('s1').notifier)
        .start();

    expect(id, 'ae1');
    expect(api.startCalls, 1);
    expect(
      container.read(fiveSScheduleControllerProvider('s1')).value!.schedule.status,
      'in_progress',
    );
  });

  test('scheduleNow transitions a planned schedule and refreshes it', () async {
    api.detailResult = fiveSScheduleFixture(status: 'planned');
    await container.read(fiveSScheduleControllerProvider('s1').future);
    expect(
      container.read(fiveSScheduleControllerProvider('s1')).value!.canSchedule,
      isTrue,
    );
    api.detailResult = fiveSScheduleFixture(status: 'scheduled');

    final ok = await container
        .read(fiveSScheduleControllerProvider('s1').notifier)
        .scheduleNow();

    expect(ok, isTrue);
    expect(api.scheduleCalls, 1);
  });

  test('complete sends verification fields and refreshes the schedule', () async {
    api.detailResult = fiveSScheduleFixture(
      status: 'score_calculation',
      assessmentId: 'ae1',
    );
    api.completeResult = fiveSScheduleFixture(
      status: 'completed',
      assessmentId: 'ae1',
    );
    await container.read(fiveSScheduleControllerProvider('s1').future);

    final ok = await container
        .read(fiveSScheduleControllerProvider('s1').notifier)
        .complete(
          verificationSummary: 'Verifikasi lapangan selesai dan sesuai.',
          effectivenessResult: 'effective',
        );

    expect(ok, isTrue);
    expect(api.completeCalls, 1);
    expect(api.lastVerificationSummary, contains('Verifikasi'));
    expect(api.lastEffectivenessResult, 'effective');
    expect(
      container.read(fiveSScheduleControllerProvider('s1')).value!.schedule.status,
      'completed',
    );
  });

  test('evaluateGaps transitions a completed schedule', () async {
    api.detailResult = fiveSScheduleFixture(
      status: 'completed',
      assessmentId: 'ae1',
    );
    api.evaluateGapsResult = fiveSScheduleFixture(
      status: 'gap_evaluated',
      assessmentId: 'ae1',
    );
    await container.read(fiveSScheduleControllerProvider('s1').future);
    expect(
      container
          .read(fiveSScheduleControllerProvider('s1'))
          .value!
          .canEvaluateGaps,
      isTrue,
    );

    final ok = await container
        .read(fiveSScheduleControllerProvider('s1').notifier)
        .evaluateGaps();

    expect(ok, isTrue);
    expect(api.evaluateGapsCalls, 1);
    expect(
      container.read(fiveSScheduleControllerProvider('s1')).value!.schedule.status,
      'gap_evaluated',
    );
  });

  test('start keeps the schedule and exposes the failure when offline', () async {
    api.detailResult = fiveSScheduleFixture(status: 'scheduled');
    api.startError = const AppFailure(message: 'offline', isNetwork: true);
    await container.read(fiveSScheduleControllerProvider('s1').future);

    final id = await container
        .read(fiveSScheduleControllerProvider('s1').notifier)
        .start();

    expect(id, isNull);
    expect(
      container
          .read(fiveSScheduleControllerProvider('s1'))
          .value!
          .startError
          ?.isNetwork,
      isTrue,
    );
  });
}
