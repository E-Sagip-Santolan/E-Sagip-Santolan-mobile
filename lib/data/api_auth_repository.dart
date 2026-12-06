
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

    if (validIdBytes is Uint8List && validIdBytes.isNotEmpty) {
      final fields = _buildMultipartFields(data);
      final fileName =
          data['valid_id_filename']?.toString().trim().isNotEmpty == true
              ? data['valid_id_filename'].toString().trim()
              : 'valid_id.jpg';

      final response = await _apiClient.postMultipart(
        'register',
        fields: fields,
        files: [
          http.MultipartFile.fromBytes(
            'valid_id',
            validIdBytes,
            filename: fileName,
          ),
        ],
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
  Future<void> logout() async {
    try {
      await _apiClient.post('logout');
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
