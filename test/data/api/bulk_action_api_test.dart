import 'package:aims_mobile/data/api/bulk_action_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

ResponseBody _json(String body, [int status = 200]) => ResponseBody.fromString(
  body,
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

const _response = '''
{"total":2,"succeeded":1,"failed":1,"results":[
  {"id":"f1","ok":true,"status":"cancelled"},
  {"id":"f2","ok":false,"code":"CONFLICT","message":"Invalid status"}
]}
''';

void main() {
  test('bulk cancel endpoints send ids/reason and parse partial results', () async {
    final adapter = FakeAdapter()..respondFactory = () => _json(_response);
    final api = HttpBulkActionApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))..httpClientAdapter = adapter,
    );

    final findings = await api.cancelFindings(
      ids: const ['f1', 'f2'],
      reason: 'Duplikat',
    );
    expect(findings.total, 2);
    expect(findings.succeeded, 1);
    expect(findings.failed, 1);
    expect(findings.results.last.code, 'CONFLICT');
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/findings/bulk-cancel');
    final findingBody = adapter.lastRequest!.data as Map;
    expect(findingBody['ids'], ['f1', 'f2']);
    expect(findingBody['reason'], 'Duplikat');

    adapter.respondFactory = () => _json(_response);
    final capas = await api.cancelCapas(ids: const ['c1'], reason: 'Salah input');
    expect(capas.failed, 1);
    expect(adapter.lastRequest!.path, '/corrective-actions/bulk-cancel');
    final capaBody = adapter.lastRequest!.data as Map;
    expect(capaBody['ids'], ['c1']);
    expect(capaBody['reason'], 'Salah input');
  });
}
