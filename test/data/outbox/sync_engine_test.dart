import 'dart:async';
import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/outbox/sync_engine.dart';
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
    dir = await Directory.systemTemp.createTemp('aims-sync');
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

  test('a successful respond removes the op and updates the cache', () async {
    await queue.enqueueRespond('e1', 'i1', 'non_comply', 'Tidak sesuai');

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(outcome.changedExecutionIds, contains('e1'));
    expect(queue.pendingCount, 0);
    final cached = await cache.loadExecution('e1');
    expect(cached!.items.first.response?.response, 'non_comply');
  });

  test('flush stops on a network error and keeps the queue', () async {
    await queue.enqueueRespond('e1', 'i1', 'comply', null);
    api.respondError = _dioError(type: DioExceptionType.connectionError);

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.offline);
    expect(outcome.failure?.isNetwork, isTrue);
    expect(queue.pendingCount, 1);
    expect(queue.operations.single.failed, isFalse);
  });

  test('a 401 pauses the flush and preserves the queue', () async {
    await queue.enqueueRespond('e1', 'i1', 'comply', null);
    api.respondError = _dioError(
      status: 401,
      data: {'message': 'Authentication required'},
    );

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.unauthorized);
    expect(outcome.failure?.isUnauthorized, isTrue);
    expect(queue.pendingCount, 1);
  });

  test('a business error marks the op failed and stops the flush', () async {
    await queue.enqueueRespond('e1', 'i1', 'non_comply', null);
    await queue.enqueueRespond('e1', 'i2', 'comply', null);
    api.respondError = _dioError(
      status: 409,
      data: {'message': 'A response with a linked finding cannot leave non-comply'},
    );

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.failed);
    expect(outcome.operation?.entityId, 'i1');
    expect(queue.operations.first.failed, isTrue);
    expect(queue.pendingCount, 2);
  });

  test('a 5xx response is transient and keeps the op unfailed', () async {
    await queue.enqueueRespond('e1', 'i1', 'comply', null);
    api.respondError = _dioError(
      status: 503,
      data: {'message': 'Service unavailable'},
    );

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.transient);
    expect(queue.pendingCount, 1);
    expect(queue.operations.single.failed, isFalse);
  });

  test('an in-flight respond is not replaced by a newer answer', () async {
    await cache.saveExecution(executionFixture());
    await queue.enqueueRespond('e1', 'i1', 'non_comply', null);
    final gate = Completer<void>();
    api.respondGate = gate.future;

    final firstFlush = engine.flush();
    await Future<void>.delayed(Duration.zero);
    await queue.enqueueRespond('e1', 'i1', 'comply', null);
    gate.complete();
    await firstFlush;

    expect(api.respondCalls, 1);
    expect(queue.pendingCount, 1);
    expect(queue.operations.single.payload['response'], 'comply');

    final secondOutcome = await engine.flush();

    expect(secondOutcome.status, SyncStatus.done);
    expect(api.respondCalls, 2);
    expect(queue.pendingCount, 0);
  });

  test('an automatic finding in the respond result refreshes the cache', () async {
    await cache.saveExecution(executionFixture());
    await queue.enqueueRespond('e1', 'i1', 'non_comply', null);
    api.respondResult = const AuditResponse(
      id: 'r2',
      response: 'non_comply',
      remarks: null,
      respondedAt: null,
      findingId: 'f-auto',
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
    final cached = await cache.loadExecution('e1');
    expect(cached!.items.first.finding?.findingNo, 'F-AUTO');
  });

  test('shouldContinue stops the loop before later operations', () async {
    await queue.enqueueRespond('e1', 'i1', 'comply', null);
    await queue.enqueueRespond('e1', 'i2', 'comply', null);
    var checks = 0;

    final outcome = await engine.flush(shouldContinue: () => checks++ < 2);

    expect(outcome.status, SyncStatus.idle);
    expect(api.respondCalls, 1);
    expect(queue.pendingCount, 2);
  });

  test('a failed head is returned without calling the API', () async {
    await queue.enqueueRespond('e1', 'i1', 'comply', null);
    await queue.markFailed(queue.operations.single.id, 'Gagal permanen');

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.failed);
    expect(outcome.operation?.lastError, 'Gagal permanen');
    expect(api.respondCalls, 0);
    expect(queue.pendingCount, 1);
  });
}
