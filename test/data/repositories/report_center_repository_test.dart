import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/repositories/report_center_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  test('merges endpoint catalogs and de-duplicates category+type', () async {
    final api = FakeReportCenterApi()
      ..endpointsResult = [
        reportEndpointFixture(id: 'e1'),
        reportEndpointFixture(id: 'e2'),
      ]
      ..catalogs = {
        'e1': [reportCatalogItemFixture(endpointId: 'e1', type: 'audit-closure')],
        'e2': [
          reportCatalogItemFixture(endpointId: 'e2', type: 'audit-closure'),
          reportCatalogItemFixture(endpointId: 'e2', type: 'execution'),
        ],
      };
    final repository = ReportCenterRepository(api);
    final catalog = await repository.catalog();
    expect(catalog.map((item) => item.type), ['audit-closure', 'execution']);
  });

  test('maps endpoint failures', () async {
    final api = FakeReportCenterApi()
      ..endpointsError = const AppFailure(
        message: 'Server laporan tidak dapat dihubungi.',
      );
    final repository = ReportCenterRepository(api);
    await expectLater(repository.catalog(), throwsA(isA<AppFailure>()));
  });

  test('downloads bytes with the report endpoint', () async {
    final api = FakeReportCenterApi();
    final repository = ReportCenterRepository(api);
    expect(await repository.download('e1', 'j1'), [1, 2, 3]);
    expect(api.downloadCalls, 1);
  });
}
