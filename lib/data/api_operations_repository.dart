import 'api_client.dart';
import 'api_exception.dart';
import 'operations_repository.dart';

class ApiOperationsRepository implements OperationsRepository {
  final ApiClient _apiClient;

  ApiOperationsRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<List<Map<String, dynamic>>> list() async {
    final response = await _apiClient.get('operations');
    final data = response['data'];

    if (data is! List) {
      return [];
    }

    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  @override
  Future<Map<String, dynamic>> detail(int id) async {
    final response = await _apiClient.get('operations/$id');
    final data = response['data'];

    if (data is! Map) {
      throw ApiException(
        message: 'Operation not found.',
        statusCode: 404,
      );
    }

    return Map<String, dynamic>.from(data);
  }

  @override
  Future<Map<String, dynamic>> signup(
    int id, {
    required bool safetyAcknowledged,
    String? reminderVersion,
  }) async {
    final version = (reminderVersion != null && reminderVersion.trim().isNotEmpty)
        ? reminderVersion.trim()
        : '1.0';

    await _apiClient.post(
      'operations/$id/signup',
      body: {
        'safety_acknowledged': safetyAcknowledged,
        'reminder_version': version,
      },
    );

    return detail(id);
  }

  @override
  Future<Map<String, dynamic>> cancel(int id) async {
    await _apiClient.post('operations/$id/cancel-signup');
    return detail(id);
  }

  @override
  Future<List<Map<String, dynamic>>> myOperations() async {
    final response = await _apiClient.get('my-tasks');
    final data = response['data'];

    if (data is! List) {
      return [];
    }

    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  /// Fetches TOPSIS-ranked recommended operations (`GET /api/operations/recommended`)
  /// with `match_percent`, `skill_gap_warning`, and `distance_km`.
  Future<List<Map<String, dynamic>>> recommended({int limit = 15}) async {
    final response = await _apiClient.get(
      'operations/recommended?limit=$limit',
    );
    final data = response['data'];

    if (data is! List) {
      return [];
    }

    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }
}
