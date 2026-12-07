
import 'api_exception.dart';
import 'auth_repository.dart';

class MockAuthRepository implements AuthRepository {
  Map<String, dynamic>? _currentUser;
  final Set<String> _registeredEmails = {'taken@example.com'};

  @override
  Future<Map<String, dynamic>> register(
    Map<String, dynamic> data,
  ) async {
    await Future.delayed(const Duration(seconds: 1));

    final email = data['email'].toString().toLowerCase();
    _registeredEmails.add(email);

    _currentUser = _createUser(data, email);

    return _currentUser!;
  }

  @override
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(seconds: 1));

    final normalizedEmail = email.toLowerCase();

    _currentUser = _createUser({
      'name': 'E-Sagip Volunteer',
      'email': normalizedEmail,
    }, normalizedEmail);

    return _currentUser!;
  }

  @override
  Future<GoogleAuthResult> signInWithGoogle(String idToken) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (idToken.startsWith('new:')) {
      final parts = idToken.split(':');
      final email = parts.length > 1 && parts[1].isNotEmpty
          ? parts[1]
          : 'new.volunteer@gmail.com';
      final name = parts.length > 2 && parts[2].isNotEmpty
          ? parts[2]
          : 'Juan Dela Cruz';
      return GoogleAuthResult(
        needsRegistration: true,
        googleProfile: {'name': name, 'email': email},
        idToken: idToken,
        message: 'Complete volunteer registration to continue.',
      );
    }

    _currentUser = _createUser(
      {
        'name': 'Juan Dela Cruz',
        'email': 'juan.volunteer@gmail.com',
        'email_verified_at': DateTime.now().toIso8601String(),
        'auth_provider': 'google',
        'google_linked': true,
      },
      'juan.volunteer@gmail.com',
    );

    return GoogleAuthResult(
      needsRegistration: false,
      user: _currentUser,
      idToken: idToken,
      message: 'Logged in with Google.',
    );
  }

  @override
  Future<Map<String, dynamic>> linkGoogleAccount(String idToken) async {
    await Future.delayed(const Duration(milliseconds: 250));
    if (_currentUser == null) {
      throw ApiException(message: 'Unauthenticated.', statusCode: 401);
    }
    if (_currentUser!['google_linked'] == true) {
      throw ApiException(
        message: 'Google account is already linked.',
        statusCode: 409,
      );
    }
    final verifiedAt = _currentUser!['email_verified_at'] ??
        DateTime.now().toIso8601String();
    _currentUser = {
      ..._currentUser!,
      'google_linked': true,
      'email_verified_at': verifiedAt,
    };
    return {
      'data': {
        'auth_provider': _currentUser!['auth_provider'] ?? 'local',
        'google_linked': true,
        'email_verified_at': verifiedAt,
      },
      'message': 'Google account linked.',
    };
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
  }

  @override
  Future<Map<String, dynamic>> logoutAllDevices() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _currentUser = null;
    return {
      'data': {'revoked_tokens': 2},
      'message': 'Logged out from all devices.',
    };
  }

  @override
  Future<Map<String, dynamic>?> me() async {
    return _currentUser;
  }

  @override
  Future<Map<String, dynamic>?> cachedUser() async {
    return _currentUser;
  }

  @override
  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> data,
  ) async {
    if (_currentUser == null) {
      throw Exception('No logged-in user.');
    }

    _currentUser = {
      ..._currentUser!,
      ...data,
    };

    return _currentUser!;
  }

  @override
  Future<Map<String, dynamic>> resubmitRegistration(
    Map<String, dynamic> data,
  ) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (_currentUser == null) {
      throw Exception('No logged-in user.');
    }

    _currentUser = {
      ..._currentUser!,
      ...data,
      'status': 'pending',
      'rejection_reason': null,
    };

    return _currentUser!;
  }

  @override
  Future<Map<String, dynamic>> sendEmailVerificationCode() async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (_currentUser == null) {
      throw ApiException(message: 'Unauthenticated.', statusCode: 401);
    }
    if (_currentUser!['email_verified_at'] != null) {
      throw ApiException(
        message: 'Your email address is already verified.',
        statusCode: 409,
      );
    }
    return {
      'data': {
        'email': _currentUser!['email'] ?? 'volunteer@example.com',
        'expires_in_minutes': 15,
      },
      'message': 'Verification code sent to your email.',
    };
  }

  @override
  Future<Map<String, dynamic>> verifyEmailCode(String code) async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (_currentUser == null) {
      throw ApiException(message: 'Unauthenticated.', statusCode: 401);
    }
    if (code.trim() != '123456') {
      throw ApiException(
        message: 'Invalid or expired verification code.',
        fieldErrors: const {
          'code': ['Invalid or expired verification code.'],
        },
        statusCode: 422,
      );
    }
    final verifiedAt = DateTime.now().toIso8601String();
    _currentUser = {
      ..._currentUser!,
      'email_verified_at': verifiedAt,
    };
    return {
      'data': {'email_verified_at': verifiedAt},
      'message': 'Email verified successfully.',
    };
  }

  @override
  Future<Map<String, dynamic>> requestPasswordReset(String email) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return {
      'data': {'expires_in_minutes': 15},
      'message':
          'If an active account exists for that email, a 6-digit reset code has been sent.',
    };
  }

  @override
  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));
    if (code.trim() != '123456') {
      throw ApiException(
        message: 'Invalid or expired reset code.',
        fieldErrors: const {
          'code': ['Invalid or expired reset code.'],
        },
        statusCode: 422,
      );
    }
    if (password != passwordConfirmation) {
      throw ApiException(
        message: 'Passwords do not match.',
        fieldErrors: const {
          'password': ['The password confirmation does not match.'],
        },
        statusCode: 422,
      );
    }
    return {
      'data': null,
      'message':
          'Password reset successfully. Please sign in with your new password.',
    };
  }

  @override
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));
    if (currentPassword == 'wrong') {
      throw ApiException(
        message: 'The current password is incorrect.',
        fieldErrors: const {
          'current_password': ['The current password is incorrect.'],
        },
        statusCode: 422,
      );
    }
    if (password == currentPassword) {
      throw ApiException(
        message: 'New password must be different from your current password.',
        fieldErrors: const {
          'password': [
            'The password and current password must be different.',
          ],
        },
        statusCode: 422,
      );
    }
    if (_currentUser != null) {
      _currentUser = {
        ..._currentUser!,
        'must_change_password': false,
      };
    }
    return {
      'data': {'must_change_password': false},
      'message': 'Password updated successfully.',
    };
  }

  @override
  Future<Map<String, dynamic>> deactivateAccount(String password) async {
    await Future.delayed(const Duration(milliseconds: 250));
    if (password.trim().isEmpty || password == 'wrong') {
      throw ApiException(
        message: 'The password you entered is incorrect.',
        fieldErrors: const {
          'password': ['The password you entered is incorrect.'],
        },
        statusCode: 422,
      );
    }

    final id = _currentUser?['id'] ?? 12;
    final now = DateTime.now();
    final deadline = now.add(const Duration(days: 60));
    _currentUser = null;

    return {
      'data': {
        'id': id,
        'deleted_at': now.toUtc().toIso8601String(),
        'recovery_deadline': deadline.toUtc().toIso8601String(),
        'cancelled_future_signups': 0,
      },
      'message':
          'Account deactivated. You have 60 days to request recovery from BDRRMC before personal data is permanently anonymized.',
    };
  }

  @override
  Future<String?> checkEmailAvailability(String email) async {
    final normalized = email.trim().toLowerCase();
    if (_registeredEmails.contains(normalized)) {
      return 'This email is already used.';
    }
    return null;
  }

  Map<String, dynamic> _createUser(
    Map<String, dynamic> data,
    String email,
  ) {
    String status = 'approved';
    String? rejectionReason;

    if (email.startsWith('pending')) {
      status = 'pending';
    } else if (email.startsWith('rejected')) {
      status = 'rejected';
      rejectionReason = 'Your application did not meet the requirements.';
    }

    final hasGoogleToken = data['google_id_token'] != null &&
        data['google_id_token'].toString().trim().isNotEmpty;

    return {
      ...data,
      'email': email,
      'status': status,
      'rejection_reason': rejectionReason,
      'must_change_password': data['must_change_password'] ?? false,
      'email_verified_at': data['email_verified_at'] ??
          (hasGoogleToken ? DateTime.now().toIso8601String() : null),
      'auth_provider':
          data['auth_provider'] ?? (hasGoogleToken ? 'google' : 'local'),
      'google_linked': data['google_linked'] ?? hasGoogleToken,
    };
  }
}
