import '../config/app_config.dart';
import '../models/community.dart';
import '../models/page_result.dart';
import 'api_client.dart';

class NotificationService {
  NotificationService(this._api);
  final ApiClient _api;

  Future<PageResult<AppNotification>> list({int page = 0}) async => PageResult.fromJson(
      await _api.get('/api/notifications', {'page': page, 'size': AppConfig.pageSize}), AppNotification.fromJson);

  Future<int> unreadCount() async => await _api.get('/api/notifications/unread-count') as int;

  Future<void> markRead(String id) => _api.patch('/api/notifications/$id/read');

  Future<void> markAllRead() => _api.patch('/api/notifications/read-all');
}
