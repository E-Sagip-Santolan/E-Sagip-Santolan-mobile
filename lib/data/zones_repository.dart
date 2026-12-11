import 'api_client.dart';

class SantolanZone {
  final String code;
  final String name;
  final double? latitude;
  final double? longitude;

  const SantolanZone({
    required this.code,
    required this.name,
    this.latitude,
    this.longitude,
  });

  factory SantolanZone.fromJson(Map<String, dynamic> json) {
    return SantolanZone(
      code: json['code']?.toString().trim() ?? '',
      name: json['name']?.toString().trim() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }
}

/// Fetches standardized Barangay Santolan zones/sitios from `GET /api/zones`
/// with a built-in fallback list when offline or during isolated widget tests.
class ZonesRepository {
  final ApiClient? apiClient;

  ZonesRepository({this.apiClient});

  static const List<SantolanZone> fallbackZones = [
    SantolanZone(code: 'ilaya', name: 'Ilaya / Barangay Proper'),
    SantolanZone(code: 'paseo_de_animales', name: 'Paseo de Animales'),
    SantolanZone(code: 'm_de_leon_west', name: 'M. De Leon Street / West'),
    SantolanZone(code: 'concepcion', name: 'Concepcion'),
    SantolanZone(code: 'sgt_de_leon', name: 'Sgt. de Leon'),
    SantolanZone(code: 'sto_tomas', name: 'Sto. Tomas'),
    SantolanZone(code: 'tawiran', name: 'Sitio Tawiran'),
    SantolanZone(code: 'rafael_compound', name: 'Rafael Compound'),
    SantolanZone(code: 'evangelista', name: 'Evangelista St.'),
    SantolanZone(code: 'f_mariano', name: 'F. Mariano Ave.'),
  ];

  Future<List<SantolanZone>> fetchZones() async {
    try {
      final client = apiClient ?? ApiClient();
      final response = await client.get('zones', requiresAuth: false);
      final raw = response['data'];
      if (raw is List) {
        final parsed = raw
            .whereType<Map>()
            .map((e) => SantolanZone.fromJson(Map<String, dynamic>.from(e)))
            .where((z) => z.name.isNotEmpty)
            .toList();
        if (parsed.isNotEmpty) return parsed;
      }
    } catch (_) {
      // Fall back to static Santolan zones list if offline or unreachable
    }
    return fallbackZones;
  }

  /// Splits a stored `address_area` string (e.g., `"123 Bldg A, Sitio Tawiran"`)
  /// into `(matchedZoneName, streetDetail)`.
  static ({String? zoneName, String streetDetail}) splitAddress(
    String rawAddress,
    List<SantolanZone> zones,
  ) {
    final trimmed = rawAddress.trim();
    if (trimmed.isEmpty) return (zoneName: null, streetDetail: '');

    final lower = trimmed.toLowerCase();
    for (final zone in zones) {
      final zName = zone.name.trim();
      final zLower = zName.toLowerCase();
      if (lower == zLower) {
        return (zoneName: zName, streetDetail: '');
      }
      if (lower.endsWith(', $zLower')) {
        final detail =
            trimmed.substring(0, trimmed.length - zName.length - 2).trim();
        return (zoneName: zName, streetDetail: detail);
      }
      if (lower.contains(zLower)) {
        final detail = trimmed
            .replaceFirst(RegExp(RegExp.escape(zName), caseSensitive: false), '')
            .replaceAll(RegExp(r'^[\s,]+|[\s,]+$'), '')
            .trim();
        return (zoneName: zName, streetDetail: detail);
      }
    }
    return (zoneName: null, streetDetail: trimmed);
  }

  /// Composes `address_area` from a required zone name and optional street/house detail.
  static String composeAddress({
    required String zoneName,
    String streetDetail = '',
  }) {
    final detail = streetDetail.trim();
    final zone = zoneName.trim();
    if (detail.isEmpty) return zone;
    return '$detail, $zone';
  }
}
