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

  /// Returns the last signed-in user profile cached locally for offline mode,
  /// or `null` if no cached session exists.
  Future<Map<String, dynamic>?> cachedUser();

  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> data,
  );

  Future<Map<String, dynamic>> resubmitRegistration(
    Map<String, dynamic> data,
  );

  /// Self-deactivates the volunteer's account (`POST /api/me/deactivate`)
  /// after confirming their current [password].
  Future<Map<String, dynamic>> deactivateAccount(String password);

  /// Returns an error message if [email] is already taken/invalid, or `null` if available.
  Future<String?> checkEmailAvailability(String email);
}
