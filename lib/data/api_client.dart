
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

class ApiClient {
  final http.Client _client;
  final TokenStorage _tokenStorage;

  ApiClient({
    http.Client? client,
    TokenStorage? tokenStorage,
  })  : _client = client ?? http.Client(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  Future<Map<String, dynamic>> get(
    String endpoint, {
    bool requiresAuth = true,
  }) async {
    return _send(
      'GET',
      endpoint,
      requiresAuth: requiresAuth,
    );
  }

  Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
    Duration timeout = const Duration(seconds: 70),
  }) async {
    return _send(
      'POST',
      endpoint,
      body: body,
      requiresAuth: requiresAuth,
      timeout: timeout,
    );
  }

  Future<Map<String, dynamic>> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    return _send(
      'PUT',
      endpoint,
      body: body,
      requiresAuth: requiresAuth,
    );
  }

  Future<Map<String, dynamic>> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    return _send(
      'PATCH',
      endpoint,
      body: body,
      requiresAuth: requiresAuth,
    );
  }

  Future<Map<String, dynamic>> postMultipart(
    String endpoint, {
    required Map<String, String> fields,
    required List<http.MultipartFile> files,
    bool requiresAuth = true,
  }) async {
    final baseUrl = normalizedApiBaseUrl;

    if (baseUrl.isEmpty) {
      throw ApiException(
        message: 'API base URL is not configured.',
      );
    }

    final cleanEndpoint = endpoint.replaceFirst(RegExp(r'^/+'), '');
    final uri = Uri.parse('$baseUrl/$cleanEndpoint');

    final request = http.MultipartRequest('POST', uri)
      ..headers['Accept'] = 'application/json'
      ..fields.addAll(fields)
      ..files.addAll(files);

    if (requiresAuth) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
    }

    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 70));
      final response = await http.Response.fromStream(streamed);

      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 401) {
          await _tokenStorage.deleteToken();
        }

        throw ApiException.fromJson(
          decoded,
          statusCode: response.statusCode,
        );
      }

      return decoded;
    } on ApiException {
      rethrow;
    } on FormatException {
      throw ApiException(
        message: 'The server returned an invalid response.',
      );
    } catch (_) {
      throw ApiException(
        message: 'Unable to connect to the server. Please try again.',
      );
    }
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    required bool requiresAuth,
    Duration timeout = const Duration(seconds: 70),
  }) async {
    final baseUrl = normalizedApiBaseUrl;

    if (baseUrl.isEmpty) {
      throw ApiException(
        message: 'API base URL is not configured.',
      );
    }

    final cleanEndpoint = endpoint.replaceFirst(RegExp(r'^/+'), '');
    final uri = Uri.parse('$baseUrl/$cleanEndpoint');

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    if (requiresAuth) {
      final token = await _tokenStorage.readToken();

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    try {
      late http.Response response;

      switch (method) {
        case 'GET':
          response = await _client.get(uri, headers: headers).timeout(timeout);
          break;
        case 'POST':
          response = await _client
              .post(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(timeout);
          break;
        case 'PUT':
          response = await _client
              .put(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(timeout);
          break;
        case 'PATCH':
          response = await _client
              .patch(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(timeout);
          break;
        default:
          throw ApiException(message: 'Unsupported HTTP method.');
      }

      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 401) {
          await _tokenStorage.deleteToken();
        }

        throw ApiException.fromJson(
          decoded,
          statusCode: response.statusCode,
        );
      }

      return decoded;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        message: 'The request timed out. Please try again.',
      );
    } on FormatException {
      throw ApiException(
        message: 'The server returned an invalid response.',
      );
    } catch (e) {
      throw ApiException(
        message: 'Unable to connect to the server. Please try again.',
      );
    }
  }

  void dispose() {
    _client.close();
  }
}
