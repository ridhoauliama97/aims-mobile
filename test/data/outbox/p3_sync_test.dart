import 'dart:io';

import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/cache/p3_cache.dart';
import 'package:aims_mobile/data/media/media_storage.dart';
import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/models/p3_item.dart';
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
  late P3Cache p3Cache;
  late OutboxQueue queue;
  late File photo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-p3-sync');
    cache = AuditCache(LocalStore(dir));
    p3Cache = P3Cache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    photo = File('${dir.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('merges the raw PATCH row into the cached P3 item', () async {
    final api = FakeP3Api()
      ..updateResult = P3Item.fromJson({
        'id': 'i1',
        'score': '4',
        'is_gap': false,
        'remarks': 'Baru',
        'conformity_result': null,
        'applicability_justification': null,
        'objective_evidence_summary': null,
      });
    final engine = SyncEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
      p3Api: api,
      p3EvidenceApi: FakeP3EvidenceApi(),
      p3Cache: p3Cache,
    );
    await p3Cache.saveAssessment(
      p3AssessmentFixture().withEvidenceCount('i1', 2),
    );
    await queue.enqueueP3Item('a1', 'i1', {'score': 4, 'remarks': 'Baru'});

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(outcome.changedP3AssessmentIds, contains('a1'));
    final item = (await p3Cache.loadAssessment('a1'))!.items.first;
    expect(item.score, 4);
    expect(item.remarks, 'Baru');
    expect(item.domainId, 'd1');
    expect(item.criterion.maxScore, 5);
    expect(item.evidenceCount, 2);
  });

  test('uploads P3 evidence with the persisted role', () async {
    final evidence = FakeP3EvidenceApi();
    final engine = SyncEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
      mediaStorage: MediaStorage(dir),
      p3Api: FakeP3Api(),
      p3EvidenceApi: evidence,
      p3Cache: p3Cache,
    );
    await p3Cache.saveAssessment(p3AssessmentFixture());
    await queue.enqueueEvidence(
      'a1',
      'i1',
      mediaPath: photo.path,
      fileName: 'p.jpg',
      contentType: 'image/jpeg',
      idempotencyKey: 'k1',
      module: OutboxModule.p3,
      evidenceRole: 'before',
    );

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(evidence.roles, ['before']);
    expect((await p3Cache.loadAssessment('a1'))!.items.first.evidenceCount, 1);
  });

  test('a failed P3 operation does not block an audit operation', () async {
    final auditApi = FakeAuditExecutionApi()
      ..respondResult = const AuditResponse(
        id: 'r1',
        response: 'comply',
        remarks: null,
        respondedAt: null,
      );
    final p3Api = FakeP3Api()
      ..updateError = const AppFailure(message: 'bad', statusCode: 400);
    final engine = SyncEngine(
      queue: queue,
      executionApi: auditApi,
      cache: cache,
      p3Api: p3Api,
      p3EvidenceApi: FakeP3EvidenceApi(),
      p3Cache: p3Cache,
    );
    await cache.saveExecution(executionFixture());
    await p3Cache.saveAssessment(p3AssessmentFixture());
    await queue.enqueueP3Item('a1', 'i1', {'score': 9});
    await queue.enqueueRespond('e1', 'i1', 'comply', null);

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.failed);
    expect(auditApi.respondCalls, 1);
    expect(queue.operations.where((o) => o.module == OutboxModule.audit), isEmpty);
    expect(
      queue.operations.where((o) => o.kind == OutboxKind.p3Item).single.failed,
      isTrue,
    );
  });
}
