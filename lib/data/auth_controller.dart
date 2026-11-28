
import 'api_exception.dart';
import 'package:flutter/foundation.dart';

import 'auth_repository.dart';

class AuthController extends ChangeNotifier {
  final AuthRepository authRepository;

  bool _initialized = false;

bool get initialized => _initialized;

  AuthController(this.authRepository);

Future<void> initialize() async {
  await loadUser();
  _initialized = true;
  notifyListeners();
}

  Map<String, dynamic>? _user;
  bool _loading = false;
  String? _error;

  bool _isWakingServer = false;

  Map<String, dynamic>? get user => _user;
  bool get loading => _loading;
  String? get error => _error;

  bool get isWakingServer => _isWakingServer;

  bool get isLoggedIn => _user != null;

  String get accountStatus =>
      _user?['status']?.toString() ?? '';

  Future<void> register(Map<String, dynamic> data) async {
    await _run(() async {
      _user = await authRepository.register(data);
    });
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _run(() async {
      _user = await authRepository.login(
        email: email,
        password: password,
      );
    });
  }

  Future<void> logout() async {
    await _run(() async {
      await authRepository.logout();
      _user = null;
    });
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

  void clearError() {
    _error = null;
    notifyListeners();
  }

 Future<void> _run(Future<void> Function() action) async {
  _loading = true;
  _isWakingServer = false;
  _error = null;
  notifyListeners();

  final wakeUpTimer = Future.delayed(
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
  if (e is ApiException && e.statusCode == 401) {
    _user = null;
    _error = 'Your session expired. Please sign in again.';
  } else {
    _error = e.toString();
  }
}finally {
    _loading = false;
    _isWakingServer = false;
    notifyListeners();
  }

  await wakeUpTimer;
}

}
