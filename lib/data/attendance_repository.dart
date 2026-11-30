abstract class AttendanceRepository {
  Future<Map<String, dynamic>> checkIn(int operationId, String code);

  Future<Map<String, dynamic>> checkOut(int operationId);

  /// Returns `{ 'records': List<Map<String, dynamic>>, 'total_hours': double }`.
  Future<Map<String, dynamic>> history();
}
