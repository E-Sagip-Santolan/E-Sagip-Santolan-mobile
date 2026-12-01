
abstract class AuthRepository {
  Future<Map<String, dynamic>> register(
    Map<String, dynamic> data,
  );

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  });

  Future<void> logout();

  Future<Map<String, dynamic>?> me();

  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> data,
  );

  Future<Map<String, dynamic>> resubmitRegistration(
    Map<String, dynamic> data,
  );

  /// Returns an error message if [email] is already taken/invalid, or `null` if available.
  Future<String?> checkEmailAvailability(String email);
}
