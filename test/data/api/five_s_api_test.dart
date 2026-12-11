import 'package:aims_mobile/data/api/five_s_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('lists schedules with the assessor filter', () async {
    final adapter = FakeAdapter()
      ..respond = ResponseBody.fromString(
        '{"items":[{"id":"s1","title":"Patroli","status":"scheduled","five_s_area_id":"a1"}],"page":1,"page_size":50,"total":1}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final dio = Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
      ..httpClientAdapter = adapter;
    final api = HttpFiveSApi(dio);

    final page = await api.listSchedules(assessorUserId: 'user-1');

    expect(page.items.single.id, 's1');
    expect(adapter.lastRequest!.queryParameters['assessor_user_id'], 'user-1');
    expect(adapter.lastRequest!.path, '/five-s-schedules');
  });

  test('patches an item and posts transitions on the 5S paths', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => ResponseBody.fromString(
        '{"id":"i1","score":"2","criterion":{"criterion_no":"1","description":"x","max_score":"4","is_required":true}}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final dio = Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
      ..httpClientAdapter = adapter;
    final api = HttpFiveSApi(dio);

    await api.updateItem('i1', {'score': 2});
    expect(adapter.lastRequest!.method, 'PATCH');
    expect(adapter.lastRequest!.path, '/five-s-assessment-items/i1');

    await api.start('s1');
    expect(adapter.lastRequest!.path, '/five-s-schedules/s1/transitions/start');
    await api.assess('s1');
    await api.calculate('s1');
    expect(adapter.lastRequest!.path, '/five-s-schedules/s1/transitions/calculate');
  });
}
