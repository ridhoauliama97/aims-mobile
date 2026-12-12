import 'package:aims_mobile/data/models/report_center.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('parses an endpoint', () {
    final endpoint = ReportEndpoint.fromJson({
      'id': 'e1',
      'name': 'aims',
      'endpoint_mode': 'async_job',
      'system_code': 'aims',
      'base_url': 'http://host/reports',
    });
    expect(endpoint.name, 'aims');
    expect(endpoint.mode, 'async_job');
  });

  test('parses a catalog item with params and its endpoint', () {
    final item = ReportCatalogItem.fromJson({
      'type': 'audit-closure',
      'title': 'Audit Closure',
      'category': 'Internal Audit',
      'params': [
        {'name': 'organization_unit_id', 'required': true, 'options': <Map>[]},
      ],
    }, endpointId: 'e1');
    expect(item.endpointId, 'e1');
    expect(item.title, 'Audit Closure');
    expect(item.category, 'Internal Audit');
    expect(item.params.single.name, 'organization_unit_id');
    expect(item.params.single.required, isTrue);
  });

  test('parses run and status job payloads', () {
    final run = ReportJob.fromJson({'job_id': 'j1', 'status': 'pending'});
    expect(run.id, 'j1');
    final done = ReportJob.fromJson({
      'id': 'j1',
      'type': 'audit-closure',
      'status': 'completed',
      'progress': 100,
      'result': {'fileName': 'out.pdf', 'size': 2600},
    });
    expect(done.isDone, isTrue);
    expect(done.fileName, 'out.pdf');
    expect(done.sizeBytes, 2600);
    expect(reportJobFixture(status: 'failed').isFailed, isTrue);
  });
}
