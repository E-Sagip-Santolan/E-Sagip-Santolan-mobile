abstract class GuideRepository {
  /// Sends [question] to the E-Sagip Guide and returns:
  /// `{ answer, urgent, source, sources, contacts }`.
  Future<Map<String, dynamic>> ask(String question);
}
