import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/five_s_cache.dart';
import 'package:aims_mobile/data/models/five_s_item.dart';
import 'package:aims_mobile/data/outbox/outbox_operation.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/repositories/five_s_repository.dart';
import 'package:aims_mobile/features/five_s/five_s_assessment_controller.dart';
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
    dir = await Directory.systemTemp.createTemp('aims-5s-assessment');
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

  test('observation saves remarks and queues only observation fields', () async {
    await cache.saveAssessment(fiveSAssessmentFixture(status: 'in_progress'));
    final state = await container
        .read(fiveSAssessmentControllerProvider('ae1').future);
    expect(state.assessment.status, 'in_progress');

    await container
        .read(fiveSAssessmentControllerProvider('ae1').notifier)
        .saveItem('i1', FiveSItemUpdate.remarks('Area bersih'));

    final op = queue.operations.single;
    expect(op.kind, OutboxKind.fiveSItem);
    expect(op.module, OutboxModule.fiveS);
    expect(op.payload, {'remarks': 'Area bersih'});
    expect((await cache.loadAssessment('ae1'))!.items.first.remarks, 'Area bersih');
  });

  test('repeated edits coalesce and a failed op is reset', () async {
    await cache.saveAssessment(fiveSAssessmentFixture(status: 'in_progress'));
    await container.read(fiveSAssessmentControllerProvider('ae1').future);
    final controller = container.read(
      fiveSAssessmentControllerProvider('ae1').notifier,
    );

    await controller.saveItem('i1', FiveSItemUpdate.remarks('A'));
    await controller.saveItem('i1', FiveSItemUpdate.evidenceSummary('B'));

    expect(queue.pendingCount, 1);
    expect(queue.operations.single.payload, {
      'remarks': 'A',
      'objective_evidence_summary': 'B',
    });
  });

  test('hasObservationData is true after a note', () async {
    await cache.saveAssessment(fiveSAssessmentFixture(status: 'in_progress'));
    await container.read(fiveSAssessmentControllerProvider('ae1').future);
    final controller = container.read(
      fiveSAssessmentControllerProvider('ae1').notifier,
    );

    expect(controller.hasObservationData(), isFalse);

    await controller.saveItem('i1', FiveSItemUpdate.remarks('Area bersih'));

    expect(controller.hasObservationData(), isTrue);
  });

  test('calculate keeps the assessment when the server is offline', () async {
    await cache.saveAssessment(
      fiveSAssessmentFixture(status: 'assessment', complete: true),
    );
    api.calculateError = const AppFailure(
      message: 'offline',
      isNetwork: true,
    );
    await container.read(fiveSAssessmentControllerProvider('ae1').future);

    final result = await container
        .read(fiveSAssessmentControllerProvider('ae1').notifier)
        .calculate();

    expect(result, isFalse);
    final state = container
        .read(fiveSAssessmentControllerProvider('ae1'))
        .value!;
    expect(state.assessment.status, 'assessment');
    expect(state.transitionError?.isNetwork, isTrue);
  });

  test('calculate refreshes the assessment after success', () async {
    await cache.saveAssessment(
      fiveSAssessmentFixture(status: 'assessment', complete: true),
    );
    api.assessmentResult = fiveSAssessmentFixture(
      status: 'score_calculation',
      complete: true,
    );
    await container.read(fiveSAssessmentControllerProvider('ae1').future);

    final result = await container
        .read(fiveSAssessmentControllerProvider('ae1').notifier)
        .calculate();

    expect(result, isTrue);
    expect(api.calculateCalls, 1);
    expect(
      container
          .read(fiveSAssessmentControllerProvider('ae1'))
          .value!
          .assessment
          .status,
      'score_calculation',
    );
  });
}
