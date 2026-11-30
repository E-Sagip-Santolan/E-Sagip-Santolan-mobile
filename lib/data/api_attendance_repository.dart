import 'api_client.dart';
import 'api_exception.dart';
import 'attendance_repository.dart';

class ApiAttendanceRepository implements AttendanceRepository {
  final ApiClient _apiClient;

  ApiAttendanceRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<Map<String, dynamic>> checkIn(int operationId, String code) async {
    final response = await _apiClient.post(
      'operations/$operationId/checkin',
      body: {'code': code.trim()},
    );

    final data = response['data'];
    if (data is! Map) {
      throw ApiException(message: 'Unexpected check-in response from server.');
    }

    return Map<String, dynamic>.from(data);
  }

  @override
  Future<Map<String, dynamic>> checkOut(int operationId) async {
    final response = await _apiClient.post(
      'operations/$operationId/checkout',
    );

    final data = response['data'];
    if (data is! Map) {
      throw ApiException(message: 'Unexpected check-out response from server.');
    }

    return Map<String, dynamic>.from(data);
  }

  @override
  Future<Map<String, dynamic>> history() async {
    final response = await _apiClient.get('me/attendance');
    final data = response['data'];

    if (data is! Map) {
      return {'records': <Map<String, dynamic>>[], 'total_hours': 0.0};
    }

    final rawRecords = data['records'];
    final records = rawRecords is List
        ? rawRecords
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    final rawTotal = data['total_hours'];
    final totalHours = rawTotal is num
        ? rawTotal.toDouble()
        : double.tryParse(rawTotal?.toString() ?? '') ?? 0.0;

    return {
      'records': records,
      'total_hours': totalHours,
    };
  }
}
