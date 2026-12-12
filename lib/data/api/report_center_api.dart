import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/report_center.dart';

abstract interface class ReportCenterApi {
  Future<List<ReportEndpoint>> endpoints();

  Future<List<ReportCatalogItem>> catalog(String endpointId);

  Future<ReportJob> run(
    String endpointId,
    String type,
    Map<String, dynamic> params,
  );

  Future<ReportJob> job(String endpointId, String jobId);

  Future<Uint8List> download(String endpointId, String jobId);
}

class HttpReportCenterApi implements ReportCenterApi {
  HttpReportCenterApi(this._dio);

  final Dio _dio;

  @override
  Future<List<ReportEndpoint>> endpoints() async {
    final response = await _dio.get<List<dynamic>>(
      '/reports/external-endpoints',
    );
    return (response.data ?? const [])
        .whereType<Map>()
        .map((row) => ReportEndpoint.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<List<ReportCatalogItem>> catalog(String endpointId) async {
    final response = await _dio.get<List<dynamic>>(
      '/reports/external-endpoints/$endpointId/catalog',
    );
    return (response.data ?? const [])
        .whereType<Map>()
        .map(
          (row) => ReportCatalogItem.fromJson(
            Map<String, dynamic>.from(row),
            endpointId: endpointId,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<ReportJob> run(
    String endpointId,
    String type,
    Map<String, dynamic> params,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/reports/external-endpoints/$endpointId/run',
      data: {'type': type, 'params': params},
    );
    return ReportJob.fromJson(response.data!);
  }

  @override
  Future<ReportJob> job(String endpointId, String jobId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/reports/external-endpoints/$endpointId/jobs/$jobId',
    );
    return ReportJob.fromJson(response.data!);
  }

  @override
  Future<Uint8List> download(String endpointId, String jobId) async {
    final response = await _dio.get<List<int>>(
      '/reports/external-endpoints/$endpointId/jobs/$jobId/download',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const []);
  }
}
