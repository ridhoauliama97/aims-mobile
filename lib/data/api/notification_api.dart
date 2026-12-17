import 'package:dio/dio.dart';

import '../models/notification.dart';

abstract interface class NotificationApi {
  Future<NotificationSummaryData> summary();

  Future<void> markRead(String recipientId);

  Future<void> markAllRead();
}

class HttpNotificationApi implements NotificationApi {
  HttpNotificationApi(this._dio);

  final Dio _dio;

  @override
  Future<NotificationSummaryData> summary() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/notifications/summary',
    );
    return NotificationSummaryData.fromJson(response.data!);
  }

  @override
  Future<void> markRead(String recipientId) async {
    await _dio.post<void>('/notifications/$recipientId/read');
  }

  @override
  Future<void> markAllRead() async {
    await _dio.post<void>('/notifications/read-all');
  }
}
