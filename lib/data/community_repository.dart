abstract class CommunityRepository {
  /// Returns published community items (announcements and advisories).
  /// Optional [type] filters by `announcement` or `advisory`.
  Future<List<Map<String, dynamic>>> items({String? type});

  /// Returns Barangay Santolan evacuation centers.
  Future<List<Map<String, dynamic>>> evacuationCenters();

  /// Returns verified emergency directory contacts.
  Future<List<Map<String, dynamic>>> emergencyContacts();

  /// Returns disaster preparedness tips and checklists.
  Future<List<Map<String, dynamic>>> tips();
}
