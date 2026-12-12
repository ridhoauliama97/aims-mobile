import 'dart:typed_data';

import '../../core/http/app_failure.dart';
import '../api/report_center_api.dart';
import '../models/report_center.dart';

class ReportCenterRepository {
  ReportCenterRepository(this._api);

  final ReportCenterApi _api;

  Future<List<ReportCatalogItem>> catalog() async {
    final endpoints = await mapDioFailure(_api.endpoints);
    final seen = <String>{};
    final items = <ReportCatalogItem>[];
    for (final endpoint in endpoints) {
      final catalog = await mapDioFailure(() => _api.catalog(endpoint.id));
      for (final item in catalog) {
        final key = '${item.category}|${item.type}';
        if (seen.add(key)) {
          items.add(item);
        }
      }
    }
    return items;
  }

  Future<ReportJob> run(
    String endpointId,
    String type,
    Map<String, dynamic> params,
  ) => mapDioFailure(() => _api.run(endpointId, type, params));

  Future<ReportJob> job(String endpointId, String jobId) =>
      mapDioFailure(() => _api.job(endpointId, jobId));

  Future<Uint8List> download(String endpointId, String jobId) =>
      mapDioFailure(() => _api.download(endpointId, jobId));
}
