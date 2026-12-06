import 'api_client.dart';
import 'local_cache.dart';

class Skill {
  final int id;
  final String name;
  final String category;

  const Skill({
    required this.id,
    required this.name,
    required this.category,
  });

  factory Skill.fromJson(Map<String, dynamic> json) {
    return Skill(
      id: int.parse(json['id'].toString()),
      name: json['name'].toString(),
      category: json['category'].toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
      };
}

class SkillsRepository {
  final ApiClient _apiClient;
  final LocalCache _cache;

  static List<Skill>? _memoryCache;

  SkillsRepository({
    ApiClient? apiClient,
    LocalCache? cache,
  })  : _apiClient = apiClient ?? ApiClient(),
        _cache = cache ?? LocalCache();

  /// Clears in-memory cached skills (primarily for testing).
  static void clearMemoryCache() {
    _memoryCache = null;
  }

  Map<String, List<Skill>> _groupSkills(List<Skill> skills) {
    final grouped = <String, List<Skill>>{};
    for (final skill in skills) {
      grouped.putIfAbsent(skill.category, () => []);
      grouped[skill.category]!.add(skill);
    }
    return grouped;
  }

  Future<void> _saveToCache(List<Skill> skills) async {
    _memoryCache = List<Skill>.unmodifiable(skills);
    await _cache.saveJson(
      LocalCache.skillsKey,
      skills.map((s) => s.toJson()).toList(),
    );
  }

  Future<List<Skill>?> _readFromCache() async {
    if (_memoryCache != null && _memoryCache!.isNotEmpty) {
      return _memoryCache;
    }

    final raw = await _cache.readJson(LocalCache.skillsKey);
    if (raw is! List) return null;

    final parsed = raw
        .whereType<Map>()
        .map((item) => Skill.fromJson(Map<String, dynamic>.from(item)))
        .toList();
    if (parsed.isEmpty) return null;

    _memoryCache = List<Skill>.unmodifiable(parsed);
    return _memoryCache;
  }

  Future<Map<String, List<Skill>>> getSkillsByCategory() async {
    try {
      final response = await _apiClient.get(
        'skills',
        requiresAuth: false,
      );

      final data = response['data'] as List<dynamic>? ?? [];
      final skills = data
          .whereType<Map>()
          .map((item) => Skill.fromJson(Map<String, dynamic>.from(item)))
          .toList();

      if (skills.isNotEmpty) {
        await _saveToCache(skills);
      }

      return _groupSkills(skills);
    } catch (_) {
      final cached = await _readFromCache();
      if (cached != null && cached.isNotEmpty) {
        return _groupSkills(cached);
      }
      rethrow;
    }
  }
}
