import 'dart:convert';
import 'dart:typed_data';

import 'package:esagip_mobile/data/api_auth_repository.dart';
import 'package:esagip_mobile/data/api_client.dart';
import 'package:esagip_mobile/data/auth_controller.dart';
import 'package:esagip_mobile/data/auth_repository.dart';
import 'package:esagip_mobile/data/local_cache.dart';
import 'package:esagip_mobile/data/skills_repository.dart';
import 'package:esagip_mobile/data/token_storage.dart';
import 'package:esagip_mobile/screens/auth/register_screen.dart';
import 'package:esagip_mobile/screens/auth/rejected_screen.dart';
import 'package:esagip_mobile/utils/name_capitalization_formatter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _MemoryTokenStorage implements TokenStorage {
  String? token;

  _MemoryTokenStorage([this.token]);

  @override
  Future<void> saveToken(String value) async => token = value;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> deleteToken() async => token = null;
}

class _MemoryCacheStorage implements LocalCacheStorage {
  final Map<String, String> store = {};

  @override
  Future<void> write(String key, String value) async => store[key] = value;

  @override
  Future<String?> read(String key) async => store[key];

  @override
  Future<void> delete(String key) async => store.remove(key);
}

class _OfflineSkillsRepository extends SkillsRepository {
  _OfflineSkillsRepository()
      : super(cache: LocalCache(storage: _MemoryCacheStorage()));

  @override
  Future<Map<String, List<Skill>>> getSkillsByCategory() async {
    throw StateError('No internet connection.');
  }
}

class _StubResubmitAuthRepository implements AuthRepository {
  Map<String, dynamic>? currentUser;
  int checkEmailCalls = 0;
  int resubmitCalls = 0;
  Map<String, dynamic>? lastResubmitPayload;

  _StubResubmitAuthRepository(this.currentUser);

  @override
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async =>
      currentUser!;

  @override
  Future<void> logout() async => currentUser = null;

  @override
  Future<Map<String, dynamic>> logoutAllDevices() async {
    currentUser = null;
    return {'data': {'revoked_tokens': 1}, 'message': 'Logged out from all devices.'};
  }

  @override
  Future<GoogleAuthResult> signInWithGoogle(String idToken) async =>
      GoogleAuthResult(
        needsRegistration: false,
        user: currentUser,
        idToken: idToken,
        message: 'Logged in with Google.',
      );

  @override
  Future<Map<String, dynamic>> linkGoogleAccount(String idToken) async =>
      {'data': {'google_linked': true}, 'message': 'Google account linked.'};

  @override
  Future<Map<String, dynamic>> sendEmailVerificationCode() async =>
      {'data': {}, 'message': 'Verification code sent.'};

  @override
  Future<Map<String, dynamic>> verifyEmailCode(String code) async =>
      {'data': {'email_verified_at': '2026-12-07T09:00:00+08:00'}, 'message': 'Email verified.'};

  @override
  Future<Map<String, dynamic>> requestPasswordReset(String email) async =>
      {'data': {'expires_in_minutes': 15}, 'message': 'Code sent.'};

  @override
  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async =>
      {'data': null, 'message': 'Password reset successfully.'};

  @override
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async =>
      {'data': {'must_change_password': false}, 'message': 'Password updated successfully.'};

  @override
  Future<Map<String, dynamic>?> me() async => currentUser;

  @override
  Future<Map<String, dynamic>?> cachedUser() async => currentUser;

  @override
  Future<Map<String, dynamic>> deactivateAccount(String password) async {
    currentUser = null;
    return {'data': {}, 'message': 'Account deactivated.'};
  }

  @override
  Future<Map<String, dynamic>> register(Map<String, dynamic> data) async =>
      throw StateError('register should not be called during resubmit');

  @override
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async =>
      currentUser!;

  @override
  Future<String?> checkEmailAvailability(String email) async {
    checkEmailCalls++;
    return 'This email is already used.';
  }

  @override
  Future<Map<String, dynamic>> resubmitRegistration(
    Map<String, dynamic> data,
  ) async {
    resubmitCalls++;
    lastResubmitPayload = data;
    currentUser = {
      ...currentUser!,
      ...data,
      'status': 'pending',
      'rejection_reason': null,
    };
    return currentUser!;
  }
}

