import 'health_repository.dart';

class ApiHealthRepository implements HealthRepository {
  @override
  Future<String> checkHealth() async {
    throw UnimplementedError('API health check is not implemented yet.');
  }
}