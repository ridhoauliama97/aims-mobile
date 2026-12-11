import 'dart:io';

import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/cache/five_s_cache.dart';
import 'package:aims_mobile/data/media/media_storage.dart';
import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/models/five_s_item.dart';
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
  late FiveSCache fiveSCache;
  late OutboxQueue queue;
  late File photo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-5s-sync');
    cache = AuditCache(LocalStore(dir));
    fiveSCache = FiveSCache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    photo = File('${dir.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('merges the raw PATCH row into the cached 5S item', () async {
    // The item PATCH returns a bare row with no criterion, domain, or evidence
    // count; those must survive the cache update.
    final api = FakeFiveSApi()
      ..updateResult = FiveSItem.fromJson({
        'id': 'i1',
        'five_s_assessment_id': 'ae1',
        'five_s_criterion_id': 'c1',
        'score': '3',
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
      fiveSApi: api,
      fiveSEvidenceApi: FakeFiveSEvidenceApi(),
      fiveSCache: fiveSCache,
    );
    await fiveSCache.saveAssessment(
      fiveSAssessmentFixture().withEvidenceCount('i1', 2),
    );
    await queue.enqueueFiveSItem('ae1', 'i1', {'remarks': 'Baru', 'score': 3});

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(outcome.changedFiveSAssessmentIds, contains('ae1'));
    expect(queue.pendingCount, 0);
    final item = (await fiveSCache.loadAssessment('ae1'))!.items.first;
    expect(item.remarks, 'Baru');
    expect(item.score, 3);
    expect(item.domainId, 'd1');
    expect(item.criterion.maxScore, 4);
    expect(item.evidenceCount, 2);
  });

  test('uploads 5S evidence with the persisted role', () async {
    final evidence = FakeFiveSEvidenceApi();
    final engine = SyncEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
      mediaStorage: MediaStorage(dir),
      fiveSApi: FakeFiveSApi(),
      fiveSEvidenceApi: evidence,
      fiveSCache: fiveSCache,
    );
    await fiveSCache.saveAssessment(fiveSAssessmentFixture());
    await queue.enqueueEvidence(
      'ae1',
      'i1',
      mediaPath: photo.path,
      fileName: 'p.jpg',
      contentType: 'image/jpeg',
      idempotencyKey: 'k1',
      module: OutboxModule.fiveS,
      evidenceRole: 'before',
    );

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(evidence.roles, ['before']);
    expect(queue.pendingCount, 0);
  });

  test('a failed 5S operation does not block an audit operation', () async {
    final auditApi = FakeAuditExecutionApi()
      ..respondResult = const AuditResponse(
        id: 'r1',
        response: 'comply',
        remarks: null,
        respondedAt: null,
      );
    final fiveSApi = FakeFiveSApi()
      ..updateError = const AppFailure(message: 'bad', statusCode: 400);
    final engine = SyncEngine(
      queue: queue,
      executionApi: auditApi,
      cache: cache,
      fiveSApi: fiveSApi,
      fiveSEvidenceApi: FakeFiveSEvidenceApi(),
      fiveSCache: fiveSCache,
    );
    await cache.saveExecution(executionFixture());
    await fiveSCache.saveAssessment(fiveSAssessmentFixture());
    await queue.enqueueFiveSItem('ae1', 'i1', {'score': 9});
    await queue.enqueueRespond('e1', 'i1', 'comply', null);

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.failed);
    expect(auditApi.respondCalls, 1);
    expect(queue.operations.where((o) => o.module == OutboxModule.audit), isEmpty);
    expect(
      queue.operations.where((o) => o.kind == OutboxKind.fiveSItem).single.failed,
      isTrue,
    );
  });
}
