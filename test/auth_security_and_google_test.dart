import 'dart:convert';

import 'package:esagip_mobile/data/api_auth_repository.dart';
import 'package:esagip_mobile/data/api_client.dart';
import 'package:esagip_mobile/data/attendance_controller.dart';
import 'package:esagip_mobile/data/auth_controller.dart';
import 'package:esagip_mobile/data/community_controller.dart';
import 'package:esagip_mobile/data/google_auth_service.dart';
import 'package:esagip_mobile/data/guide_controller.dart';
import 'package:esagip_mobile/data/local_cache.dart';
import 'package:esagip_mobile/data/mock_attendance_repository.dart';
import 'package:esagip_mobile/data/mock_auth_repository.dart';
import 'package:esagip_mobile/data/mock_community_repository.dart';
import 'package:esagip_mobile/data/mock_guide_repository.dart';
import 'package:esagip_mobile/data/mock_operations_repository.dart';
import 'package:esagip_mobile/data/operations_controller.dart';
import 'package:esagip_mobile/data/skills_repository.dart';
import 'package:esagip_mobile/data/token_storage.dart';
import 'package:esagip_mobile/screens/auth/change_password_screen.dart';
import 'package:esagip_mobile/screens/auth/forgot_password_screen.dart';
import 'package:esagip_mobile/screens/auth/login_screen.dart';
import 'package:esagip_mobile/screens/auth/logout_all_devices_screen.dart';
import 'package:esagip_mobile/screens/auth/register_screen.dart';
import 'package:esagip_mobile/screens/auth/verify_email_screen.dart';
import 'package:esagip_mobile/screens/profile/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _InMemoryTokenStorage extends TokenStorage {
  String? _token;

  _InMemoryTokenStorage([this._token]);

  @override
  Future<void> saveToken(String token) async => _token = token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> deleteToken() async => _token = null;
}

class _StubSkillsRepository extends SkillsRepository {
  @override
  Future<Map<String, List<Skill>>> getSkillsByCategory() async => {
        'Medical': const [Skill(id: 1, name: 'First Aid', category: 'Medical')],
      };
}

