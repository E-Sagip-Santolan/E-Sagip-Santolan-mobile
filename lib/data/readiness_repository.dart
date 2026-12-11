import 'api_client.dart';

/// API client for Day 3 Volunteer Readiness, Go-Bag Checklist & Micro-Training:
/// - `GET /api/me/readiness`
/// - `PATCH /api/me/readiness`
/// - `GET /api/training-modules`
/// - `GET /api/training-modules/{id}`
/// - `POST /api/training-modules/{id}/quiz`
class ReadinessRepository {
  final ApiClient _apiClient;

  ReadinessRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<Map<String, dynamic>> fetchReadiness() async {
    final response = await _apiClient.get('me/readiness');
    final data = response['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const {};
  }

  Future<Map<String, dynamic>> updateReadiness({
    bool? standbyEnabled,
    String? availability,
    List<String>? goBagItems,
  }) async {
    final body = <String, dynamic>{};
    if (standbyEnabled != null) body['standby_enabled'] = standbyEnabled;
    if (availability != null) body['availability'] = availability;
    if (goBagItems != null) body['go_bag_items'] = goBagItems;

    final response = await _apiClient.patch('me/readiness', body: body);
    final data = response['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const {};
  }

  Future<List<Map<String, dynamic>>> fetchTrainingModules({
    String? hazardType,
  }) async {
    final query = (hazardType != null && hazardType.isNotEmpty)
        ? '?hazard_type=${Uri.encodeQueryComponent(hazardType)}'
        : '';
    final response = await _apiClient.get('training-modules$query');
    final data = response['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> fetchTrainingModule(int id) async {
    final response = await _apiClient.get('training-modules/$id');
    final data = response['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const {};
  }

  Future<Map<String, dynamic>> submitQuiz(
    int moduleId,
    List<int> answers,
  ) async {
    final response = await _apiClient.post(
      'training-modules/$moduleId/quiz',
      body: {'answers': answers},
    );
    final data = response['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const {};
  }
}
