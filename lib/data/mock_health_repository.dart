import 'health_repository.dart';

class MockHealthRepository implements HealthRepository {
  @override
  Future<String> checkHealth() async {
    await Future.delayed(const Duration(seconds: 1));
    return 'OK (mock)';
  }
}