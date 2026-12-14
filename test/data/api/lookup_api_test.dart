import 'package:aims_mobile/data/api/lookup_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

Dio _dio(String body) {
  final adapter = FakeAdapter()
    ..respond = ResponseBody.fromString(
      body,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  return Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
    ..httpClientAdapter = adapter;
}

void main() {
  test('maps users by username and display_name', () async {
    final dio = _dio(
      '{"items":[{"id":"u1","username":"demo.audit.head","display_name":"Demo User - Kepala Audit"}],"page":1,"page_size":50,"total":1}',
    );
    final api = HttpLookupApi(dio);

    final options = await api.options('/users');

    expect(
      options.single.label,
      'demo.audit.head — Demo User - Kepala Audit',
    );
  });

  test('sends the search term and maps audit programmes', () async {
    final dio = _dio(
      '{"items":[{"id":"p1","code":"DEMO-PRG-IA-2026","name":"Program Audit Internal 2026"}],"page":1,"page_size":50,"total":1}',
    );
    final api = HttpLookupApi(dio);

    final options = await api.options('/audit-programs', query: 'demo');

    expect(options.single.id, 'p1');
    expect(options.single.label, 'DEMO-PRG-IA-2026 — Program Audit Internal 2026');
    final request = dio.httpClientAdapter as FakeAdapter;
    expect(request.lastRequest!.queryParameters['q'], 'demo');
    expect(request.lastRequest!.queryParameters['page_size'], 50);
  });

  test('indents organization units by depth', () async {
    final dio = _dio(
      '{"items":[{"id":"o1","name":"Produksi Inject","depth":2}],"page":1,"page_size":50,"total":1}',
    );
    final api = HttpLookupApi(dio);

    final options = await api.options('/organization-units');

    expect(options.single.label, '    Produksi Inject');
  });

  test('keeps the current version as a template subtitle', () async {
    final dio = _dio(
      '{"items":[{"id":"t1","code":"P3-01","name":"P3 Leadership","version_no":3}],"page":1,"page_size":50,"total":1}',
    );
    final api = HttpLookupApi(dio);

    final options = await api.options('/p3-templates');

    expect(options.single.label, 'P3-01 — P3 Leadership');
    expect(options.single.subtitle, 'v3');
  });

  test('maps users by display_name for the legacy map', () async {
    final dio = _dio(
      '{"items":[{"id":"u1","username":"demo.audit.head","display_name":"Demo User - Kepala Audit"}],"page":1,"page_size":500,"total":1}',
    );
    final api = HttpLookupApi(dio);

    expect(await api.users(), {'u1': 'Demo User - Kepala Audit'});
  });
}
