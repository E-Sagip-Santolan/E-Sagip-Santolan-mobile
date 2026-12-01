import 'api_client.dart';
import 'community_repository.dart';

class ApiCommunityRepository implements CommunityRepository {
  final ApiClient _apiClient;

  ApiCommunityRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! List) return [];
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  @override
  Future<List<Map<String, dynamic>>> items({String? type}) async {
    final trimmedType = type?.trim();
    final endpoint = (trimmedType != null && trimmedType.isNotEmpty)
        ? 'community?type=${Uri.encodeQueryComponent(trimmedType)}'
        : 'community';

    final response = await _apiClient.get(endpoint);
    return _extractList(response);
  }

  @override
  Future<List<Map<String, dynamic>>> evacuationCenters() async {
    final response = await _apiClient.get('evacuation-centers');
    return _extractList(response);
  }

  @override
  Future<List<Map<String, dynamic>>> emergencyContacts() async {
    final response = await _apiClient.get('emergency-contacts');
    return _extractList(response);
  }

  @override
  Future<List<Map<String, dynamic>>> tips() async {
    final response = await _apiClient.get('preparedness-tips');
    return _extractList(response);
  }
}
