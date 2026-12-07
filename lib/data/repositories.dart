import 'api_attendance_repository.dart';
import 'api_auth_repository.dart';
import 'api_community_repository.dart';
import 'api_guide_repository.dart';
import 'api_health_repository.dart';
import 'api_operations_repository.dart';
import 'attendance_controller.dart';
import 'attendance_repository.dart';
import 'auth_repository.dart';
import 'community_controller.dart';
import 'community_repository.dart';
import 'google_auth_service.dart';
import 'guide_controller.dart';
import 'guide_repository.dart';
import 'health_repository.dart';
import 'mock_attendance_repository.dart';
import 'mock_auth_repository.dart';
import 'mock_community_repository.dart';
import 'mock_guide_repository.dart';
import 'mock_health_repository.dart';
import 'mock_operations_repository.dart';
import 'operations_controller.dart';
import 'operations_repository.dart';
import 'skills_repository.dart';

/// Toggle mock mode via `--dart-define=USE_MOCK=true` for offline/local UI testing.
const bool useMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);
const bool useMockAuth = useMock;
const bool useMockOperations = useMock;
const bool useMockAttendance = useMock;
const bool useMockCommunity = useMock;
const bool useMockGuide = useMock;

final HealthRepository healthRepository = useMock
    ? MockHealthRepository()
    : ApiHealthRepository();

final AuthRepository authRepository = useMockAuth
    ? MockAuthRepository()
    : ApiAuthRepository();

final GoogleAuthService googleAuthService = useMockAuth
    ? const MockGoogleAuthService()
    : DeviceGoogleAuthService();

final OperationsRepository operationsRepository = useMockOperations
    ? MockOperationsRepository()
    : ApiOperationsRepository();

final AttendanceRepository attendanceRepository = useMockAttendance
    ? MockAttendanceRepository()
    : ApiAttendanceRepository();

final CommunityRepository communityRepository = useMockCommunity
    ? MockCommunityRepository()
    : ApiCommunityRepository();

final GuideRepository guideRepository = useMockGuide
    ? MockGuideRepository()
    : ApiGuideRepository();

final OperationsController operationsController =
    OperationsController(operationsRepository);

final AttendanceController attendanceController =
    AttendanceController(attendanceRepository);

final CommunityController communityController =
    CommunityController(communityRepository);

final GuideController guideController = GuideController(guideRepository);

final SkillsRepository skillsRepository = SkillsRepository();
