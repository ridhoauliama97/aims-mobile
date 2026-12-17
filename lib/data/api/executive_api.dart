import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/executive_summary.dart';

abstract interface class ExecutiveApi {
  Future<ExecutiveSummary> summary({
    required String periodStart,
    required String periodEnd,
  });

  Future<Uint8List> pdf({
    required String periodStart,
    required String periodEnd,
  });
}

class HttpExecutiveApi implements ExecutiveApi {
  HttpExecutiveApi(this._dio);

  final Dio _dio;

  @override
  Future<ExecutiveSummary> summary({
    required String periodStart,
    required String periodEnd,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/reports/executive-summary',
      queryParameters: {
        'period_start': periodStart,
        'period_end': periodEnd,
      },
    );
    return ExecutiveSummary.fromJson(response.data!);
  }

  @override
  Future<Uint8List> pdf({
    required String periodStart,
    required String periodEnd,
  }) async {
    final response = await _dio.get<List<int>>(
      '/reports/executive-summary/export/pdf',
      queryParameters: {
        'period_start': periodStart,
        'period_end': periodEnd,
      },
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const []);
  }
}
