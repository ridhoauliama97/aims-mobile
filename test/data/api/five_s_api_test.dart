import 'package:aims_mobile/data/api/five_s_api.dart';
import 'package:aims_mobile/data/models/five_s_schedule.dart';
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

  test('creates a schedule and posts the schedule transition', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => ResponseBody.fromString(
        '{"id":"s9","title":"Patroli","status":"planned","five_s_area_id":"a1"}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final dio = Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
      ..httpClientAdapter = adapter;
    final api = HttpFiveSApi(dio);

    final summary = await api.createSchedule(
      FiveSScheduleDraft(
        areaId: 'a1',
        title: 'Patroli',
        scheduledStart: DateTime.utc(2026, 12, 15, 1),
        assessorUserId: 'u1',
      ),
    );

    expect(summary.id, 's9');
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/five-s-schedules');
    final data = adapter.lastRequest!.data as Map<String, dynamic>;
    expect(data['five_s_area_id'], 'a1');
    expect(data['title'], 'Patroli');
    expect(data['scheduled_start'], '2026-12-15T01:00:00.000Z');
    expect(data['assessor_user_id'], 'u1');

    await api.schedule('s9');
    expect(adapter.lastRequest!.path, '/five-s-schedules/s9/transitions/schedule');
  });

  test('patches an item and posts transitions on the 5S paths', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => ResponseBody.fromString(
        '{"id":"i1","score":"2","remarks":null,"is_gap":false}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    final dio = Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
      ..httpClientAdapter = adapter;
    final api = HttpFiveSApi(dio);

    final item = await api.updateItem('i1', {'score': 2});
    expect(item.score, 2);
    expect(adapter.lastRequest!.method, 'PATCH');
    expect(adapter.lastRequest!.path, '/five-s-assessment-items/i1');

    await api.start('s1');
    expect(adapter.lastRequest!.path, '/five-s-schedules/s1/transitions/start');
    await api.assess('s1');
    await api.calculate('s1');
    expect(adapter.lastRequest!.path, '/five-s-schedules/s1/transitions/calculate');
  });
}
