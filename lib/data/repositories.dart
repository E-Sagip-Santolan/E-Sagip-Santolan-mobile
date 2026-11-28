
import 'api_auth_repository.dart';
import 'api_health_repository.dart';
import 'auth_repository.dart';
import 'health_repository.dart';
import 'mock_auth_repository.dart';
import 'mock_health_repository.dart';
import 'skills_repository.dart';

const bool useMock = false;
const bool useMockAuth = false;

final HealthRepository healthRepository = useMock
    ? MockHealthRepository()
    : ApiHealthRepository();

final AuthRepository authRepository = useMockAuth
    ? MockAuthRepository()
    : ApiAuthRepository();

final SkillsRepository skillsRepository = SkillsRepository();
