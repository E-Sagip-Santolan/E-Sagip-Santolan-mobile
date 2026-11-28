
import 'api_client.dart';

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
}

class SkillsRepository {
  final ApiClient _apiClient;

  SkillsRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<Map<String, List<Skill>>> getSkillsByCategory() async {
    final response = await _apiClient.get(
      'skills',
      requiresAuth: false,
    );

    final data = response['data'] as List<dynamic>? ?? [];

    final groupedSkills = <String, List<Skill>>{};

    for (final item in data) {
      final skill = Skill.fromJson(
        item as Map<String, dynamic>,
      );

      groupedSkills.putIfAbsent(
        skill.category,
        () => [],
      );

      groupedSkills[skill.category]!.add(skill);
    }

    return groupedSkills;
  }
}
