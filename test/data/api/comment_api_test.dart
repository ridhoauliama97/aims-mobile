import 'package:aims_mobile/data/api/comment_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

ResponseBody _json(String body) => ResponseBody.fromString(
  body,
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  test('comments endpoints send params and parse responses', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => _json('''
[{"id":"c1","entity_type":"finding","entity_id":"f1","body":"Halo @demo.capa.owner",
  "author_user_id":"u1","author_name":"Manager","author_username":"manager",
  "created_at":"2026-12-17T07:00:00.000Z"}]
''');
    final api = HttpCommentApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter,
    );

    final list = await api.list(entityType: 'finding', entityId: 'f1');
    expect(list.single.body, 'Halo @demo.capa.owner');
    expect(adapter.lastRequest!.method, 'GET');
    expect(adapter.lastRequest!.path, '/comments');
    expect(adapter.lastRequest!.queryParameters['entity_type'], 'finding');
    expect(adapter.lastRequest!.queryParameters['entity_id'], 'f1');

    adapter.respondFactory = () => _json('''
{"id":"c2","entity_type":"finding","entity_id":"f1","body":"Komentar baru",
  "author_user_id":"u1","author_name":"Manager","author_username":"manager",
  "created_at":"2026-12-17T07:05:00.000Z"}
''');
    final created = await api.create(
      entityType: 'finding',
      entityId: 'f1',
      body: 'Komentar baru @owner',
    );
    expect(created.id, 'c2');
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/comments');
    final body = adapter.lastRequest!.data as Map;
    expect(body['entity_type'], 'finding');
    expect(body['entity_id'], 'f1');
    expect(body['body'], 'Komentar baru @owner');
  });
}
