import '../../core/http/app_failure.dart';
import '../api/notification_api.dart';
import '../models/notification.dart';

class NotificationRepository {
  NotificationRepository(this._api);

  final NotificationApi _api;

  Future<NotificationSummaryData> summary() =>
      mapDioFailure(_api.summary);

  Future<void> markRead(String recipientId) =>
      mapDioFailure(() => _api.markRead(recipientId));

  Future<void> markAllRead() => mapDioFailure(_api.markAllRead);
}
