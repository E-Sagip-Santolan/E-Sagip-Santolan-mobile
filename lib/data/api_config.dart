const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://e-sagip-santolan-api-1.onrender.com/api',
);

/// Optional Web OAuth Client ID matching backend `GOOGLE_CLIENT_ID` so
/// Google Sign-In on Android issues an ID token with the expected `aud` claim.
const String googleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
  defaultValue: 
  '183671162133-ebikjoll94cimnerhliaraks5160bo62.apps.googleusercontent.com',
);

/// Returns [apiBaseUrl] normalized so it always ends with `/api`
/// (whether the caller passed `https://host` or `https://host/api/`).
String get normalizedApiBaseUrl {
  final trimmed = apiBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
  if (trimmed.isEmpty) return '';
  if (trimmed.endsWith('/api')) return trimmed;
  return '$trimmed/api';
}
