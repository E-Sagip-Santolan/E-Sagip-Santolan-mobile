import 'api_client.dart';

class NotificationsResult {
  final List<Map<String, dynamic>> items;
  final int unreadCount;

  const NotificationsResult({
    required this.items,
    required this.unreadCount,
  });
}

/// API client for in-app notifications:
/// - `GET /api/notifications`
/// - `POST /api/notifications/{id}/read`
/// - `POST /api/notifications/read-all`
class NotificationsRepository {
  final ApiClient _apiClient;

  NotificationsRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<NotificationsResult> fetchNotifications() async {
    final response = await _apiClient.get('notifications');
    final rawData = response['data'];

    List<dynamic> rawList = const [];
    int? parsedUnread;

    if (rawData is List) {
      rawList = rawData;
    } else if (rawData is Map) {
      final mapData = Map<String, dynamic>.from(rawData);
      final nested = mapData['notifications'] ?? mapData['items'] ?? mapData['data'];
      if (nested is List) {
        rawList = nested;
      }
      if (mapData['unread_count'] is num) {
        parsedUnread = (mapData['unread_count'] as num).toInt();
      }
    }

    if (parsedUnread == null && response['unread_count'] is num) {
      parsedUnread = (response['unread_count'] as num).toInt();
    }
    if (parsedUnread == null && response['meta'] is Map) {
      final meta = response['meta'] as Map;
      if (meta['unread_count'] is num) {
        parsedUnread = (meta['unread_count'] as num).toInt();
      }
    }

    final items = rawList
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final computedUnread =
        items.where((item) => item['read_at'] == null).length;

    return NotificationsResult(
      items: items,
      unreadCount: parsedUnread ?? computedUnread,
    );
  }

  Future<void> markAsRead(int id) async {
    await _apiClient.post('notifications/$id/read');
  }

  Future<void> markAllAsRead() async {
    await _apiClient.post('notifications/read-all');
  }
}
