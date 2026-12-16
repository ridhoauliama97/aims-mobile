import 'dart:io';

import 'package:aims_mobile/data/api/capa_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('lists CAPAs and parses a summary', () async {
    final adapter = FakeAdapter()
      ..respond = ResponseBody.fromString(
        '{"items":[{"id":"c1","action_no":"CAPA-1","finding_id":"f1","title":"Log","status":"open"}],"page":1,"page_size":50,"total":1}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final api = HttpCapaApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    final page = await api.list();
    expect(page.items.single.actionNo, 'CAPA-1');
    expect(adapter.lastRequest!.path, '/corrective-actions');
  });

  test('patches plan fields and posts owner transitions', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => ResponseBody.fromString(
        '{"id":"c1","action_no":"CAPA-1","finding_id":"f1","title":"Baru","status":"open"}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final api = HttpCapaApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    final row = await api.updateFields('c1', {'title': 'Baru'});
    expect(row.title, 'Baru');
    expect(adapter.lastRequest!.method, 'PATCH');
    await api.transition('c1', 'analyze');
    expect(
      adapter.lastRequest!.path,
      '/corrective-actions/c1/transitions/analyze',
    );
  });

  test('adds a root cause, changes the due date, and uses CAPA evidence paths', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => ResponseBody.fromString(
        '{"id":"r1","cause_description":"Tidak ada PIC","is_primary":true}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final api = HttpCapaApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    final root = await api.addRootCause('c1', {
      'cause_description': 'Tidak ada PIC',
      'is_primary': true,
    });
    expect(root.isPrimary, isTrue);
    expect(adapter.lastRequest!.path, '/corrective-actions/c1/root-causes');

    await api.updateRootCause('c1', 'r1', {
      'cause_description': 'Tidak ada PIC',
      'method': '5 Why',
      'is_primary': true,
    });
    expect(adapter.lastRequest!.method, 'PATCH');
    expect(
      adapter.lastRequest!.path,
      '/corrective-actions/c1/root-causes/r1',
    );

    final due = FakeAdapter()
      ..respond = ResponseBody.fromString(
        '{"id":"c1","action_no":"CAPA-1","finding_id":"f1","title":"Log","status":"open","due_date":"2026-12-20"}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final dueApi = HttpCapaApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = due,
    );
    await dueApi.changeDueDate('c1', DateTime.utc(2026, 12, 20), 'Perpanjangan');
    expect(due.lastRequest!.path, '/corrective-actions/c1/due-date');
    expect(due.lastRequest!.data, {
      'due_date': '2026-12-20',
      'reason': 'Perpanjangan',
    });
  });

  test('uploads CAPA evidence with headers and role', () async {
    final file = File('${Directory.systemTemp.path}/capa.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    final adapter = FakeAdapter()
      ..respond = ResponseBody.fromString(
        '{"attachment_id":"a1","file_name":"p.jpg","content_type":"image/jpeg","size_bytes":3,"created_at":"2026-12-12T00:00:00Z"}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final api = HttpCapaEvidenceApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    await api.upload(
      'c1',
      file,
      idempotencyKey: 'k1',
      fileName: 'p.jpg',
      contentType: 'image/jpeg',
      role: 'before',
    );

    expect(adapter.lastRequest!.path, '/corrective-actions/c1/evidence');
    expect(adapter.lastRequest!.queryParameters['evidence_role'], 'before');
    expect(adapter.lastRequest!.headers['idempotency-key'], 'k1');
    expect(adapter.lastRequest!.headers['x-file-name'], 'p.jpg');
  });
}
