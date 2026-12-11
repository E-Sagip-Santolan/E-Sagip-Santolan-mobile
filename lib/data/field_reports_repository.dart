import 'package:http/http.dart' as http;

import 'api_client.dart';

/// API client for Day 3 Post-Disaster Rehab Field Reports & Live Community Map:
/// - `GET /api/field-reports`
/// - `POST /api/field-reports` (multipart with optional photo)
/// - `POST /api/field-reports/{id}/upvote`
/// - `GET /api/community/map`
class FieldReportsRepository {
  final ApiClient _apiClient;

  FieldReportsRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<List<Map<String, dynamic>>> fetchFieldReports({
    String? hazardType,
    String? zoneCode,
  }) async {
    final params = <String>[];
    if (hazardType != null && hazardType.isNotEmpty) {
      params.add('hazard_type=${Uri.encodeQueryComponent(hazardType)}');
    }
    if (zoneCode != null && zoneCode.isNotEmpty) {
      params.add('zone_code=${Uri.encodeQueryComponent(zoneCode)}');
    }
    final query = params.isEmpty ? '' : '?${params.join('&')}';
    final response = await _apiClient.get('field-reports$query');
    final data = response['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> submitFieldReport({
    required String title,
    required String description,
    required String hazardType,
    required String zoneCode,
    String? locationDetail,
    String? photoPath,
  }) async {
    final fields = <String, String>{
      'title': title.trim(),
      'description': description.trim(),
      'hazard_type': hazardType,
      'zone_code': zoneCode,
      if (locationDetail != null && locationDetail.trim().isNotEmpty)
        'location_detail': locationDetail.trim(),
    };

    if (photoPath != null && photoPath.isNotEmpty) {
      final file = await http.MultipartFile.fromPath('photo', photoPath);
      final response = await _apiClient.postMultipart(
        'field-reports',
        fields: fields,
        files: [file],
      );
      final data = response['data'];
      if (data is Map) return Map<String, dynamic>.from(data);
      return const {};
    }

    final response = await _apiClient.post('field-reports', body: fields);
    final data = response['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  Future<Map<String, dynamic>> toggleUpvote(int id) async {
    final response = await _apiClient.post('field-reports/$id/upvote');
    final data = response['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  Future<Map<String, dynamic>> fetchCommunityMap() async {
    final response = await _apiClient.get('community/map');
    final data = response['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    if (data is List) {
      return {'zones': data};
    }
    return const {};
  }
}
