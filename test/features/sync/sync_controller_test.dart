import 'dart:async';
import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/app/providers.dart';
import 'package:aims_mobile/core/connectivity/connectivity_monitor.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/cache/five_s_cache.dart';
import 'package:aims_mobile/data/cache/capa_cache.dart';
import 'package:aims_mobile/data/cache/p3_cache.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/repositories/capa_repository.dart';
import 'package:aims_mobile/data/repositories/capa_evidence_repository.dart';
import 'package:aims_mobile/features/capa/widgets/capa_evidence_strip.dart';
import 'package:aims_mobile/data/repositories/five_s_evidence_repository.dart';
import 'package:aims_mobile/data/repositories/five_s_repository.dart';
import 'package:aims_mobile/data/repositories/p3_evidence_repository.dart';
import 'package:aims_mobile/data/repositories/p3_repository.dart';
import 'package:aims_mobile/features/p3/widgets/p3_evidence_strip.dart';
import 'package:aims_mobile/data/media/media_storage.dart';
import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/models/capa_detail.dart';
import 'package:aims_mobile/data/outbox/outbox_operation.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/outbox/sync_engine.dart';
import 'package:aims_mobile/features/five_s/five_s_assessment_controller.dart';
import 'package:aims_mobile/features/capa/capa_detail_controller.dart';
import 'package:aims_mobile/features/p3/p3_assessment_controller.dart';
import 'package:aims_mobile/features/five_s/widgets/five_s_evidence_strip.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _FakeConnectivity implements ConnectivityMonitor {
  final controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onOnline => controller.stream;

  @override
  Future<bool> isOnline() async => true;
}

class _BlockingEngine extends SyncEngine {
  _BlockingEngine({
    required super.queue,
    required super.executionApi,
    required super.cache,
  });

  final completer = Completer<void>();

  @override
  Future<SyncOutcome> flush({bool Function()? shouldContinue}) async {
    await completer.future;
    for (final operation in queue.operations.toList()) {
      await queue.remove(operation.id);
    }
    return const SyncOutcome(status: SyncStatus.done);
  }
}

class _NoopEngine extends SyncEngine {
  _NoopEngine({
    required super.queue,
    required super.executionApi,
    required super.cache,
  });

  @override
  Future<SyncOutcome> flush({bool Function()? shouldContinue}) async =>
      const SyncOutcome(status: SyncStatus.idle);
}

class _ChangedFiveSEngine extends SyncEngine {
  _ChangedFiveSEngine({
    required super.queue,
    required super.executionApi,
    required super.cache,
  });

  @override
  Future<SyncOutcome> flush({bool Function()? shouldContinue}) async =>
      const SyncOutcome(
        status: SyncStatus.done,
        changedFiveSAssessmentIds: {'ae1'},
      );
}

class _RemovingEngine extends SyncEngine {
  _RemovingEngine({
    required super.queue,
    required super.executionApi,
    required super.cache,
  });

  @override
  Future<SyncOutcome> flush({bool Function()? shouldContinue}) async {
    for (final operation in queue.operations.toList()) {
      await queue.remove(operation.id);
    }
    return const SyncOutcome(status: SyncStatus.done);
  }
}

class _ThrowingEngine extends SyncEngine {
  _ThrowingEngine({
    required super.queue,
    required super.executionApi,
    required super.cache,
  });

  @override
  Future<SyncOutcome> flush({bool Function()? shouldContinue}) async {
    throw StateError('boom');
  }
}

