import 'api_client.dart';
import 'api_exception.dart';
import 'guide_repository.dart';

class ApiGuideRepository implements GuideRepository {
  final ApiClient _apiClient;

  static const Duration _guideTimeout = Duration(seconds: 15);

  ApiGuideRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  List<String> _extractSources(dynamic raw) {
    if (raw is! List) return const [];
    final results = <String>[];
    for (final item in raw) {
      if (item is String && item.trim().isNotEmpty) {
        results.add(item.trim());
      } else if (item is Map) {
        final title =
            (item['title'] ?? item['name'] ?? item['label'])?.toString().trim();
        if (title != null && title.isNotEmpty) {
          results.add(title);
        }
      }
    }
    return results;
  }

  List<Map<String, dynamic>> _extractContacts(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((c) => Map<String, dynamic>.from(c))
        .toList();
  }

  @override
  Future<Map<String, dynamic>> ask(String question) async {
    try {
      final response = await _apiClient.post(
        'guide/ask',
        body: {'question': question.trim()},
        requiresAuth: true,
        timeout: _guideTimeout,
      );

      final data = response['data'];
      if (data is! Map) {
        throw ApiException(
          message: 'The Guide returned an unexpected response. Please try again.',
        );
      }

      return {
        'answer': data['answer']?.toString().trim() ?? '',
        'urgent': data['urgent'] == true,
        'source': data['source']?.toString().trim() ?? '',
        'sources': _extractSources(data['sources']),
        'contacts': _extractContacts(data['contacts']),
      };
    } on ApiException catch (e) {
      if (e.statusCode == 429) {
        rethrow;
      }
      if (e.statusCode != null && e.statusCode! >= 500) {
        throw ApiException(
          statusCode: e.statusCode,
          message:
              'The Guide service is temporarily unavailable. Please try again in a moment.',
        );
      }
      rethrow;
    }
  }
}
