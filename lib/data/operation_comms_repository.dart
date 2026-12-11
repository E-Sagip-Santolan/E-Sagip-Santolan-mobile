import 'api_client.dart';

class OperationMessagesResult {
  final List<Map<String, dynamic>> messages;
  final bool isLocked;

  const OperationMessagesResult({
    required this.messages,
    required this.isLocked,
  });
}

/// API client for Day 4 Scoped Operation Announcements & Auto-Locking Team Chat:
/// - `GET /api/operations/{id}/updates`
/// - `GET /api/operations/{id}/messages?after_id=`
/// - `POST /api/operations/{id}/messages`
class OperationCommsRepository {
  final ApiClient _apiClient;

  OperationCommsRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<List<Map<String, dynamic>>> fetchUpdates(int operationId) async {
    final response = await _apiClient.get('operations/$operationId/updates');
    final data = response['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<OperationMessagesResult> fetchMessages(
    int operationId, {
    int? afterId,
  }) async {
    final query = afterId != null ? '?after_id=$afterId' : '';
    final response =
        await _apiClient.get('operations/$operationId/messages$query');
    final data = response['data'];
    final meta = response['meta'];

    final messages = data is List
        ? data
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    final isLocked = meta is Map && meta['is_locked'] == true;
    return OperationMessagesResult(messages: messages, isLocked: isLocked);
  }

  Future<Map<String, dynamic>> sendMessage(
    int operationId,
    String body,
  ) async {
    final response = await _apiClient.post(
      'operations/$operationId/messages',
      body: {'body': body.trim()},
    );
    final data = response['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const {};
  }
}
