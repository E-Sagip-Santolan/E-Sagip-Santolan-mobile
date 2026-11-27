import 'api_health_repository.dart';
import 'health_repository.dart';
import 'mock_health_repository.dart';

const bool useMock = true;

final HealthRepository healthRepository = useMock
    ? MockHealthRepository()
    : ApiHealthRepository();