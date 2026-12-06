import 'api_client.dart';
import 'api_exception.dart';
import 'attendance_repository.dart';

class ApiAttendanceRepository implements AttendanceRepository {
  final ApiClient _apiClient;

  ApiAttendanceRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<Map<String, dynamic>> checkIn(
    int operationId,
    String code, {
    bool recordedOffline = false,
    String? clientRecordedAt,
  }) async {
    final body = <String, dynamic>{
      'code': code.trim(),
      if (recordedOffline) 'recorded_offline': true,
      if (recordedOffline &&
          clientRecordedAt != null &&
          clientRecordedAt.trim().isNotEmpty)
        'client_recorded_at': clientRecordedAt.trim(),
    };

    final response = await _apiClient.post(
      'operations/$operationId/checkin',
      body: body,
    );

    final data = response['data'];
    if (data is! Map) {
      throw ApiException(message: 'Unexpected check-in response from server.');
    }

    return Map<String, dynamic>.from(data);
  }

  @override
  Future<Map<String, dynamic>> checkOut(
    int operationId, {
    bool recordedOffline = false,
    String? clientCheckoutAt,
  }) async {
    final body = recordedOffline
        ? <String, dynamic>{
            'recorded_offline': true,
            if (clientCheckoutAt != null && clientCheckoutAt.trim().isNotEmpty)
              'client_checkout_at': clientCheckoutAt.trim(),
          }
        : null;

    final response = await _apiClient.post(
      'operations/$operationId/checkout',
      body: body,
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
