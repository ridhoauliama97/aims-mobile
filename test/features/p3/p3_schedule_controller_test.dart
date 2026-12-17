import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/p3_cache.dart';
import 'package:aims_mobile/data/models/p3_schedule.dart';
import 'package:aims_mobile/data/models/workflow_action.dart';
import 'package:aims_mobile/data/repositories/p3_repository.dart';
import 'package:aims_mobile/features/p3/p3_schedule_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _FailRefreshRepository extends P3Repository {
  _FailRefreshRepository(super.api, super.cache);

  @override
  Future<P3ScheduleDetail> refreshSchedule(String id) async {
    throw const AppFailure(message: 'offline');
  }
}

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

  test('schedule transitions a planned schedule and refreshes it', () async {
    final api = FakeP3Api()
      ..detailResult = p3ScheduleDetailFixture(
        status: 'planned',
        actions: const [
          WorkflowAction(
            actionCode: 'schedule',
            name: 'Jadwalkan',
            toStateCode: 'scheduled',
            requiresComment: false,
            requiresEvidence: false,
          ),
        ],
      );
    final repository = P3Repository(api, cache);
    final container = ProviderContainer(
      overrides: [p3RepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await container.read(p3ScheduleControllerProvider('s1').future);
    api.detailResult = p3ScheduleDetailFixture(status: 'scheduled');

    final ok = await container
        .read(p3ScheduleControllerProvider('s1').notifier)
        .scheduleNow();

    expect(ok, isTrue);
    expect(api.scheduleCalls, 1);
    expect(
      container
          .read(p3ScheduleControllerProvider('s1'))
          .value!
          .schedule
          .summary
          .status,
      'scheduled',
    );
  });

  test(
    'verify chains begin_verification and refreshes a submitted schedule',
    () async {
      final api = FakeP3Api()
        ..detailResult = p3ScheduleDetailFixture(
          status: 'submitted',
          assessmentId: 'a1',
          actions: const [
            WorkflowAction(
              actionCode: 'begin_verification',
              name: 'Mulai Verifikasi',
              toStateCode: 'verification',
              requiresComment: false,
              requiresEvidence: false,
            ),
          ],
        )
        ..verifyResult = p3ScheduleDetailFixture(
          status: 'completed',
          assessmentId: 'a1',
        );
      final repository = P3Repository(api, cache);
      final container = ProviderContainer(
        overrides: [p3RepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(p3ScheduleControllerProvider('s1').future);

      final ok = await container
          .read(p3ScheduleControllerProvider('s1').notifier)
          .verify(
            verificationSummary: 'Verifikasi lapangan sesuai standar.',
            effectivenessResult: 'effective',
          );

      expect(ok, isTrue);
      expect(api.beginVerificationCalls, 1);
      expect(api.verifyCalls, 1);
      expect(api.lastEffectivenessResult, 'effective');
      expect(
        container
            .read(p3ScheduleControllerProvider('s1'))
            .value!
            .schedule
            .summary
            .status,
        'completed',
      );
    },
  );

  test('verify partial failure refreshes into verification state', () async {
    final api = FakeP3Api()
      ..detailResult = p3ScheduleDetailFixture(
        status: 'submitted',
        assessmentId: 'a1',
        actions: const [
          WorkflowAction(
            actionCode: 'begin_verification',
            name: 'Mulai Verifikasi',
            toStateCode: 'verification',
            requiresComment: false,
            requiresEvidence: false,
          ),
        ],
      )
      ..verifyError = const AppFailure(
        message: 'Ringkasan verifikasi ditolak.',
      );
    final repository = P3Repository(api, cache);
    final container = ProviderContainer(
      overrides: [p3RepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await container.read(p3ScheduleControllerProvider('s1').future);
    api.detailResult = p3ScheduleDetailFixture(
      status: 'verification',
      assessmentId: 'a1',
      actions: const [
        WorkflowAction(
          actionCode: 'verify',
          name: 'Verifikasi',
          toStateCode: 'completed',
          requiresComment: false,
          requiresEvidence: false,
        ),
        WorkflowAction(
          actionCode: 'reject',
          name: 'Tolak',
          toStateCode: 'in_progress',
          requiresComment: true,
          requiresEvidence: false,
        ),
      ],
    );

    final ok = await container
        .read(p3ScheduleControllerProvider('s1').notifier)
        .verify(
          verificationSummary: 'Verifikasi lapangan sesuai standar.',
          effectivenessResult: 'effective',
        );

    expect(ok, isFalse);
    expect(api.beginVerificationCalls, 1);
    expect(api.verifyCalls, 1);
    final state = container.read(p3ScheduleControllerProvider('s1')).value!;
    expect(state.schedule.summary.status, 'verification');
    expect(state.transitioning, isFalse);
    expect(state.transitionError?.message, 'Ringkasan verifikasi ditolak.');
  });

  test('reject sends a comment and refreshes the schedule', () async {
    final api = FakeP3Api()
      ..detailResult = p3ScheduleDetailFixture(
        status: 'verification',
        assessmentId: 'a1',
        actions: const [
          WorkflowAction(
            actionCode: 'verify',
            name: 'Verifikasi',
            toStateCode: 'completed',
            requiresComment: false,
            requiresEvidence: false,
          ),
          WorkflowAction(
            actionCode: 'reject',
            name: 'Tolak',
            toStateCode: 'in_progress',
            requiresComment: true,
            requiresEvidence: false,
          ),
        ],
      )
      ..rejectResult = p3ScheduleDetailFixture(
        status: 'in_progress',
        assessmentId: 'a1',
      );
    final repository = P3Repository(api, cache);
    final container = ProviderContainer(
      overrides: [p3RepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await container.read(p3ScheduleControllerProvider('s1').future);

    final ok = await container
        .read(p3ScheduleControllerProvider('s1').notifier)
        .reject(comment: 'Perbaiki bukti pengajaran.');

    expect(ok, isTrue);
    expect(api.rejectCalls, 1);
    expect(api.lastRejectComment, contains('Perbaiki'));
    expect(
      container
          .read(p3ScheduleControllerProvider('s1'))
          .value!
          .schedule
          .summary
          .status,
      'in_progress',
    );
  });

  test('canStart only when scheduled and the start action exists', () {
    expect(p3ScheduleDetailFixture(status: 'scheduled').canStart, isTrue);
    expect(p3ScheduleDetailFixture(status: 'in_progress').canStart, isFalse);
  });

  test(
    'start success with a failed refresh disables retry and asks to reload',
    () async {
      await cache.saveSchedule(p3ScheduleDetailFixture(status: 'scheduled'));
      final api = FakeP3Api();
      final repository = _FailRefreshRepository(api, cache);
      final container = ProviderContainer(
        overrides: [p3RepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(p3ScheduleControllerProvider('s1').future);

      final id = await container
          .read(p3ScheduleControllerProvider('s1').notifier)
          .start();

      final state = container.read(p3ScheduleControllerProvider('s1')).value!;
      expect(id, isNull);
      expect(api.startCalls, 1);
      expect(state.startedUnknown, isTrue);
      expect(state.canStart, isFalse);
      expect(
        state.startError!.message,
        'Penilaian dimulai. Muat ulang detail.',
      );
    },
  );
}
