const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://e-sagip-santolan-api-1.onrender.com/api',
);

/// Returns [apiBaseUrl] normalized so it always ends with `/api`
/// (whether the caller passed `https://host` or `https://host/api/`).
String get normalizedApiBaseUrl {
  final trimmed = apiBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
  if (trimmed.isEmpty) return '';
  if (trimmed.endsWith('/api')) return trimmed;
  return '$trimmed/api';
}
