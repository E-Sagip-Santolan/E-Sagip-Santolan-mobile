import 'api_client.dart';
import 'api_config.dart';

/// Client for Day 1–2 volunteer value features:
/// - Digital Volunteer ID (`GET /api/me/digital-id`)
/// - Service-Hour E-Certificates (`GET /api/me/certificates`, `POST /api/me/certificates`)
/// - Volunteer Readiness & Weather Summary (`GET /api/volunteer/readiness-summary`)
class VolunteerServicesRepository {
  final ApiClient _apiClient;

  VolunteerServicesRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  /// Builds the full public verification URL from an API `verify_path`
  /// such as `/api/verify/certificates/K7M2QXP9TD4A`.
  static String buildVerificationUrl(String verifyPath) {
    final trimmed = verifyPath.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    var origin = normalizedApiBaseUrl;
    if (origin.endsWith('/')) {
      origin = origin.substring(0, origin.length - 1);
    }
    if (origin.endsWith('/api')) {
      origin = origin.substring(0, origin.length - 4);
    }
    final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$origin$path';
  }

  Future<Map<String, dynamic>> fetchDigitalId() async {
    final response = await _apiClient.get('me/digital-id');
    final data = response['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const {};
  }

  Future<List<Map<String, dynamic>>> fetchCertificates() async {
    final response = await _apiClient.get('me/certificates');
    final data = response['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<({Map<String, dynamic> certificate, String message})>
      issueCertificate() async {
    final response = await _apiClient.post('me/certificates');
    final data = response['data'];
    final message = response['message']?.toString().trim() ?? 'Certificate issued.';
    return (
      certificate:
          data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{},
      message: message,
    );
  }

  Future<Map<String, dynamic>> fetchReadinessSummary() async {
    final response = await _apiClient.get('volunteer/readiness-summary');
    final data = response['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const {};
  }
}
