
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'api_client.dart';
import 'api_exception.dart';
import 'auth_repository.dart';
import 'local_cache.dart';
import 'token_storage.dart';

class ApiAuthRepository implements AuthRepository {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  final LocalCache _cache;

  ApiAuthRepository({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
    LocalCache? cache,
  })  : _apiClient = apiClient ?? ApiClient(),
        _tokenStorage = tokenStorage ?? TokenStorage(),
        _cache = cache ?? LocalCache();

  Map<String, dynamic> _extractUser(Map<String, dynamic> response) {
    final data = response['data'] as Map<String, dynamic>? ?? {};
    final user = data['user'] as Map<String, dynamic>? ?? data;
    final profile = user['profile'] as Map<String, dynamic>? ?? {};

    final contactNumber = profile['contact_number'] ?? profile['phone'];
    final addressArea = profile['address_area'] ?? profile['address'];

    return {
      ...user,
      ...profile,
      'phone': contactNumber,
      'contact_number': contactNumber,
      'address': addressArea,
      'address_area': addressArea,
      'birthdate': profile['birthdate'],
      'birth_date': profile['birthdate'],
      'skills': profile['skills'] ?? [],
      'availability': profile['availability']?.toString() ?? 'available',
    };
  }

  Future<Map<String, dynamic>> _authenticate(
    Map<String, dynamic> response,
  ) async {
    final data = response['data'] as Map<String, dynamic>? ?? {};
    final token = data['token']?.toString();

    if (token == null || token.isEmpty) {
      throw ApiException(message: 'The server did not return an authentication token.');
    }

    await _tokenStorage.saveToken(token);

    try {
      final fullUser = await me();
      if (fullUser != null) {
        return fullUser;
      }
    } catch (_) {
      // Fall back to basic user payload returned by login/register if /me fails.
    }

    final fallback = _extractUser(response);
    await _cache.saveJson(LocalCache.userKey, fallback);
    return fallback;
  }

  Map<String, String> _buildMultipartFields(Map<String, dynamic> data) {
    final fields = <String, String>{};
    data.forEach((key, value) {
      if (key == 'valid_id_bytes' ||
          key == 'valid_id_filename' ||
          key == 'selfie_bytes' ||
          key == 'selfie_filename' ||
          value == null) {
        return;
      }
      if (value is bool) {
        fields[key] = value ? '1' : '0';
      } else if (value is List) {
        for (var i = 0; i < value.length; i++) {
          fields['$key[$i]'] = value[i].toString();
        }
      } else {
        fields[key] = value.toString();
      }
    });
    return fields;
  }

  @override
  Future<Map<String, dynamic>> register(
    Map<String, dynamic> data,
  ) async {
    final validIdBytes = data['valid_id_bytes'];
    final selfieBytes = data['selfie_bytes'];
    final hasValidId = validIdBytes is Uint8List && validIdBytes.isNotEmpty;
    final hasSelfie = selfieBytes is Uint8List && selfieBytes.isNotEmpty;

    if (hasValidId || hasSelfie) {
      final fields = _buildMultipartFields(data);
      final files = <http.MultipartFile>[];

      if (hasValidId) {
        final fileName =
            data['valid_id_filename']?.toString().trim().isNotEmpty == true
                ? data['valid_id_filename'].toString().trim()
                : 'valid_id.jpg';
        files.add(
          http.MultipartFile.fromBytes(
            'valid_id',
            validIdBytes,
            filename: fileName,
          ),
        );
      }

      if (hasSelfie) {
        final selfieName =
            data['selfie_filename']?.toString().trim().isNotEmpty == true
                ? data['selfie_filename'].toString().trim()
                : 'selfie.jpg';
        files.add(
          http.MultipartFile.fromBytes(
            'selfie',
            selfieBytes,
            filename: selfieName,
          ),
        );
      }

      final response = await _apiClient.postMultipart(
        'register',
        fields: fields,
        files: files,
        requiresAuth: false,
      );

      return _authenticate(response);
    }

    final response = await _apiClient.post(
      'register',
      body: data,
      requiresAuth: false,
    );

    return _authenticate(response);
  }