void main() {
  group('ApiAuthRepository — New Auth, Verification & Google Endpoints', () {
    test(
      'hits exact api.md routes for email verification, Google auth/link, forgot/reset/change password, and logout-all',
      () async {
        final calls = <String>[];
        final bodies = <String, Map<String, dynamic>>{};

        final mockClient = MockClient((request) async {
          final path = request.url.path;
          calls.add('${request.method} $path');
          if (request.body.isNotEmpty) {
            bodies[path] = jsonDecode(request.body) as Map<String, dynamic>;
          }

          if (path.endsWith('/me/email-verification/send')) {
            return http.Response(
              jsonEncode({
                'data': {'email': 'juan@gmail.com', 'expires_in_minutes': 15},
                'message': 'Verification code sent to your email.',
              }),
              200,
            );
          }
          if (path.endsWith('/me/email-verification/verify')) {
            return http.Response(
              jsonEncode({
                'data': {'email_verified_at': '2026-12-07T09:15:00+08:00'},
                'message': 'Email verified successfully.',
              }),
              200,
            );
          }
          if (path.endsWith('/auth/google')) {
            return http.Response(
              jsonEncode({
                'data': {
                  'needs_registration': true,
                  'google_profile': {
                    'name': 'Juan Dela Cruz',
                    'email': 'juan@gmail.com',
                  },
                },
                'message': 'Complete volunteer registration to continue.',
              }),
              200,
            );
          }
          if (path.endsWith('/me/google/link')) {
            return http.Response(
              jsonEncode({
                'data': {
                  'auth_provider': 'local',
                  'google_linked': true,
                  'email_verified_at': '2026-12-07T09:15:00+08:00',
                },
                'message': 'Google account linked.',
              }),
              200,
            );
          }
          if (path.endsWith('/forgot-password')) {
            return http.Response(
              jsonEncode({
                'data': {'expires_in_minutes': 15},
                'message':
                    'If an active account exists for that email, a 6-digit reset code has been sent.',
              }),
              200,
            );
          }
          if (path.endsWith('/reset-password')) {
            return http.Response(
              jsonEncode({
                'data': null,
                'message':
                    'Password reset successfully. Please sign in with your new password.',
              }),
              200,
            );
          }
          if (path.endsWith('/me/change-password')) {
            return http.Response(
              jsonEncode({
                'data': {'must_change_password': false},
                'message': 'Password updated successfully.',
              }),
              200,
            );
          }
          if (path.endsWith('/logout-all')) {
            return http.Response(
              jsonEncode({
                'data': {'revoked_tokens': 3},
                'message': 'Logged out from all devices.',
              }),
              200,
            );
          }

          return http.Response(jsonEncode({'message': 'Not found'}), 404);
        });

        final tokenStorage = _InMemoryTokenStorage('test-token');
        final cache = LocalCache(
          storage: SecureLocalCacheStorage(useMemoryOnly: true),
        );
        final apiClient = ApiClient(
          client: mockClient,
          tokenStorage: tokenStorage,
        );
        final repo = ApiAuthRepository(
          apiClient: apiClient,
          tokenStorage: tokenStorage,
          cache: cache,
        );

        final sendRes = await repo.sendEmailVerificationCode();
        expect(sendRes['message'], 'Verification code sent to your email.');

        final verifyRes = await repo.verifyEmailCode('482910');
        expect(
          (verifyRes['data'] as Map)['email_verified_at'],
          '2026-12-07T09:15:00+08:00',
        );
        expect(bodies['/api/me/email-verification/verify']?['code'], '482910');

        final googleRes = await repo.signInWithGoogle('google-id-token-1');
        expect(googleRes.needsRegistration, isTrue);
        expect(googleRes.googleProfile?['email'], 'juan@gmail.com');
        expect(bodies['/api/auth/google']?['id_token'], 'google-id-token-1');

        final linkRes = await repo.linkGoogleAccount('google-id-token-2');
        expect((linkRes['data'] as Map)['google_linked'], isTrue);
        expect(bodies['/api/me/google/link']?['id_token'], 'google-id-token-2');

        final forgotRes = await repo.requestPasswordReset('juan@gmail.com');
        expect((forgotRes['data'] as Map)['expires_in_minutes'], 15);
        expect(bodies['/api/forgot-password']?['email'], 'juan@gmail.com');

        final resetRes = await repo.resetPassword(
          email: 'juan@gmail.com',
          code: '482910',
          password: 'NewPassword456',
          passwordConfirmation: 'NewPassword456',
        );
        expect(resetRes['message'], contains('Password reset successfully'));
        expect(bodies['/api/reset-password']?['code'], '482910');

        final changeRes = await repo.changePassword(
          currentPassword: 'Password123',
          password: 'NewPassword456',
          passwordConfirmation: 'NewPassword456',
        );
        expect((changeRes['data'] as Map)['must_change_password'], isFalse);
        expect(
          bodies['/api/me/change-password']?['current_password'],
          'Password123',
        );

        final logoutAllRes = await repo.logoutAllDevices();
        expect((logoutAllRes['data'] as Map)['revoked_tokens'], 3);
        expect(await tokenStorage.readToken(), isNull);

        expect(
          calls,
          containsAll([
            'POST /api/me/email-verification/send',
            'POST /api/me/email-verification/verify',
            'POST /api/auth/google',
            'POST /api/me/google/link',
            'POST /api/forgot-password',
            'POST /api/reset-password',
            'POST /api/me/change-password',
            'POST /api/logout-all',
          ]),
        );
      },
    );
  });

  group('UI Flows — Verify Email, Google Sign-In, Forgot/Change Password & Logout All', () {
    testWidgets(
      'Profile shows optional Verify Email banner, verifies 6-digit code, shows Verified badge, and links Google',
      (tester) async {
        final mockAuthRepo = MockAuthRepository();
        final authController = AuthController(
          mockAuthRepo,
          googleAuthService: const MockGoogleAuthService(
            idToken: 'mock-link-token',
            email: 'juan@example.com',
            displayName: 'Juan Dela Cruz',
          ),
        );
        final loginFuture = authController.login(
          email: 'juan@example.com',
          password: 'Password123',
        );
        await tester.pump(const Duration(seconds: 2));
        await loginFuture;
        await authController.updateProfile({
          'contact_number': '09171234567',
          'address_area': 'Zone 1, Santolan',
          'birthdate': '2000-05-14',
        });

        final attendanceController = AttendanceController(
          MockAttendanceRepository(),
          cache: LocalCache(
            storage: SecureLocalCacheStorage(useMemoryOnly: true),
          ),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthController>.value(
                value: authController,
              ),
              ChangeNotifierProvider<AttendanceController>.value(
                value: attendanceController,
              ),
              ChangeNotifierProvider<OperationsController>(
                create: (_) => OperationsController(
                  MockOperationsRepository(),
                  cache: LocalCache(
                    storage: SecureLocalCacheStorage(useMemoryOnly: true),
                  ),
                ),
              ),
              ChangeNotifierProvider<CommunityController>(
                create: (_) => CommunityController(
                  MockCommunityRepository(),
                  cache: LocalCache(
                    storage: SecureLocalCacheStorage(useMemoryOnly: true),
                  ),
                ),
              ),
              ChangeNotifierProvider<GuideController>(
                create: (_) => GuideController(MockGuideRepository()),
              ),
            ],
            child: const MaterialApp(home: ProfileScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Optional Verify Email banner appears while unverified
        expect(find.text('Verify your email (Optional)'), findsOneWidget);
        expect(find.text('Verify Email'), findsOneWidget);

        // Open Verify Email screen
        await tester.tap(find.text('Verify Email'));
        await tester.pumpAndSettle();
        expect(find.byType(VerifyEmailScreen), findsOneWidget);

        // Send 6-digit code & verify with mock code 123456
        await tester.tap(find.text('Send 6-digit code'));
        await tester.pumpAndSettle();
        expect(find.text('Resend 6-digit code'), findsOneWidget);

        await tester.enterText(find.byType(TextField), '123456');
        await tester.pump();
        final verifyBtn = find.widgetWithText(FilledButton, 'Verify Email');
        await tester.ensureVisible(verifyBtn);
        await tester.tap(verifyBtn);
        await tester.pumpAndSettle();

        // Back on Profile: banner gone, Verified badge visible!
        expect(find.text('Verify your email (Optional)'), findsNothing);
        expect(find.text('Verified'), findsWidgets);

        // Link Google account optionally from Profile
        final googleBtn = find.text('Continue with Google');
        await tester.ensureVisible(googleBtn);
        await tester.pumpAndSettle();
        await tester.tap(googleBtn);
        await tester.pumpAndSettle();

        expect(find.text('Google account linked'), findsOneWidget);
        expect(authController.isGoogleLinked, isTrue);
      },
    );

    testWidgets(
      'Login Continue with Google routes new resident to RegisterScreen with verified Gmail pre-filled',
      (tester) async {
        final mockAuthRepo = MockAuthRepository();
        final authController = AuthController(
          mockAuthRepo,
          googleAuthService: const MockGoogleAuthService(
            idToken: 'new:maria.santolan@gmail.com:Maria Santos',
            email: 'maria.santolan@gmail.com',
            displayName: 'Maria Santos',
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthController>.value(
            value: authController,
            child: const MaterialApp(home: LoginScreen()),
          ),
        );

        final googleBtn = find.text('Continue with Google');
        await tester.ensureVisible(googleBtn);
        await tester.tap(googleBtn);
        await tester.pumpAndSettle();

        expect(find.byType(RegisterScreen), findsOneWidget);
        expect(
          find.text('Verified Gmail pre-filled (maria.santolan@gmail.com)'),
          findsOneWidget,
        );
        expect(find.text('Maria'), findsOneWidget);
        expect(find.text('Santos'), findsOneWidget);
        expect(find.text('maria.santolan@gmail.com'), findsOneWidget);
      },
    );

    testWidgets(
      'RegisterScreen Continue with Google pre-fills verified Gmail in place',
      (tester) async {
        final mockAuthRepo = MockAuthRepository();
        final authController = AuthController(
          mockAuthRepo,
          googleAuthService: const MockGoogleAuthService(
            idToken: 'new:pedro.santolan@gmail.com:Pedro Reyes',
            email: 'pedro.santolan@gmail.com',
            displayName: 'Pedro Reyes',
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthController>.value(
            value: authController,
            child: MaterialApp(
              home: RegisterScreen(skillsRepository: _StubSkillsRepository()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final googleBtn = find.text('Continue with Google');
        await tester.ensureVisible(googleBtn);
        await tester.tap(googleBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Verified Gmail pre-filled (pedro.santolan@gmail.com)'),
          findsOneWidget,
        );
        expect(find.text('Pedro'), findsOneWidget);
        expect(find.text('Reyes'), findsOneWidget);
        expect(find.text('pedro.santolan@gmail.com'), findsOneWidget);
      },
    );

    testWidgets(
      'ForgotPasswordScreen, ChangePasswordScreen, and LogoutAllDevicesScreen complete full flows',
      (tester) async {
        final mockAuthRepo = MockAuthRepository();
        final authController = AuthController(mockAuthRepo);

        // 1. Forgot Password flow (6-digit code)
        await tester.pumpWidget(
          ChangeNotifierProvider<AuthController>.value(
            value: authController,
            child: const MaterialApp(home: LoginScreen()),
          ),
        );

        final forgotLink = find.text('Forgot password?');
        await tester.ensureVisible(forgotLink);
        await tester.tap(forgotLink);
        await tester.pumpAndSettle();
        expect(find.byType(ForgotPasswordScreen), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'juan@example.com',
        );
        await tester.tap(find.text('Send 6-digit reset code'));
        await tester.pumpAndSettle();
        expect(find.text('Resend 6-digit code'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField).at(1), '123456');
        await tester.enterText(
          find.byType(TextFormField).at(2),
          'NewPassword456!',
        );
        await tester.enterText(
          find.byType(TextFormField).at(3),
          'NewPassword456!',
        );

        final resetBtn = find.widgetWithText(FilledButton, 'Reset Password');
        await tester.ensureVisible(resetBtn);
        await tester.tap(resetBtn);
        await tester.pumpAndSettle();

        // Returned to LoginScreen after reset
        expect(find.byType(LoginScreen), findsOneWidget);

        // 2. Change Password flow
        final loginFuture = authController.login(
          email: 'juan@example.com',
          password: 'NewPassword456!',
        );
        await tester.pump(const Duration(seconds: 2));
        await loginFuture;

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthController>.value(
            value: authController,
            child: const MaterialApp(
              key: ValueKey('change_password_app'),
              home: ChangePasswordScreen(),
            ),
          ),
        );

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'NewPassword456!',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'BetterPass789!',
        );
        await tester.enterText(
          find.byType(TextFormField).at(2),
          'BetterPass789!',
        );

        final updateBtn = find.widgetWithText(FilledButton, 'Update Password');
        await tester.ensureVisible(updateBtn);
        await tester.tap(updateBtn);
        await tester.pumpAndSettle();
        expect(authController.error, isNull);

        // 3. Log out all devices flow
        await tester.pumpWidget(
          ChangeNotifierProvider<AuthController>.value(
            value: authController,
            child: const MaterialApp(
              key: ValueKey('logout_all_app'),
              home: LogoutAllDevicesScreen(),
            ),
          ),
        );

        final logoutAllBtn =
            find.widgetWithText(FilledButton, 'Log out all devices');
        await tester.ensureVisible(logoutAllBtn);
        await tester.tap(logoutAllBtn);
        await tester.pumpAndSettle();

        expect(authController.isLoggedIn, isFalse);
      },
    );
  });
}
