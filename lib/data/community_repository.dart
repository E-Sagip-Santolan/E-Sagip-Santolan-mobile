abstract class CommunityRepository {
  /// Returns published community items (announcements, advisories, emergency alerts).
  /// Optional [type] filters by `announcement`, `advisory`, or `emergency_alert`.
  Future<List<Map<String, dynamic>>> items({String? type});

  /// Returns Barangay Santolan evacuation centers.
  Future<List<Map<String, dynamic>>> evacuationCenters();

  /// Returns verified emergency directory contacts.
  Future<List<Map<String, dynamic>>> emergencyContacts();

  /// Returns disaster preparedness tips and checklists.
  Future<List<Map<String, dynamic>>> tips();
}
