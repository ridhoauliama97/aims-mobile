import 'package:dio/dio.dart';

import '../models/bulk_action.dart';

abstract interface class BulkActionApi {
  Future<BulkCancelResult> cancelFindings({
    required List<String> ids,
    required String reason,
  });

  Future<BulkCancelResult> cancelCapas({
    required List<String> ids,
    required String reason,
  });
}

class HttpBulkActionApi implements BulkActionApi {
  HttpBulkActionApi(this._dio);

  final Dio _dio;

  @override
  Future<BulkCancelResult> cancelFindings({
    required List<String> ids,
    required String reason,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/findings/bulk-cancel',
      data: {'ids': ids, 'reason': reason},
    );
    return BulkCancelResult.fromJson(response.data!);
  }

  @override
  Future<BulkCancelResult> cancelCapas({
    required List<String> ids,
    required String reason,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/corrective-actions/bulk-cancel',
      data: {'ids': ids, 'reason': reason},
    );
    return BulkCancelResult.fromJson(response.data!);
  }
}
