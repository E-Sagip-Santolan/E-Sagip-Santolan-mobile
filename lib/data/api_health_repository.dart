
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'health_repository.dart';

class ApiHealthRepository implements HealthRepository {
  @override
  Future<String> checkHealth() async {
    if (apiBaseUrl.isEmpty) {
      throw Exception('Backend URL is not configured.');
    }

    try {
      final uri = Uri.parse('$apiBaseUrl/health');

      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 70));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data is Map<String, dynamic>) {
          return data['status']?.toString() ?? 'OK';
        }

        return 'OK';
      }

      throw Exception(
        'Server error (${response.statusCode}). Please try again.',
      );
    } on TimeoutException {
      throw Exception(
        'The server took too long to respond. Please try again.',
      );
    } on http.ClientException {
      throw Exception(
        'Unable to connect. Please check your internet connection.',
      );
    } on FormatException {
      throw Exception('Invalid response from the server.');
    }
  }
}
