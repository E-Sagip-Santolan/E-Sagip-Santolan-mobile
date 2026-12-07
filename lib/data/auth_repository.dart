class GoogleAuthResult {
  final bool needsRegistration;
  final Map<String, dynamic>? user;
  final Map<String, dynamic>? googleProfile;
  final String idToken;
  final String message;

  const GoogleAuthResult({
    required this.needsRegistration,
    this.user,
    this.googleProfile,
    required this.idToken,
    required this.message,
  });
}

abstract class AuthRepository {
  Future<Map<String, dynamic>> register(
    Map<String, dynamic> data,
  );

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  });

  /// Verifies a Google ID token (`POST /api/auth/google`), returning either an
  /// authenticated existing volunteer or `needsRegistration: true` with profile
  /// data to pre-fill normal volunteer registration.
  Future<GoogleAuthResult> signInWithGoogle(String idToken);

  /// Links a Google account to the currently signed-in volunteer
  /// (`POST /api/me/google/link`).
  Future<Map<String, dynamic>> linkGoogleAccount(String idToken);

  Future<void> logout();

  /// Revokes all active Sanctum tokens across all devices (`POST /api/logout-all`).
  Future<Map<String, dynamic>> logoutAllDevices();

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

  /// Sends a 6-digit email verification OTP (`POST /api/me/email-verification/send`).
  Future<Map<String, dynamic>> sendEmailVerificationCode();

  /// Verifies the signed-in volunteer's email with a 6-digit OTP
  /// (`POST /api/me/email-verification/verify`).
  Future<Map<String, dynamic>> verifyEmailCode(String code);

  /// Requests a 6-digit password reset OTP (`POST /api/forgot-password`).
  Future<Map<String, dynamic>> requestPasswordReset(String email);

  /// Resets a forgotten password using a 6-digit OTP (`POST /api/reset-password`).
  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  });

  /// Changes the signed-in user's password (`POST /api/me/change-password`).
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  });

  /// Self-deactivates the volunteer's account (`POST /api/me/deactivate`)
  /// after confirming their current [password].
  Future<Map<String, dynamic>> deactivateAccount(String password);

  /// Returns an error message if [email] is already taken/invalid, or `null` if available.
  Future<String?> checkEmailAvailability(String email);
}
