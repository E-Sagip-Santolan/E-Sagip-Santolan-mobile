import 'package:flutter/foundation.dart';

import 'api_exception.dart';
import 'guide_repository.dart';

class GuideMessage {
  final bool isUser;
  final String text;
  final DateTime timestamp;
  final bool urgent;
  final String source;
  final List<String> sources;
  final List<Map<String, dynamic>> contacts;
  final bool isError;
  final String? failedQuestion;

  const GuideMessage({
    required this.isUser,
    required this.text,
    required this.timestamp,
    this.urgent = false,
    this.source = '',
    this.sources = const [],
    this.contacts = const [],
    this.isError = false,
    this.failedQuestion,
  });

  bool get isKeywordMatched {
    final normalized = source.trim().toLowerCase();
    return normalized == 'keyword' ||
        normalized == 'keywords' ||
        normalized == 'keyword_match' ||
        normalized == 'keyword_matching';
  }
}

class GuideController extends ChangeNotifier {
  static const int maxQuestionLength = 200;

  final GuideRepository _repository;

  GuideController(this._repository);

  final List<GuideMessage> _messages = [];
  bool isThinking = false;
  String? error;
  int? lastStatusCode;

  List<GuideMessage> get messages => List.unmodifiable(_messages);

  String _formatError(Object e) {
    if (e is ApiException) {
      lastStatusCode = e.statusCode;

      if (e.statusCode == 429) {
        return e.message.trim().isNotEmpty
            ? e.message.trim()
            : 'Too many questions right now. Please wait a minute and try again.';
      }

      if (e.fieldErrors.isNotEmpty) {
        final firstFieldMessages = e.fieldErrors.values.first;
        if (firstFieldMessages.isNotEmpty &&
            firstFieldMessages.first.trim().isNotEmpty) {
          return firstFieldMessages.first.trim();
        }
      }

      if (e.statusCode == 401) {
        return 'Your session expired. Please sign in again.';
      }
      if (e.statusCode == 403) {
        return e.message.isNotEmpty
            ? e.message
            : 'Only approved active volunteers can use the E-Sagip Guide.';
      }
      if (e.statusCode != null && e.statusCode! >= 500) {
        return 'The Guide service is temporarily unavailable. Please try again in a moment.';
      }

      return e.message.isNotEmpty
          ? e.message
          : 'Unable to reach the E-Sagip Guide. Please check your connection and try again.';
    }

    lastStatusCode = null;
    if (e is StateError) {
      return e.message;
    }
    return 'Unable to reach the E-Sagip Guide. Please check your connection and try again.';
  }

  List<String> _parseSources(dynamic raw) {
    if (raw is! List) return const [];
    final out = <String>[];
    for (final item in raw) {
      if (item is String && item.trim().isNotEmpty) {
        out.add(item.trim());
      } else if (item is Map) {
        final title = (item['title'] ?? item['name'])?.toString().trim();
        if (title != null && title.isNotEmpty) {
          out.add(title);
        }
      }
    }
    return out;
  }

  List<Map<String, dynamic>> _parseContacts(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> ask(String rawQuestion) async {
    final trimmed = rawQuestion.trim();
    if (trimmed.isEmpty || isThinking) return;

    final question = trimmed.length > maxQuestionLength
        ? trimmed.substring(0, maxQuestionLength)
        : trimmed;

    _messages.add(
      GuideMessage(
        isUser: true,
        text: question,
        timestamp: DateTime.now(),
      ),
    );
    isThinking = true;
    error = null;
    lastStatusCode = null;
    notifyListeners();

    try {
      final result = await _repository.ask(question);
      final answer = result['answer']?.toString().trim() ?? '';
      final urgent = result['urgent'] == true;
      final source = result['source']?.toString().trim() ?? '';
      final sources = _parseSources(result['sources']);
      final contacts = _parseContacts(result['contacts']);

      _messages.add(
        GuideMessage(
          isUser: false,
          text: answer.isNotEmpty
              ? answer
              : 'Sorry, I could not generate an answer right now. Please contact Barangay Santolan BDRRMC.',
          timestamp: DateTime.now(),
          urgent: urgent,
          source: source,
          sources: sources,
          contacts: contacts,
        ),
      );
    } catch (e) {
      final friendly = _formatError(e);
      error = friendly;
      _messages.add(
        GuideMessage(
          isUser: false,
          text: friendly,
          timestamp: DateTime.now(),
          isError: true,
          failedQuestion: question,
        ),
      );
    } finally {
      isThinking = false;
      notifyListeners();
    }
  }

  void clearError() {
    error = null;
    lastStatusCode = null;
    notifyListeners();
  }

  void clearMessages() {
    _messages.clear();
    error = null;
    lastStatusCode = null;
    notifyListeners();
  }

  void reset() {
    _messages.clear();
    isThinking = false;
    error = null;
    lastStatusCode = null;
    notifyListeners();
  }
}
