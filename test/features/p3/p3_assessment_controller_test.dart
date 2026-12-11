import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/p3_cache.dart';
import 'package:aims_mobile/data/models/p3_item.dart';
import 'package:aims_mobile/data/outbox/outbox_operation.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/p3_repository.dart';
import 'package:aims_mobile/features/p3/p3_assessment_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late P3Cache cache;
  late OutboxQueue queue;
  late ProviderContainer container;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-p3-assessment');
    cache = P3Cache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    container = ProviderContainer(
      overrides: [
        p3RepositoryProvider.overrideWithValue(P3Repository(FakeP3Api(), cache)),
        outboxQueueProvider.overrideWithValue(queue),
        syncControllerProvider.overrideWith(FakeSyncController.new),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await dir.delete(recursive: true);
  });

  test('saveItem updates the visible state, queues, and caches', () async {
    await cache.saveAssessment(p3AssessmentFixture());
    await container.read(p3AssessmentControllerProvider('a1').future);

    await container
        .read(p3AssessmentControllerProvider('a1').notifier)
        .saveItem('i1', P3ItemUpdate.score(4));

    final state = container.read(p3AssessmentControllerProvider('a1')).value!;
    expect(state.assessment.items.first.score, 4);
    final op = queue.operations.single;
    expect(op.module, OutboxModule.p3);
    expect(op.payload, {'score': 4});
    expect((await cache.loadAssessment('a1'))!.items.first.score, 4);
  });

  test('refresh keeps local values while the outbox is pending', () async {
    await cache.saveAssessment(
      p3AssessmentFixture().withItem(p3ItemFixture(score: 4)),
    );
    await queue.enqueueP3Item('a1', 'i1', {'score': 4});
    final api = FakeP3Api()..assessmentResult = p3AssessmentFixture();
    container.dispose();
    container = ProviderContainer(
      overrides: [
        p3RepositoryProvider.overrideWithValue(P3Repository(api, cache)),
        outboxQueueProvider.overrideWithValue(queue),
        syncControllerProvider.overrideWith(FakeSyncController.new),
      ],
    );
    await container.read(p3AssessmentControllerProvider('a1').future);

    await container
        .read(p3AssessmentControllerProvider('a1').notifier)
        .refresh();

    expect(
      container
          .read(p3AssessmentControllerProvider('a1'))
          .value!
          .assessment
          .items
          .first
          .score,
      4,
    );
    expect(api.assessmentCalls, 0);
  });

  test('submit succeeds, marks submitted, and refreshes scores', () async {
    await cache.saveAssessment(p3AssessmentFixture(complete: true));
    final api = FakeP3Api()
      ..assessmentResult = p3AssessmentFixture(
        status: 'submitted',
        complete: true,
      );
    container.dispose();
    container = ProviderContainer(
      overrides: [
        p3RepositoryProvider.overrideWithValue(P3Repository(api, cache)),
        outboxQueueProvider.overrideWithValue(queue),
      ],
    );
    await container.read(p3AssessmentControllerProvider('a1').future);

    final ok = await container
        .read(p3AssessmentControllerProvider('a1').notifier)
        .submit();

    expect(ok, isTrue);
    expect(api.submitCalls, 1);
    expect(
      container
          .read(p3AssessmentControllerProvider('a1'))
          .value!
          .assessment
          .status,
      'submitted',
    );
  });

  test('submit is refused while items are incomplete', () async {
    await cache.saveAssessment(p3AssessmentFixture());
    container.dispose();
    container = ProviderContainer(
      overrides: [
        p3RepositoryProvider.overrideWithValue(P3Repository(FakeP3Api(), cache)),
        outboxQueueProvider.overrideWithValue(queue),
      ],
    );
    await container.read(p3AssessmentControllerProvider('a1').future);

    final ok = await container
        .read(p3AssessmentControllerProvider('a1').notifier)
        .submit();

    expect(ok, isFalse);
  });

  test('submit server error is displayed', () async {
    await cache.saveAssessment(p3AssessmentFixture(complete: true));
    final api = FakeP3Api()
      ..submitError = const AppFailure(
        message: 'Scoring is not configured',
        statusCode: 409,
      );
    container.dispose();
    container = ProviderContainer(
      overrides: [
        p3RepositoryProvider.overrideWithValue(P3Repository(api, cache)),
        outboxQueueProvider.overrideWithValue(queue),
      ],
    );
    await container.read(p3AssessmentControllerProvider('a1').future);

    final ok = await container
        .read(p3AssessmentControllerProvider('a1').notifier)
        .submit();

    expect(ok, isFalse);
    expect(
      container
          .read(p3AssessmentControllerProvider('a1'))
          .value!
          .submitError!
          .message,
      'Scoring is not configured',
    );
  });

  test('submit success with a failed refetch stays submitted', () async {
    await cache.saveAssessment(p3AssessmentFixture(complete: true));
    final api = FakeP3Api()
      ..assessmentError = const AppFailure(message: 'offline');
    container.dispose();
    container = ProviderContainer(
      overrides: [
        p3RepositoryProvider.overrideWithValue(P3Repository(api, cache)),
        outboxQueueProvider.overrideWithValue(queue),
      ],
    );
    await container.read(p3AssessmentControllerProvider('a1').future);

    final ok = await container
        .read(p3AssessmentControllerProvider('a1').notifier)
        .submit();

    final state = container
        .read(p3AssessmentControllerProvider('a1'))
        .value!;
    expect(ok, isTrue);
    expect(state.assessment.status, 'submitted');
    expect(
      state.submitRefreshError!.message,
      'Penilaian terkirim. Muat ulang untuk melihat skor.',
    );
  });
}
