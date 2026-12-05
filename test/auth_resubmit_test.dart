import 'dart:convert';
import 'dart:typed_data';

import 'package:esagip_mobile/data/api_auth_repository.dart';
import 'package:esagip_mobile/data/api_client.dart';
import 'package:esagip_mobile/data/auth_controller.dart';
import 'package:esagip_mobile/data/auth_repository.dart';
import 'package:esagip_mobile/data/token_storage.dart';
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
  Future<Map<String, dynamic>?> me() async => currentUser;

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
          'email': 'rejected@example.com',
          'status': 'rejected',
          'rejection_reason': 'Address was incomplete.',
          'contact_number': '09171234567',
          'address_area': 'Zone 1, Santolan',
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
  });
}
