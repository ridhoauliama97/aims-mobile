import 'dart:io';

import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/cache/capa_cache.dart';
import 'package:aims_mobile/data/media/media_storage.dart';
import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/models/capa_detail.dart';
import 'package:aims_mobile/data/outbox/outbox_operation.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/outbox/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late AuditCache cache;
  late CapaCache capaCache;
  late OutboxQueue queue;
  late File photo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-capa-sync');
    cache = AuditCache(LocalStore(dir));
    capaCache = CapaCache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    photo = File('${dir.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('merges the CAPA PATCH row into the cached detail', () async {
    final api = FakeCapaApi()
      ..updateResult = capaSummaryFixture(
        status: 'root_cause_analysis',
        title: 'Baru',
      );
    final engine = SyncEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
      capaApi: api,
      capaEvidenceApi: FakeCapaEvidenceApi(),
      capaCache: capaCache,
    );
    await capaCache.saveDetail(capaDetailFixture(withRootCause: true));
    await queue.enqueueCapaField('c1', {'title': 'Baru'});

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(outcome.changedCapaIds, contains('c1'));
    final detail = (await capaCache.loadDetail('c1'))!;
    expect(detail.title, 'Baru');
    expect(detail.status, 'root_cause_analysis');
    expect(detail.rootCauses, isNotEmpty);
    expect(detail.finding?.findingNo, 'FND-1');
  });

  test('a frozen CAPA edit stays local until discarded', () async {
    await capaCache.saveDetail(
      CapaFieldUpdate.title('Baru').applyTo(capaDetailFixture()),
    );
    final api = FakeCapaApi()
      ..updateError = const AppFailure(message: 'frozen', statusCode: 409);
    final engine = SyncEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
      capaApi: api,
      capaEvidenceApi: FakeCapaEvidenceApi(),
      capaCache: capaCache,
    );
    await queue.enqueueCapaField('c1', {'title': 'Baru'});

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.failed);
    expect(queue.operations.single.failed, isTrue);
    expect((await capaCache.loadDetail('c1'))!.title, 'Baru');
  });

  test('uploads CAPA evidence and deletes the local file', () async {
    final evidence = FakeCapaEvidenceApi();
    final engine = SyncEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
      mediaStorage: MediaStorage(dir),
      capaApi: FakeCapaApi(),
      capaEvidenceApi: evidence,
      capaCache: capaCache,
    );
    await capaCache.saveDetail(capaDetailFixture());
    await queue.enqueueEvidence(
      'c1',
      'c1',
      mediaPath: photo.path,
      fileName: 'p.jpg',
      contentType: 'image/jpeg',
      idempotencyKey: 'k1',
      module: OutboxModule.capa,
      evidenceRole: 'before',
    );

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(evidence.roles, ['before']);
    expect(File(photo.path).existsSync(), isFalse);
  });

  test('a failed CAPA operation does not block an audit operation', () async {
    final auditApi = FakeAuditExecutionApi()
      ..respondResult = const AuditResponse(
        id: 'r1',
        response: 'comply',
        remarks: null,
        respondedAt: null,
      );
    final capaApi = FakeCapaApi()
      ..updateError = const AppFailure(message: 'frozen', statusCode: 409);
    final engine = SyncEngine(
      queue: queue,
      executionApi: auditApi,
      cache: cache,
      capaApi: capaApi,
      capaEvidenceApi: FakeCapaEvidenceApi(),
      capaCache: capaCache,
    );
    await cache.saveExecution(executionFixture());
    await capaCache.saveDetail(capaDetailFixture());
    await queue.enqueueCapaField('c1', {'title': 'Baru'});
    await queue.enqueueRespond('e1', 'i1', 'comply', null);

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.failed);
    expect(auditApi.respondCalls, 1);
    expect(queue.operations.where((o) => o.module == OutboxModule.audit), isEmpty);
    final failed = queue.operations
        .where((o) => o.kind == OutboxKind.capaField)
        .single;
    expect(failed.failed, isTrue);
    expect(failed.lastError, contains('frozen'));
  });
}
