abstract class OperationsRepository {
  Future<List<Map<String, dynamic>>> list();

  Future<Map<String, dynamic>> detail(int id);

  Future<Map<String, dynamic>> signup(
    int id, {
    required bool safetyAcknowledged,
    String? reminderVersion,
  });

  Future<Map<String, dynamic>> cancel(int id);

  Future<List<Map<String, dynamic>>> myOperations();
}