void main() {
  group('BUG-006 & Email Check — ApiAuthRepository', () {
    test('checkEmailAvailability uses POST /api/register/check-email',
        () async {
      String? capturedPath;
      Map<String, dynamic>? capturedBody;

      final mockHttp = MockClient((request) async {
        capturedPath = request.url.path;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;

        if (capturedBody?['email'] == 'taken@example.com') {
          return http.Response(
            jsonEncode({
              'data': {'available': false},
              'message': 'This email is already used.',
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode({
            'data': {'available': true},
            'message': 'Email is available.',
          }),
          200,
        );
      });

      final repo = ApiAuthRepository(
        apiClient: ApiClient(
          client: mockHttp,
          tokenStorage: _MemoryTokenStorage(),
        ),
        tokenStorage: _MemoryTokenStorage(),
      );

      final takenMsg = await repo.checkEmailAvailability('taken@example.com');
      expect(capturedPath, endsWith('/register/check-email'));
      expect(takenMsg, 'This email is already used.');

      final availableMsg =
          await repo.checkEmailAvailability('fresh@example.com');
      expect(availableMsg, isNull);
    });

    test('resubmitRegistration posts multipart to POST /api/me/resubmit with Bearer token',
        () async {
      String? capturedPath;
      String? capturedAuth;
      String? capturedContentType;
      String? capturedBody;

      final mockHttp = MockClient((request) async {
        capturedPath = request.url.path;
        capturedAuth = request.headers['Authorization'];
        capturedContentType = request.headers['content-type'] ??
            request.headers['Content-Type'];
        capturedBody = latin1.decode(request.bodyBytes);

        return http.Response(
          jsonEncode({
            'data': {
              'id': 12,
              'name': 'Juan Dela Cruz Updated',
              'email': 'rejected@example.com',
              'role': 'volunteer',
              'status': 'pending',
              'is_active': true,
              'rejection_reason': null,
              'permissions': [],
              'profile': {
                'contact_number': '09171234567',
                'address_area': 'Zone 1, Santolan',
                'birthdate': '2000-05-14',
                'is_resident': true,
                'availability': 'available',
                'skills': [
                  {'id': 1, 'name': 'First Aid', 'category': 'Medical'},
                ],
              },
            },
            'message': 'Registration resubmitted. Waiting for admin approval.',
          }),
          200,
        );
      });

      final tokenStorage = _MemoryTokenStorage('rejected-user-token');
      final controller = AuthController(
        ApiAuthRepository(
          apiClient: ApiClient(client: mockHttp, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
        ),
      );

      final ok = await controller.resubmitRegistration({
        'name': 'Juan Dela Cruz Updated',
        'contact_number': '09171234567',
        'address_area': 'Zone 1, Santolan',
        'birthdate': '2000-05-14',
        'is_resident': true,
        'availability': 'available',
        'skills': [1],
        'valid_id_bytes': Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]),
        'valid_id_filename': 'new_id.jpg',
      });

      expect(ok, true);
      expect(capturedPath, endsWith('/me/resubmit'));
      expect(capturedAuth, 'Bearer rejected-user-token');
      expect(capturedContentType, contains('multipart/form-data'));
      expect(capturedBody, contains('Juan Dela Cruz Updated'));
      expect(capturedBody, contains('new_id.jpg'));
      expect(controller.accountStatus, 'pending');
      expect(controller.user?['rejection_reason'], isNull);
    });

    testWidgets(
      'RejectedScreen Edit & Resubmit prefills user, skips email check, and transitions status to pending',
      (tester) async {
        final stubRepo = _StubResubmitAuthRepository({
          'id': 12,
          'name': 'Juan Dela Cruz',
          'first_name': 'Juan',
          'last_name': 'Dela Cruz',
          'email': 'rejected@example.com',
          'status': 'rejected',
          'rejection_reason': 'Address was incomplete.',
          'rejection_reasons': [
            'Blurry or unreadable Valid ID',
            'Incomplete Santolan zone',
          ],
          'contact_number': '09171234567',
          'address_area': 'Blk 1, Sitio Tawiran',
          'birthdate': '2000-05-14',
          'is_resident': true,
          'skills': [
            {'id': 1, 'name': 'First Aid', 'category': 'Medical'},
          ],
        });
        final controller = AuthController(stubRepo);
        await controller.initialize();

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthController>.value(
            value: controller,
            child: const MaterialApp(
              key: ValueKey('rejected_resubmit_app'),
              home: RejectedScreen(reason: 'Address was incomplete.'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Renders bullet-point rejection reasons
        expect(find.text('Blurry or unreadable Valid ID'), findsOneWidget);
        expect(find.text('Incomplete Santolan zone'), findsOneWidget);

        // Tap Edit & Resubmit
        await tester.tap(find.text('Edit & Resubmit'));
        await tester.pumpAndSettle();

        // Step 1 shows resubmit copy and prefilled read-only email
        expect(find.text('Update your registration'), findsOneWidget);
        expect(find.text('rejected@example.com'), findsOneWidget);
        expect(find.text('Password'), findsNothing);

        // Step 1 -> Step 2 (must NOT call checkEmailAvailability)
        await tester.scrollUntilVisible(
          find.text('Continue'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(stubRepo.checkEmailCalls, 0);

        // Step 2 -> Step 3 (keeping existing ID on file is allowed)
        expect(find.text('Upload a valid ID'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Continue'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 3 -> Step 4 (prefilled contact, address, birthdate, residency, skills)
        expect(find.text('Tell us about yourself'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Continue'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 4 -> Resubmit registration
        expect(find.text('Resubmit registration'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Resubmit registration'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Resubmit registration'));
        await tester.pumpAndSettle();

        expect(stubRepo.resubmitCalls, 1);
        expect(controller.accountStatus, 'pending');
        expect(controller.user?['rejection_reason'], isNull);
      },
    );

    test('NameCapitalizationFormatter capitalizes first letter of each word only and keeps cursor', () {
      const formatter = NameCapitalizationFormatter();

      expect(formatTitleCaseName('marvin soleybar'), 'Marvin Soleybar');
      expect(formatTitleCaseName('MARVIN SOLEYBAR'), 'Marvin Soleybar');
      expect(formatTitleCaseName('jUaN dElA cRuZ'), 'Juan Dela Cruz');
      expect(formatTitleCaseName("anna-marie o'connor"), "Anna-Marie O'Connor");

      const typed = TextEditingValue(
        text: 'jUAN dELA',
        selection: TextSelection.collapsed(offset: 4),
      );
      final result = formatter.formatEditUpdate(TextEditingValue.empty, typed);
      expect(result.text, 'Juan Dela');
      expect(result.selection, const TextSelection.collapsed(offset: 4));
    });

    test('SkillsRepository caches fetched skills locally and serves them when offline', () async {
      SkillsRepository.clearMemoryCache();
      final cacheStorage = _MemoryCacheStorage();
      var online = true;

      final mockHttp = MockClient((request) async {
        if (!online) {
          throw Exception('Network unreachable');
        }
        return http.Response(
          jsonEncode({
            'data': [
              {'id': 1, 'name': 'First Aid', 'category': 'Medical'},
              {'id': 2, 'name': 'Cooking', 'category': 'Relief Operations'},
            ],
            'message': 'OK',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final repo = SkillsRepository(
        apiClient: ApiClient(client: mockHttp, tokenStorage: _MemoryTokenStorage()),
        cache: LocalCache(storage: cacheStorage),
      );

      final loaded = await repo.getSkillsByCategory();
      expect(loaded['Medical']?.first.name, 'First Aid');
      expect(cacheStorage.store[LocalCache.skillsKey], isNotNull);

      SkillsRepository.clearMemoryCache();
      online = false;
      final offlineLoaded = await repo.getSkillsByCategory();
      expect(offlineLoaded['Medical']?.first.name, 'First Aid');
      expect(offlineLoaded['Relief Operations']?.first.name, 'Cooking');
    });

    testWidgets(
      'RegisterScreen allows continuing Step 3 without skills when offline and hides required-skill error',
      (tester) async {
        final stubRepo = _StubResubmitAuthRepository({
          'id': 15,
          'name': 'Maria Santos',
          'first_name': 'Maria',
          'last_name': 'Santos',
          'email': 'maria@example.com',
          'status': 'rejected',
          'contact_number': '09171234567',
          'address_area': 'Ilaya / Barangay Proper',
          'birthdate': '1999-03-10',
          'is_resident': true,
          'skills': [],
        });
        final controller = AuthController(stubRepo);
        await controller.initialize();

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthController>.value(
            value: controller,
            child: MaterialApp(
              key: const ValueKey('offline_skills_register_app'),
              home: RegisterScreen(
                isResubmit: true,
                skillsRepository: _OfflineSkillsRepository(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1 -> Step 2
        await tester.scrollUntilVisible(
          find.text('Continue'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 2 -> Step 3
        await tester.scrollUntilVisible(
          find.text('Continue'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('Select your skills (optional)'), findsOneWidget);
        expect(find.text('Please select at least one skill.'), findsNothing);

        // Step 3 -> Step 4 succeeds with 0 skills selected while offline
        await tester.scrollUntilVisible(
          find.text('Continue'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('Please select at least one skill.'), findsNothing);
        expect(find.text('Resubmit registration'), findsOneWidget);
      },
    );

    test('AuthController stays logged in offline with cached user and deactivateAccount calls POST /api/me/deactivate', () async {
      final tokenStorage = _MemoryTokenStorage('offline-user-token');
      final cacheStorage = _MemoryCacheStorage();
      final cache = LocalCache(storage: cacheStorage);
      var online = true;
      String? deactivatePath;
      Map<String, dynamic>? deactivateBody;

      final mockHttp = MockClient((request) async {
        if (!online) {
          throw Exception('No internet');
        }
        if (request.method == 'GET' && request.url.path.endsWith('/me')) {
          return http.Response(
            jsonEncode({
              'data': {
                'id': 12,
                'name': 'Juan Dela Cruz',
                'email': 'juan@example.com',
                'role': 'volunteer',
                'status': 'approved',
                'is_active': true,
                'profile': {
                  'contact_number': '09171234567',
                  'address_area': 'Zone 1, Santolan',
                  'birthdate': '2000-05-14',
                  'is_resident': true,
                  'availability': 'available',
                  'skills': [],
                },
              },
              'message': 'OK',
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'POST' &&
            request.url.path.endsWith('/me/deactivate')) {
          deactivatePath = request.url.path;
          deactivateBody = jsonDecode(request.body) as Map<String, dynamic>;
          if (deactivateBody?['password'] != 'Password123') {
            return http.Response(
              jsonEncode({
                'message': 'The given data was invalid.',
                'errors': {
                  'password': ['The provided password is incorrect.'],
                },
              }),
              422,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({
              'data': {
                'id': 12,
                'deleted_at': '2026-12-06T16:10:00+00:00',
                'recovery_deadline': '2027-02-04T16:10:00+00:00',
                'cancelled_future_signups': 1,
              },
              'message':
                  'Account deactivated. You have 60 days to request recovery from BDRRMC before personal data is permanently anonymized.',
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(jsonEncode({'message': 'Not found.'}), 404);
      });

      final repo = ApiAuthRepository(
        apiClient: ApiClient(client: mockHttp, tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
        cache: cache,
      );

      // 1) Online initialize caches user
      final onlineController = AuthController(repo);
      await onlineController.initialize();
      expect(onlineController.isLoggedIn, true);
      expect(onlineController.isOfflineMode, false);

      // 2) Restart app while offline -> stays logged in using cached user!
      online = false;
      final offlineController = AuthController(repo);
      await offlineController.initialize();
      expect(offlineController.initialized, true);
      expect(offlineController.isLoggedIn, true);
      expect(offlineController.isOfflineMode, true);
      expect(offlineController.user?['name'], 'Juan Dela Cruz');

      // 3) Back online -> wrong password fails with 422 without logging out
      online = true;
      final wrongResult = await offlineController.deactivateAccount('WrongPass');
      expect(wrongResult, isNull);
      expect(offlineController.error, 'The provided password is incorrect.');
      expect(offlineController.isLoggedIn, true);

      // 4) Correct password -> deactivates, clears token & user
      final okResult = await offlineController.deactivateAccount('Password123');
      expect(okResult, isNotNull);
      expect(deactivatePath, endsWith('/me/deactivate'));
      expect(deactivateBody, {'password': 'Password123'});
      expect(offlineController.isLoggedIn, false);
      expect(tokenStorage.token, isNull);
    });
  });
}
