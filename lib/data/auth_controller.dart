import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_exception.dart';
import 'auth_repository.dart';

class AuthController extends ChangeNotifier {
  final AuthRepository authRepository;

  bool _initialized = false;
  Map<String, dynamic>? _cachedStartupUser;
  bool _isOfflineMode = false;

  bool get initialized => _initialized;
  bool get isOfflineMode => _isOfflineMode;
  bool get canContinueOffline => !_initialized && _cachedStartupUser != null;

  AuthController(this.authRepository);

  Future<void> initialize() async {
    // Load any locally cached session immediately so the splash screen can
    // offer an instant "Continue Offline" option if the server is slow/offline.
    try {
      _cachedStartupUser = await authRepository.cachedUser();
      if (_cachedStartupUser != null) {
        notifyListeners();
      }
    } catch (_) {
      _cachedStartupUser = null;
    }

    _loading = true;
    _isWakingServer = false;
    _error = null;
    _fieldErrors = const {};
    notifyListeners();

    final wakeUpTimer = Timer(
      const Duration(seconds: 4),
      () {
        if (_loading && !_initialized) {
          _isWakingServer = true;
          notifyListeners();
        }
      },
    );

    try {
      final freshUser = await authRepository.me();
      if (_initialized && _isOfflineMode && freshUser == null) {
        // User already tapped Continue Offline; keep offline session if null.
      } else {
        _user = freshUser;
        _isOfflineMode = false;
      }
    } catch (e) {
      if (e is ApiException && e.statusCode == 401) {
        _user = null;
        _cachedStartupUser = null;
        _isOfflineMode = false;
      } else if (_cachedStartupUser != null) {
        // Network/timeout/5xx error with a valid cached session -> stay logged
        // in offline instead of kicking the volunteer back to the login screen.
        _user = _cachedStartupUser;
        _isOfflineMode = true;
      } else {
        _user = null;
        _isOfflineMode = false;
      }
    } finally {
      wakeUpTimer.cancel();
      _loading = false;
      _isWakingServer = false;
      _initialized = true;
      notifyListeners();
    }
  }

  /// Immediately enters the app using the locally cached volunteer session
  /// without waiting for the startup `/me` request to finish.
  void continueOffline() {
    if (_cachedStartupUser == null) return;
    _user = _cachedStartupUser;
    _isOfflineMode = true;
    _initialized = true;
    _loading = false;
    _isWakingServer = false;
    _error = null;
    notifyListeners();
  }

  /// Switches an active session into offline mode when the user opts to
  /// continue offline during a slow server wake-up.
  void enterOfflineMode() {
    if (_user == null && _cachedStartupUser != null) {
      _user = _cachedStartupUser;
    }
    _isOfflineMode = true;
    _loading = false;
    _isWakingServer = false;
    notifyListeners();
  }

  /// Attempts to reconnect to `/me` and refresh the live session.
  /// Keeps the cached volunteer logged in if still offline.
  Future<bool> reconnect() async {
    try {
      final freshUser = await authRepository.me();
      if (freshUser != null) {
        _user = freshUser;
        _cachedStartupUser = freshUser;
        _isOfflineMode = false;
        _error = null;
        notifyListeners();
        return true;
      }
      return false;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        _user = null;
        _cachedStartupUser = null;
        _isOfflineMode = false;
        _error = 'Your session expired. Please sign in again.';
        notifyListeners();
      }
      return false;
    } catch (_) {
      _isOfflineMode = true;
      notifyListeners();
      return false;
    }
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
        _cachedStartupUser = _user;
        _isOfflineMode = false;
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
        _cachedStartupUser = _user;
        _isOfflineMode = false;
      },
      treat401AsSessionExpired: false,
    );
  }

  Future<void> logout() async {
    await _run(
      () async {
        await authRepository.logout();
        _user = null;
        _cachedStartupUser = null;
        _isOfflineMode = false;
      },
      silentOn401: true,
    );
  }

  Future<Map<String, dynamic>?> deactivateAccount(String password) async {
    Map<String, dynamic>? result;
    await _run(
      () async {
        result = await authRepository.deactivateAccount(password);
        _user = null;
        _cachedStartupUser = null;
        _isOfflineMode = false;
      },
      treat401AsSessionExpired: false,
    );
    return _error == null ? result : null;
  }

  Future<void> loadUser() async {
    await _run(() async {
      final fresh = await authRepository.me();
      if (fresh != null) {
        _user = fresh;
        _cachedStartupUser = fresh;
        _isOfflineMode = false;
      }
    });
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    await _run(() async {
      _user = await authRepository.updateProfile(data);
      _cachedStartupUser = _user;
      _isOfflineMode = false;
    });
  }

  Future<bool> resubmitRegistration(Map<String, dynamic> data) async {
    await _run(() async {
      _user = await authRepository.resubmitRegistration(data);
      _cachedStartupUser = _user;
      _isOfflineMode = false;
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
      const Duration(seconds: 4),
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
          _cachedStartupUser = null;
          _isOfflineMode = false;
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
