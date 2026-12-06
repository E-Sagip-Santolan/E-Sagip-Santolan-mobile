abstract class AttendanceRepository {
  Future<Map<String, dynamic>> checkIn(
    int operationId,
    String code, {
    bool recordedOffline = false,
    String? clientRecordedAt,
  });

  Future<Map<String, dynamic>> checkOut(
    int operationId, {
    bool recordedOffline = false,
    String? clientCheckoutAt,
  });

  /// Returns `{ 'records': List<Map<String, dynamic>>, 'total_hours': double }`.
  Future<Map<String, dynamic>> history();
}
