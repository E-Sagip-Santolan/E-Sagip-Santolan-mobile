import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_exception.dart';
import 'auth_repository.dart';

class AuthController extends ChangeNotifier {
  final AuthRepository authRepository;

  bool _initialized = false;

  bool get initialized => _initialized;

  AuthController(this.authRepository);

  Future<void> initialize() async {
    await _run(
      () async {
        _user = await authRepository.me();
      },
      silentOn401: true,
    );
    _initialized = true;
    notifyListeners();
  }

  Map<String, dynamic>? _user;
  bool _loading = false;
  String? _error;
  Map<String, List<String>> _fieldErrors = const {};
  bool _isWakingServer = false;

  Map<String, dynamic>? get user => _user;
  bool get loading => _loading;
  String? get error => _error;
  Map<String, List<String>> get fieldErrors => _fieldErrors;
  bool get isWakingServer => _isWakingServer;
  bool get isLoggedIn => _user != null;

  String get accountStatus => _user?['status']?.toString() ?? '';

  Future<void> register(Map<String, dynamic> data) async {
    await _run(
      () async {
        _user = await authRepository.register(data);
      },
      treat401AsSessionExpired: false,
    );
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _run(
      () async {
        _user = await authRepository.login(
          email: email,
          password: password,
        );
      },
      treat401AsSessionExpired: false,
    );
  }

  Future<void> logout() async {
    await _run(
      () async {
        await authRepository.logout();
        _user = null;
      },
      silentOn401: true,
    );
  }

  Future<void> loadUser() async {
    await _run(() async {
      _user = await authRepository.me();
    });
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    await _run(() async {
      _user = await authRepository.updateProfile(data);
    });
  }

  Future<bool> resubmitRegistration(Map<String, dynamic> data) async {
    await _run(() async {
      _user = await authRepository.resubmitRegistration(data);
    });
    return _error == null;
  }

  Future<String?> checkEmailAvailability(String email) {
    return authRepository.checkEmailAvailability(email);
  }

  void clearError() {
    _error = null;
    _fieldErrors = const {};
    notifyListeners();
  }

  String _formatApiError(ApiException e) {
    if (e.fieldErrors.isNotEmpty) {
      final firstMessages = e.fieldErrors.values.first;
      if (firstMessages.isNotEmpty && firstMessages.first.trim().isNotEmpty) {
        return firstMessages.first.trim();
      }
    }
    return e.message;
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool treat401AsSessionExpired = true,
    bool silentOn401 = false,
  }) async {
    _loading = true;
    _isWakingServer = false;
    _error = null;
    _fieldErrors = const {};
    notifyListeners();

    final wakeUpTimer = Timer(
      const Duration(seconds: 5),
      () {
        if (_loading) {
          _isWakingServer = true;
          notifyListeners();
        }
      },
    );

    try {
      await action();
    } catch (e) {
      if (e is ApiException) {
        _fieldErrors = e.fieldErrors;
        if (e.statusCode == 401 && treat401AsSessionExpired) {
          _user = null;
          _error = silentOn401
              ? null
              : 'Your session expired. Please sign in again.';
        } else {
          _error = _formatApiError(e);
        }
      } else if (e is StateError) {
        _error = e.message;
      } else {
        _error = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      }
    } finally {
      wakeUpTimer.cancel();
      _loading = false;
      _isWakingServer = false;
      notifyListeners();
    }
  }
}
