import 'package:dio/dio.dart';

abstract interface class HomeApi {
  Future<Map<String, dynamic>> myWork();

  Future<List<Map<String, dynamic>>> auditPlans({required bool mine});

  Future<List<Map<String, dynamic>>> fiveSSchedules(String? userId);

  Future<List<Map<String, dynamic>>> p3Schedules(String? userId);

  Future<List<Map<String, dynamic>>> correctiveActions();
}

class HttpHomeApi implements HomeApi {
  HttpHomeApi(this._dio);

  final Dio _dio;

  @override
  Future<Map<String, dynamic>> myWork() async {
    final response = await _dio.get<Map<String, dynamic>>('/home/my-work');
    return response.data ?? const {};
  }

  Future<List<Map<String, dynamic>>> _items(
    String path,
    Map<String, dynamic> query,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: query,
    );
    return (response.data?['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  @override
  Future<List<Map<String, dynamic>>> auditPlans({required bool mine}) =>
      _items('/audit-plans', {
        'mine': mine.toString(),
        'page': 1,
        'page_size': 500,
      });

  @override
  Future<List<Map<String, dynamic>>> fiveSSchedules(String? userId) => _items(
    '/five-s-schedules',
    {'assessor_user_id': ?userId, 'page': 1, 'page_size': 500},
  );

  @override
  Future<List<Map<String, dynamic>>> p3Schedules(String? userId) => _items(
    '/p3-schedules',
    {'assessor_user_id': ?userId, 'page': 1, 'page_size': 500},
  );

  @override
  Future<List<Map<String, dynamic>>> correctiveActions() => _items(
    '/corrective-actions',
    {'page': 1, 'page_size': 500},
  );
}
