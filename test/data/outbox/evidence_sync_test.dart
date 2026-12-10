import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/media/media_storage.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/data/outbox/sync_engine.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  late FakeEvidenceApi api;
  late MediaStorage media;
  late SyncEngine engine;
  late File photo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-evidence');
    cache = AuditCache(LocalStore(dir));
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    media = MediaStorage(dir);
    api = FakeEvidenceApi();
    engine = SyncEngine(
      queue: queue,
      executionApi: FakeAuditExecutionApi(),
      cache: cache,
      evidenceApi: api,
      mediaStorage: media,
    );
    await cache.saveExecution(executionFixture());
    photo = File('${dir.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  Future<void> enqueue({String key = 'key-1'}) => queue.enqueueEvidence(
    'e1',
    'i1',
    mediaPath: photo.path,
    fileName: 'photo.jpg',
    contentType: 'image/jpeg',
    idempotencyKey: key,
  );

  test('uploads with the persisted idempotency key and file name', () async {
    await enqueue();

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(api.keys, ['key-1']);
    expect(api.fileNames, ['photo.jpg']);
    expect(queue.pendingCount, 0);
  });

  test('deletes the local media file after a successful upload', () async {
    await enqueue();
    await engine.flush();

    expect(photo.existsSync(), isFalse);
  });

  test('increments the cached evidence count', () async {
    await enqueue();
    await engine.flush();

    final cached = await cache.loadExecution('e1');
    expect(cached!.items.first.evidenceCount, 1);
  });

  test('keeps the operation and reports transient on a 409 still being processed', () async {
    await enqueue();
    api.uploadError = _dioError(
      status: 409,
      data: {'message': 'A request with this idempotency key is still being processed'},
    );

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.transient);
    expect(queue.pendingCount, 1);
    expect(photo.existsSync(), isTrue);
  });

  test('the production sync engine provider includes evidence dependencies', () async {
    final container = ProviderContainer(
      overrides: [
        auditCacheProvider.overrideWithValue(cache),
        outboxQueueProvider.overrideWithValue(queue),
        auditExecutionApiProvider.overrideWithValue(FakeAuditExecutionApi()),
        evidenceApiProvider.overrideWithValue(api),
        mediaStorageProvider.overrideWithValue(media),
      ],
    );
    addTearDown(container.dispose);
    await enqueue();

    final outcome = await container.read(syncEngineProvider)!.flush();

    expect(outcome.status, SyncStatus.done);
    expect(api.uploadCalls, 1);
  });

  test('a retry reuses the same idempotency key', () async {
    await enqueue();
    api.uploadError = _dioError(type: DioExceptionType.connectionError);
    await engine.flush();
    api.uploadError = null;

    final outcome = await engine.flush();

    expect(outcome.status, SyncStatus.done);
    expect(api.keys, ['key-1', 'key-1']);
    expect(photo.existsSync(), isFalse);
  });
}