  @override
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      'login',
      body: {
        'email': email,
        'password': password,
      },
      requiresAuth: false,
    );

    return _authenticate(response);
  }

  @override
  Future<GoogleAuthResult> signInWithGoogle(String idToken) async {
    final response = await _apiClient.post(
      'auth/google',
      body: {'id_token': idToken},
      requiresAuth: false,
    );

    final data = response['data'] as Map<String, dynamic>? ?? {};
    final message = response['message']?.toString().trim() ?? '';
    if (data['needs_registration'] == true) {
      final rawProfile = data['google_profile'];
      final profile = rawProfile is Map
          ? Map<String, dynamic>.from(rawProfile)
          : <String, dynamic>{};
      return GoogleAuthResult(
        needsRegistration: true,
        googleProfile: profile,
        idToken: idToken,
        message: message.isNotEmpty
            ? message
            : 'Complete volunteer registration to continue.',
      );
    }

    final user = await _authenticate(response);
    return GoogleAuthResult(
      needsRegistration: false,
      user: user,
      idToken: idToken,
      message: message.isNotEmpty ? message : 'Logged in with Google.',
    );
  }

  @override
  Future<Map<String, dynamic>> linkGoogleAccount(String idToken) async {
    final response = await _apiClient.post(
      'me/google/link',
      body: {'id_token': idToken},
    );

    final data = response['data'] as Map<String, dynamic>? ?? {};
    final cached = await cachedUser();
    if (cached != null) {
      final updated = {
        ...cached,
        if (data.containsKey('auth_provider'))
          'auth_provider': data['auth_provider'],
        'google_linked': data['google_linked'] ?? true,
        if (data['email_verified_at'] != null)
          'email_verified_at': data['email_verified_at'],
      };
      await _cache.saveJson(LocalCache.userKey, updated);
    }

    return response;
  }

  @override
  Future<void> logout() async {
    try {
      await _apiClient.post('logout');
    } finally {
      await _tokenStorage.deleteToken();
      await _cache.clearUserSessionCaches();
    }
  }

  @override
  Future<Map<String, dynamic>> logoutAllDevices() async {
    try {
      return await _apiClient.post('logout-all');
    } finally {
      await _tokenStorage.deleteToken();
      await _cache.clearUserSessionCaches();
    }
  }

  @override
  Future<Map<String, dynamic>?> me() async {
    final token = await _tokenStorage.readToken();

    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final response = await _apiClient.get('me');
      final user = _extractUser(response);
      await _cache.saveJson(LocalCache.userKey, user);
      return user;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _cache.clearUserSessionCaches();
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>?> cachedUser() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      return null;
    }
    final raw = await _cache.readJson(LocalCache.userKey);
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> data,
  ) async {
    final response = await _apiClient.put(
      'me',
      body: data,
    );

    final user = _extractUser(response);
    await _cache.saveJson(LocalCache.userKey, user);
    return user;
  }

  @override
  Future<Map<String, dynamic>> resubmitRegistration(
    Map<String, dynamic> data,
  ) async {
    final validIdBytes = data['valid_id_bytes'];
    final selfieBytes = data['selfie_bytes'];
    final fields = _buildMultipartFields(data);
    final files = <http.MultipartFile>[];

    if (validIdBytes is Uint8List && validIdBytes.isNotEmpty) {
      final fileName =
          data['valid_id_filename']?.toString().trim().isNotEmpty == true
              ? data['valid_id_filename'].toString().trim()
              : 'valid_id.jpg';
      files.add(
        http.MultipartFile.fromBytes(
          'valid_id',
          validIdBytes,
          filename: fileName,
        ),
      );
    }

    if (selfieBytes is Uint8List && selfieBytes.isNotEmpty) {
      final selfieName =
          data['selfie_filename']?.toString().trim().isNotEmpty == true
              ? data['selfie_filename'].toString().trim()
              : 'selfie.jpg';
      files.add(
        http.MultipartFile.fromBytes(
          'selfie',
          selfieBytes,
          filename: selfieName,
        ),
      );
    }

    final response = await _apiClient.postMultipart(
      'me/resubmit',
      fields: fields,
      files: files,
      requiresAuth: true,
    );

    final user = _extractUser(response);
    await _cache.saveJson(LocalCache.userKey, user);
    return user;
  }

  @override
  Future<Map<String, dynamic>> sendEmailVerificationCode() async {
    return _apiClient.post('me/email-verification/send');
  }

  @override
  Future<Map<String, dynamic>> verifyEmailCode(String code) async {
    final response = await _apiClient.post(
      'me/email-verification/verify',
      body: {'code': code.trim()},
    );

    final data = response['data'] as Map<String, dynamic>? ?? {};
    final verifiedAt = data['email_verified_at'];
    final cached = await cachedUser();
    if (cached != null && verifiedAt != null) {
      await _cache.saveJson(LocalCache.userKey, {
        ...cached,
        'email_verified_at': verifiedAt,
      });
    }

    return response;
  }

  @override
  Future<Map<String, dynamic>> requestPasswordReset(String email) async {
    return _apiClient.post(
      'forgot-password',
      body: {'email': email.trim()},
      requiresAuth: false,
    );
  }

  @override
  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    return _apiClient.post(
      'reset-password',
      body: {
        'email': email.trim(),
        'code': code.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
      requiresAuth: false,
    );
  }

  @override
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await _apiClient.post(
      'me/change-password',
      body: {
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );

    final cached = await cachedUser();
    if (cached != null) {
      await _cache.saveJson(LocalCache.userKey, {
        ...cached,
        'must_change_password': false,
      });
    }

    return response;
  }

  @override
  Future<Map<String, dynamic>> deactivateAccount(String password) async {
    final response = await _apiClient.post(
      'me/deactivate',
      body: {'password': password},
    );
    await _tokenStorage.deleteToken();
    await _cache.clearUserSessionCaches();
    return response;
  }

  @override
  Future<String?> checkEmailAvailability(String email) async {
    try {
      final response = await _apiClient.post(
        'register/check-email',
        body: {'email': email.trim()},
        requiresAuth: false,
      );
      final data = response['data'];
      if (data is Map && data['available'] == false) {
        final message = response['message']?.toString().trim() ?? '';
        return message.isNotEmpty ? message : 'This email is already used.';
      }
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 422) {
        final emailErrors = e.fieldErrors['email'];
        if (emailErrors != null && emailErrors.isNotEmpty) {
          return emailErrors.first.trim();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
