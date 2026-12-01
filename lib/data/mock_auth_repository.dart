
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
  Future<void> logout() async {
    _currentUser = null;
  }

  @override
  Future<Map<String, dynamic>?> me() async {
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

    return {
      ...data,
      'email': email,
      'status': status,
      'rejection_reason': rejectionReason,
    };
  }
}
