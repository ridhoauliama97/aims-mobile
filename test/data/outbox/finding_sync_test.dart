import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/outbox/sync_engine.dart';
import 'package:aims_mobile/features/audits/finding_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

DioException _dioError({
  int? status,
  Map<String, dynamic>? data,
  DioExceptionType type = DioExceptionType.badResponse,
}) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: type,
    response: status == null
        ? null
        : Response(requestOptions: options, statusCode: status, data: data),
  );
}

void main() {
  late Directory dir;
  late AuditCache cache;
  late OutboxQueue queue;
  late FakeAuditExecutionApi api;
  late SyncEngine engine;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-finding');
    cache = AuditCache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    api = FakeAuditExecutionApi();
    engine = SyncEngine(queue: queue, executionApi: api, cache: cache);
    await cache.saveExecution(executionFixture());
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  AuditExecutionItem nonComplyItem() => executionFixture().items.first.copyWith(
    response: const AuditResponse(
      id: 'r1',
      response: 'non_comply',
      remarks: null,
      respondedAt: null,
    ),
  );

  test('finding is not queued while its response is still pending sync', () {
    expect(canRaiseFinding(item: nonComplyItem(), hasPendingRespond: true), isFalse);
    expect(canRaiseFinding(item: nonComplyItem(), hasPendingRespond: false), isTrue);
    expect(
      canRaiseFinding(
        item: nonComplyItem().copyWith(
          finding: const AuditFindingRef(
            id: 'f1',
            findingNo: 'F-1',
            status: 'open',
            title: 'Temuan',
          ),
        ),
        hasPendingRespond: false,
      ),
      isFalse,
    );
    expect(
      canRaiseFinding(
        item: executionFixture().items.first,
        hasPendingRespond: false,
      ),
      isFalse,
    );
  });

  test('a successful finding updates the cache and clears the queue', () async {
    await queue.enqueueFinding('e1', 'i1', {'description': 'Temuan'});
    api.findingResult = const Finding(
      id: 'f1',
      findingNo: 'F-1',
      status: 'open',
      title: 'Temuan',
    );

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(queue.pendingCount, 0);
    final cached = await cache.loadExecution('e1');
    expect(cached!.items.first.finding?.findingNo, 'F-1');
  });

  test('a 409 already-has-finding is reconciled by refreshing the item', () async {
    await queue.enqueueFinding('e1', 'i1', {'description': 'Temuan'});
    api.findingError = _dioError(
      status: 409,
      data: {'message': 'This response already has a finding'},
    );
    api.result = executionFixture(
      finding: const AuditFindingRef(
        id: 'f-auto',
        findingNo: 'F-AUTO',
        status: 'open',
        title: 'Temuan otomatis',
      ),
    );

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(queue.pendingCount, 0);
    final cached = await cache.loadExecution('e1');
    expect(cached!.items.first.finding?.findingNo, 'F-AUTO');
  });

  test('finding form omits empty optional fields', () {
    expect(const FindingDraft(description: 'Temuan').toJson(), {'description': 'Temuan'});
    expect(const FindingDraft().toJson(), isEmpty);
    expect(
      const FindingDraft(
        title: 'Judul',
        conditionFound: 'Kondisi',
        dueDate: '2026-12-31',
      ).toJson(),
      {
        'title': 'Judul',
        'condition_found': 'Kondisi',
        'due_date': '2026-12-31',
      },
    );
  });
}
