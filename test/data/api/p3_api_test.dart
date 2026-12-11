import 'dart:io';

import 'package:aims_mobile/data/api/p3_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('lists schedules with the assessor filter and paging', () async {
    final adapter = FakeAdapter()
      ..respond = ResponseBody.fromString(
        '{"items":[{"id":"s1","title":"P3","status":"scheduled","leader_employee_id":"emp","assessor_user_id":"u1"}],"page":1,"page_size":50,"total":1}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final api = HttpP3Api(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    final page = await api.listSchedules(assessorUserId: 'u1');

    expect(page.items.single.leaderEmployeeId, 'emp');
    expect(adapter.lastRequest!.queryParameters['assessor_user_id'], 'u1');
    expect(adapter.lastRequest!.path, '/p3-schedules');
  });

  test('posts start and submit transitions', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => ResponseBody.fromString(
        '{"id":"s1","status":"in_progress"}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final api = HttpP3Api(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    await api.start('s1');
    expect(adapter.lastRequest!.path, '/p3-schedules/s1/transitions/start');
    await api.submit('s1');
    expect(adapter.lastRequest!.path, '/p3-schedules/s1/transitions/submit');
  });

  test('parses a raw item update row', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => ResponseBody.fromString(
        '{"id":"i1","score":"4","remarks":null,"is_gap":false}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final api = HttpP3Api(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    final item = await api.updateItem('i1', {'score': 4});
    expect(item.score, 4);
    expect(adapter.lastRequest!.method, 'PATCH');
    expect(adapter.lastRequest!.path, '/p3-assessment-items/i1');
  });

  test('maps employees by id to full name', () async {
    final adapter = FakeAdapter()
      ..respond = ResponseBody.fromString(
        '{"items":[{"id":"emp-1","full_name":"Budi"}],"page":1,"page_size":500,"total":1}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final api = HttpP3Api(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    expect(await api.employees(), {'emp-1': 'Budi'});
    expect(adapter.lastRequest!.path, '/employees');
  });

  test('uploads P3 evidence with headers and role', () async {
    final file = File('${Directory.systemTemp.path}/p3-evidence.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    final adapter = FakeAdapter()
      ..respond = ResponseBody.fromString(
        '{"attachment_id":"a1","file_name":"p.jpg","content_type":"image/jpeg","size_bytes":3,"created_at":"2026-12-12T00:00:00Z"}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final api = HttpP3EvidenceApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    await api.upload(
      'i1',
      file,
      idempotencyKey: 'k1',
      fileName: 'p.jpg',
      contentType: 'image/jpeg',
      role: 'before',
    );

    expect(adapter.lastRequest!.path, '/p3-assessment-items/i1/evidence');
    expect(adapter.lastRequest!.queryParameters['evidence_role'], 'before');
    expect(adapter.lastRequest!.headers['idempotency-key'], 'k1');
    expect(adapter.lastRequest!.headers['x-file-name'], 'p.jpg');
  });
}
