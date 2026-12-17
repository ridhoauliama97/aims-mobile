import 'package:aims_mobile/data/api/module_dashboard_api.dart';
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

void main() {
  test('fetches 5S and P3 dashboard endpoints', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => _json(
        '{"period_start":"2026-01-01","period_end":"2026-12-31","schedules_by_status":{"scheduled":1},"completed_assessments":2,"average_total_score":3.5,"average_domain_scores":{"SORT":3.5},"gap_findings":{"total":1,"open":0,"closed":1},"ranking":[],"upcoming_schedules":[]}',
      );
    final api = HttpModuleDashboardApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    final fiveS = await api.fiveSDashboard(
      periodStart: '2025-01-01',
      periodEnd: '2025-12-31',
    );
    expect(fiveS.completedAssessments, 2);
    expect(fiveS.averageTotalScore, 3.5);
    expect(adapter.lastRequest!.path, '/five-s/dashboard');
    expect(adapter.lastRequest!.queryParameters['period_start'], '2025-01-01');
    expect(adapter.lastRequest!.queryParameters['period_end'], '2025-12-31');

    adapter.respondFactory = () => _json(
      '{"period_start":"2026-01-01","period_end":"2026-12-31","schedules_by_status":{"scheduled":1},"completed_assessments":1,"average_total_score":null,"average_domain_scores":{"PENGAJARAN":null},"leaders":[],"top_leaders":[],"leader_monitoring":{"required":0,"submitted":0,"not_submitted":0,"leaders":[]},"hrd_review":{"pending":0,"reviewed":0},"gap_findings":{"total":0,"open":0,"closed":0},"problems":{"registered":0,"finding_raised":0},"coaching":{"records":0,"open_followups":0,"done_followups":0}}',
    );
    final p3 = await api.p3Dashboard(
      periodStart: '2026-01-01',
      periodEnd: '2026-12-31',
    );
    expect(p3.completedAssessments, 1);
    expect(p3.averageTotalScore, isNull);
    expect(adapter.lastRequest!.path, '/p3/dashboard');
    expect(adapter.lastRequest!.queryParameters['period_start'], '2026-01-01');

    adapter.respondFactory = () => _json('{"calculated":2}', 201);
    final count = await api.calculateFiveSRanking(
      periodStart: '2026-01-01',
      periodEnd: '2026-12-31',
    );
    expect(count, 2);
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/five-s-rankings/calculate');
    final body = adapter.lastRequest!.data.toString();
    expect(body, contains('period_start: 2026-01-01'));
    expect(body, contains('period_end: 2026-12-31'));
  });
}
