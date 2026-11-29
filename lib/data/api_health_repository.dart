import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_exception.dart';
import 'health_repository.dart';

class ApiHealthRepository implements HealthRepository {
  @override
  Future<String> checkHealth() async {
    final baseUrl = normalizedApiBaseUrl;
    if (baseUrl.isEmpty) {
      throw ApiException(message: 'Backend URL is not configured.');
    }

    try {
      final uri = Uri.parse('$baseUrl/health');

      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 70));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data is Map<String, dynamic>) {
          return data['status']?.toString() ?? 'OK';
        }

        return 'OK';
      }

      throw ApiException(
        message: 'Server error (${response.statusCode}). Please try again.',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        message: 'The server took too long to respond. Please try again.',
      );
    } on http.ClientException {
      throw ApiException(
        message: 'Unable to connect. Please check your internet connection.',
      );
    } on FormatException {
      throw ApiException(message: 'Invalid response from the server.');
    }
  }
}