void main() {
  late Directory dir;
  late AuditCache cache;
  late OutboxQueue queue;
  late _FakeConnectivity monitor;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-sync-controller');
    cache = AuditCache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    monitor = _FakeConnectivity();
  });

  tearDown(() async {
    await monitor.controller.close();
    await dir.delete(recursive: true);
  });

  ProviderContainer containerWith(
    SyncEngine engine, {
    MediaStorage? media,
    FiveSRepository? fiveSRepository,
    FiveSCache? fiveSCache,
    FiveSEvidenceRepository? fiveSEvidenceRepository,
    P3Repository? p3Repository,
    P3Cache? p3Cache,
    P3EvidenceRepository? p3EvidenceRepository,
    CapaRepository? capaRepository,
    CapaCache? capaCache,
    CapaEvidenceRepository? capaEvidenceRepository,
  }) {
    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(
          InMemorySessionStore(initialProfile: profileFixture.toJson()),
        ),
        authApiProvider.overrideWithValue(FakeAuthApi()..profile = profileFixture),
        currentUserIdProvider.overrideWithValue('user-1'),
        outboxQueueProvider.overrideWithValue(queue),
        auditCacheProvider.overrideWithValue(cache),
        fiveSRepositoryProvider.overrideWithValue(fiveSRepository),
        if (fiveSEvidenceRepository != null)
          fiveSEvidenceRepositoryProvider.overrideWithValue(
            fiveSEvidenceRepository,
          ),
        p3ApiProvider.overrideWithValue(FakeP3Api()),
        p3EvidenceApiProvider.overrideWithValue(FakeP3EvidenceApi()),
        p3CacheProvider.overrideWithValue(
          p3Cache ?? P3Cache(LocalStore(dir)),
        ),
        p3RepositoryProvider.overrideWithValue(
          p3Repository ??
              P3Repository(FakeP3Api(), p3Cache ?? P3Cache(LocalStore(dir))),
        ),
        if (p3EvidenceRepository != null)
          p3EvidenceRepositoryProvider.overrideWithValue(
            p3EvidenceRepository,
          ),
        capaApiProvider.overrideWithValue(FakeCapaApi()),
        capaEvidenceApiProvider.overrideWithValue(FakeCapaEvidenceApi()),
        capaCacheProvider.overrideWithValue(
          capaCache ?? CapaCache(LocalStore(dir)),
        ),
        capaRepositoryProvider.overrideWithValue(
          capaRepository ??
              CapaRepository(
                FakeCapaApi(),
                capaCache ?? CapaCache(LocalStore(dir)),
              ),
        ),
        if (capaEvidenceRepository != null)
          capaEvidenceRepositoryProvider.overrideWithValue(
            capaEvidenceRepository,
          ),
        if (fiveSCache != null) fiveSCacheProvider.overrideWithValue(fiveSCache),
        connectivityMonitorProvider.overrideWithValue(monitor),
        syncEngineProvider.overrideWithValue(engine),
        if (media != null) mediaStorageProvider.overrideWithValue(media),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('pending is published from the queue before the flush completes', () async {
    final engine = _BlockingEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(engine);
    await queue.enqueueRespond('e1', 'i1', 'comply', null);

    final flush = container.read(syncControllerProvider.notifier).syncNow();
    await Future<void>.delayed(Duration.zero);

    final running = container.read(syncControllerProvider);
    expect(running.syncing, isTrue);
    expect(running.pending, 1);

    engine.completer.complete();
    await flush;

    expect(container.read(syncControllerProvider).syncing, isFalse);
    expect(container.read(syncControllerProvider).pending, 0);
  });

  test('discarding a respond reverts the cache and removes dependent media', () async {
    final media = MediaStorage(dir);
    final photo = File('${dir.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
    await cache.saveExecution(executionFixture());
    await queue.enqueueRespond('e1', 'i1', 'non_comply', null);
    await queue.enqueueEvidence(
      'e1',
      'i1',
      mediaPath: photo.path,
      fileName: 'photo.jpg',
      contentType: 'image/jpeg',
      idempotencyKey: 'key-1',
    );
    final engine = _NoopEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(engine, media: media);
    final respond = queue.operations.firstWhere(
      (operation) => operation.kind == OutboxKind.respond,
    );

    await container.read(syncControllerProvider.notifier).discard(respond);

    expect(queue.pendingCount, 0);
    final cached = await cache.loadExecution('e1');
    expect(cached!.items.first.response, isNull);
    expect(photo.existsSync(), isFalse);
  });

  test('discarding a respond edit restores the previous cached response', () async {
    final original = executionFixture();
    await cache.saveExecution(
      original.withResponse(
        'i1',
        const AuditResponse(
          id: 'local-1',
          response: 'non_comply',
          remarks: 'Baru',
          respondedAt: null,
        ),
      ),
    );
    await queue.enqueueRespond(
      'e1',
      'i1',
      'non_comply',
      'Baru',
      previousResponse: original.items.first.response!.toJson(),
    );
    final engine = _NoopEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(engine);

    await container
        .read(syncControllerProvider.notifier)
        .discard(queue.operations.single);

    expect(queue.pendingCount, 0);
    final cached = await cache.loadExecution('e1');
    expect(cached!.items.first.response?.response, 'comply');
    expect(cached.items.first.response?.remarks, 'Baik');
  });

  test('keeps syncing after the provider rebuilds', () async {
    final engine = _NoopEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(engine);
    await queue.enqueueRespond('e1', 'i1', 'comply', null);

    container.invalidate(outboxQueueProvider);

    final outcome = await container.read(syncControllerProvider.notifier).syncNow();

    expect(outcome, isNotNull);
    expect(container.read(syncControllerProvider).syncing, isFalse);
  });

  test('an unexpected flush error clears syncing instead of wedging it', () async {
    final engine = _ThrowingEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(engine);
    await queue.enqueueRespond('e1', 'i1', 'comply', null);

    final outcome = await container.read(syncControllerProvider.notifier).syncNow();

    expect(outcome?.status, SyncStatus.failed);
    final state = container.read(syncControllerProvider);
    expect(state.syncing, isFalse);
    expect(state.pending, 1);
    expect(state.failure?.message, contains('Sinkronisasi gagal'));
  });

  test('retry clears the failed flag and syncs', () async {
    final engine = _NoopEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(engine);
    await queue.enqueueFiveSItem('ae1', 'i1', {'score': 9});
    await queue.markFailed(queue.operations.single.id, 'too high');

    await container.read(syncControllerProvider.notifier).retry(
      queue.operations.single,
    );

    final operation = queue.operations.single;
    expect(operation.failed, isFalse);
    expect(operation.lastError, isNull);
  });

  test('discard refetches a 5S assessment and removes the failed item', () async {
    final fiveSCache = FiveSCache(LocalStore(dir));
    await fiveSCache.saveAssessment(
      fiveSAssessmentFixture().withItem(
        fiveSItemFixture(remarks: 'Lokal'),
      ),
    );
    final api = FakeFiveSApi()..assessmentResult = fiveSAssessmentFixture();
    final repository = FiveSRepository(api, fiveSCache);
    final engine = _NoopEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(
      engine,
      fiveSRepository: repository,
      fiveSCache: fiveSCache,
    );
    await queue.enqueueFiveSItem('ae1', 'i1', {'score': 9});
    await queue.markFailed(queue.operations.single.id, 'too high');
    final before = await container.read(
      fiveSAssessmentControllerProvider('ae1').future,
    );
    expect(before.assessment.items.first.remarks, 'Lokal');

    await container.read(syncControllerProvider.notifier).discard(
      queue.operations.single,
    );

    expect(queue.pendingCount, 0);
    expect((await fiveSCache.loadAssessment('ae1'))!.items.first.remarks, isNull);
    final after = await container.read(
      fiveSAssessmentControllerProvider('ae1').future,
    );
    expect(after.assessment.items.first.remarks, isNull);
  });

  test('sync invalidates the 5S assessment state', () async {
    final fiveSCache = FiveSCache(LocalStore(dir));
    await fiveSCache.saveAssessment(fiveSAssessmentFixture());
    final repository = FiveSRepository(FakeFiveSApi(), fiveSCache);
    final engine = _ChangedFiveSEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(
      engine,
      fiveSRepository: repository,
      fiveSCache: fiveSCache,
    );
    final before = await container.read(
      fiveSAssessmentControllerProvider('ae1').future,
    );
    expect(before.assessment.items.first.remarks, isNull);
    await fiveSCache.saveAssessment(
      fiveSAssessmentFixture().withItem(
        fiveSItemFixture(remarks: 'Server'),
      ),
    );

    await container.read(syncControllerProvider.notifier).syncNow();

    final after = await container.read(
      fiveSAssessmentControllerProvider('ae1').future,
    );
    expect(after.assessment.items.first.remarks, 'Server');
  });

  test('sync refetches only the evidence list of the uploaded item', () async {
    final evidenceApi = FakeFiveSEvidenceApi();
    final repository = FiveSEvidenceRepository(
      api: evidenceApi,
      queue: queue,
      media: MediaStorage(dir),
    );
    final engine = _RemovingEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(
      engine,
      fiveSEvidenceRepository: repository,
    );
    final subscription = container.listen(
      fiveSEvidenceListProvider('i1'),
      (_, _) {},
      fireImmediately: true,
    );
    await container.read(fiveSEvidenceListProvider('i1').future);
    expect(evidenceApi.listCalls, 1);

    final photo = File('${dir.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
    await queue.enqueueEvidence(
      'ae1',
      'i1',
      mediaPath: photo.path,
      fileName: 'photo.jpg',
      contentType: 'image/jpeg',
      idempotencyKey: 'k1',
      module: OutboxModule.fiveS,
      evidenceRole: 'before',
    );
    await container.read(syncControllerProvider.notifier).syncNow();

    await container.read(fiveSEvidenceListProvider('i1').future);
    expect(evidenceApi.listCalls, 2);
    subscription.close();
  });

  test('discard refetches a P3 assessment and restores server values', () async {
    final p3Cache = P3Cache(LocalStore(dir));
    await p3Cache.saveAssessment(
      p3AssessmentFixture().withItem(
        p3ItemFixture(remarks: 'Lokal'),
      ),
    );
    final api = FakeP3Api()..assessmentResult = p3AssessmentFixture();
    final repository = P3Repository(api, p3Cache);
    final engine = _NoopEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(
      engine,
      p3Repository: repository,
      p3Cache: p3Cache,
    );
    await queue.enqueueP3Item('a1', 'i1', {'score': 9});
    await queue.markFailed(queue.operations.single.id, 'too high');
    final before = await container.read(
      p3AssessmentControllerProvider('a1').future,
    );
    expect(before.assessment.items.first.remarks, 'Lokal');

    await container.read(syncControllerProvider.notifier).discard(
      queue.operations.single,
    );

    expect(queue.pendingCount, 0);
    expect((await p3Cache.loadAssessment('a1'))!.items.first.remarks, isNull);
    final after = await container.read(
      p3AssessmentControllerProvider('a1').future,
    );
    expect(after.assessment.items.first.remarks, isNull);
  });

  test('sync refetches only the P3 evidence list of the uploaded item', () async {
    final evidenceApi = FakeP3EvidenceApi();
    final repository = P3EvidenceRepository(
      api: evidenceApi,
      queue: queue,
      media: MediaStorage(dir),
    );
    final engine = _RemovingEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(
      engine,
      p3EvidenceRepository: repository,
    );
    final subscription = container.listen(
      p3EvidenceListProvider('i1'),
      (_, _) {},
      fireImmediately: true,
    );
    await container.read(p3EvidenceListProvider('i1').future);
    expect(evidenceApi.listCalls, 1);

    final photo = File('${dir.path}/p3-photo.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    await queue.enqueueEvidence(
      'a1',
      'i1',
      mediaPath: photo.path,
      fileName: 'photo.jpg',
      contentType: 'image/jpeg',
      idempotencyKey: 'k1',
      module: OutboxModule.p3,
      evidenceRole: 'before',
    );
    await container.read(syncControllerProvider.notifier).syncNow();

    await container.read(p3EvidenceListProvider('i1').future);
    expect(evidenceApi.listCalls, 2);
    subscription.close();
  });

  test('publishes pending P3 item ids', () async {
    final engine = _BlockingEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(engine);
    await queue.enqueueP3Item('a1', 'i1', {'score': 4});

    final flush = container.read(syncControllerProvider.notifier).syncNow();
    await Future<void>.delayed(Duration.zero);

    expect(container.read(syncControllerProvider).pendingP3ItemIds, {'i1'});
    engine.completer.complete();
    await flush;
  });

  test('discard refetches a CAPA and restores server values', () async {
    final capaCache = CapaCache(LocalStore(dir));
    await capaCache.saveDetail(
      CapaFieldUpdate.title('Lokal').applyTo(capaDetailFixture()),
    );
    final api = FakeCapaApi()..detailResult = capaDetailFixture();
    final repository = CapaRepository(api, capaCache);
    final engine = _NoopEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(
      engine,
      capaRepository: repository,
      capaCache: capaCache,
    );
    await queue.enqueueCapaField('c1', {'title': 'Lokal'});
    await queue.markFailed(queue.operations.single.id, 'too late');
    final before = await container.read(
      capaDetailControllerProvider('c1').future,
    );
    expect(before.detail.title, 'Lokal');

    await container.read(syncControllerProvider.notifier).discard(
      queue.operations.single,
    );

    expect(queue.pendingCount, 0);
    expect(
      (await capaCache.loadDetail('c1'))!.title,
      'Melengkapi log pembuangan limbah B3',
    );
    final after = await container.read(
      capaDetailControllerProvider('c1').future,
    );
    expect(after.detail.title, 'Melengkapi log pembuangan limbah B3');
  });

  test('sync refetches only the CAPA evidence list of the uploaded item', () async {
    final evidenceApi = FakeCapaEvidenceApi();
    final repository = CapaEvidenceRepository(
      api: evidenceApi,
      queue: queue,
      media: MediaStorage(dir),
    );
    final capaApi = FakeCapaApi()..detailResult = capaDetailFixture();
    final capaCache = CapaCache(LocalStore(dir));
    final detailRepository = CapaRepository(capaApi, capaCache);
    final engine = _RemovingEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(
      engine,
      capaRepository: detailRepository,
      capaCache: capaCache,
      capaEvidenceRepository: repository,
    );
    final subscription = container.listen(
      capaEvidenceListProvider('c1'),
      (_, _) {},
      fireImmediately: true,
    );
    final detailSubscription = container.listen(
      capaDetailControllerProvider('c1'),
      (_, _) {},
      fireImmediately: true,
    );
    await container.read(capaEvidenceListProvider('c1').future);
    await container.read(capaDetailControllerProvider('c1').future);
    expect(evidenceApi.listCalls, 1);
    expect(capaApi.detailCalls, 1);

    final photo = File('${dir.path}/capa-photo.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    await queue.enqueueEvidence(
      'c1',
      'c1',
      mediaPath: photo.path,
      fileName: 'photo.jpg',
      contentType: 'image/jpeg',
      idempotencyKey: 'k1',
      module: OutboxModule.capa,
      evidenceRole: 'before',
    );
    await container.read(syncControllerProvider.notifier).syncNow();

    await container.read(capaEvidenceListProvider('c1').future);
    expect(evidenceApi.listCalls, 2);
    await container.read(capaDetailControllerProvider('c1').future);
    expect(capaApi.detailCalls, 1);
    subscription.close();
    detailSubscription.close();
  });

  test('retryItem clears a failed audit item operation and syncs it', () async {
    final auditApi = FakeAuditExecutionApi()
      ..respondResult = const AuditResponse(
        id: 'r1',
        response: 'comply',
        remarks: null,
        respondedAt: null,
      );
    final engine = SyncEngine(
      queue: queue,
      executionApi: auditApi,
      cache: cache,
    );
    final container = containerWith(engine);
    await queue.enqueueRespond('e1', 'i1', 'comply', null);
    await queue.markFailed(queue.operations.single.id, 'failed');

    await container
        .read(syncControllerProvider.notifier)
        .retryItem('e1', 'i1');

    expect(queue.pendingCount, 0);
    expect(auditApi.respondCalls, 1);
    expect(container.read(syncControllerProvider).lastStatus, SyncStatus.done);
  });

  test('publishes pending CAPA ids', () async {
    final engine = _BlockingEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
    );
    final container = containerWith(engine);
    await queue.enqueueCapaField('c1', {'title': 'Baru'});

    final flush = container.read(syncControllerProvider.notifier).syncNow();
    await Future<void>.delayed(Duration.zero);

    expect(container.read(syncControllerProvider).pendingCapaIds, {'c1'});
    engine.completer.complete();
    await flush;
  });
}
