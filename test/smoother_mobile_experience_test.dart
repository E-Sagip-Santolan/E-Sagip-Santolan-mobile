import 'dart:async';

import 'package:esagip_mobile/data/attendance_controller.dart';
import 'package:esagip_mobile/data/attendance_repository.dart';
import 'package:esagip_mobile/data/auth_controller.dart';
import 'package:esagip_mobile/data/auth_repository.dart';
import 'package:esagip_mobile/data/community_controller.dart';
import 'package:esagip_mobile/data/community_repository.dart';
import 'package:esagip_mobile/data/local_cache.dart';
import 'package:esagip_mobile/data/operations_controller.dart';
import 'package:esagip_mobile/data/operations_repository.dart';
import 'package:esagip_mobile/screens/attendance/attendance_screen.dart';
import 'package:esagip_mobile/screens/auth/login_screen.dart';
import 'package:esagip_mobile/screens/community/community_screen.dart';
import 'package:esagip_mobile/screens/community/community_widgets.dart';
import 'package:esagip_mobile/screens/operations/my_tasks_screen.dart';
import 'package:esagip_mobile/screens/operations_screen.dart';
import 'package:esagip_mobile/widgets/server_wakeup_banner.dart';
import 'package:esagip_mobile/widgets/skeleton_loader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _SlowOperationsRepository implements OperationsRepository {
  final Completer<List<Map<String, dynamic>>> listCompleter = Completer();
  final Completer<List<Map<String, dynamic>>> myOpsCompleter = Completer();

  @override
  Future<List<Map<String, dynamic>>> list() => listCompleter.future;

  @override
  Future<List<Map<String, dynamic>>> myOperations() => myOpsCompleter.future;

  @override
  Future<Map<String, dynamic>> detail(int id) async => {'id': id};

  @override
  Future<Map<String, dynamic>> signup(
    int id, {
    required bool safetyAcknowledged,
    String? reminderVersion,
  }) async =>
      {'id': id, 'is_signed_up': true};

  @override
  Future<Map<String, dynamic>> cancel(int id) async =>
      {'id': id, 'is_signed_up': false};
}

class _SlowCommunityRepository implements CommunityRepository {
  final Completer<List<Map<String, dynamic>>> itemsCompleter = Completer();
  final Completer<List<Map<String, dynamic>>> centersCompleter = Completer();
  final Completer<List<Map<String, dynamic>>> contactsCompleter = Completer();
  final Completer<List<Map<String, dynamic>>> tipsCompleter = Completer();

  @override
  Future<List<Map<String, dynamic>>> items({String? type}) =>
      itemsCompleter.future;

  @override
  Future<List<Map<String, dynamic>>> evacuationCenters() =>
      centersCompleter.future;

  @override
  Future<List<Map<String, dynamic>>> emergencyContacts() =>
      contactsCompleter.future;

  @override
  Future<List<Map<String, dynamic>>> tips() => tipsCompleter.future;
}

class _ConfirmedAttendanceRepository implements AttendanceRepository {
  @override
  Future<Map<String, dynamic>> history() async => {
        'total_hours': 2.5,
        'records': [
          {
            'id': 11,
            'operation_id': 77,
            'operation_title': 'Santolan Flood Clearing',
            'operation_starts_at': DateTime.now()
                .subtract(const Duration(hours: 3))
                .toIso8601String(),
            'checkin_at': DateTime.now()
                .subtract(const Duration(hours: 3))
                .toIso8601String(),
            'checkout_at': DateTime.now()
                .subtract(const Duration(minutes: 30))
                .toIso8601String(),
            'hours': 2.5,
            'status': 'confirmed',
          },
        ],
      };

  @override
  Future<Map<String, dynamic>> checkIn(
    int operationId,
    String code, {
    bool recordedOffline = false,
    String? clientRecordedAt,
  }) async =>
      {};

  @override
  Future<Map<String, dynamic>> checkOut(
    int operationId, {
    bool recordedOffline = false,
    String? clientCheckoutAt,
  }) async =>
      {};
}

class _SlowAuthRepository implements AuthRepository {
  final Completer<Map<String, dynamic>> loginCompleter = Completer();

  @override
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) =>
      loginCompleter.future;

  @override
  Future<Map<String, dynamic>> register(Map<String, dynamic> data) async => {};

  @override
  Future<Map<String, dynamic>> resubmitRegistration(
    Map<String, dynamic> data,
  ) async =>
      {};

  @override
  Future<void> logout() async {}

  @override
  Future<Map<String, dynamic>> logoutAllDevices() async =>
      {'data': {'revoked_tokens': 1}, 'message': 'Logged out from all devices.'};

  @override
  Future<GoogleAuthResult> signInWithGoogle(String idToken) async =>
      GoogleAuthResult(
        needsRegistration: false,
        user: const {'id': 1, 'status': 'approved'},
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
  Future<Map<String, dynamic>?> me() async => null;

  @override
  Future<Map<String, dynamic>?> cachedUser() async => null;

  @override
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async =>
      {};

  @override
  Future<Map<String, dynamic>> deactivateAccount(String password) async => {};

  @override
  Future<String?> checkEmailAvailability(String email) async => null;
}

void main() {
  testWidgets(
    'Shows skeleton loading without wake-up banner and supports loading cached operations offline',
    (tester) async {
      final cache = LocalCache(storage: SecureLocalCacheStorage(useMemoryOnly: true));
      await cache.saveJson(LocalCache.operationsKey, [
        {
          'id': 1,
          'title': 'Cached Riverbank Relief',
          'description': 'Cached mission details',
          'location': 'Santolan Covered Court',
          'starts_at': DateTime.now()
              .add(const Duration(hours: 2))
              .toIso8601String(),
          'ends_at': DateTime.now()
              .add(const Duration(hours: 5))
              .toIso8601String(),
          'volunteer_slots': 10,
          'signed_up_count': 4,
          'remaining_slots': 6,
          'display_status': 'scheduled',
          'is_signed_up': false,
          'is_full': false,
          'skills': [],
        },
      ]);

      final repo = _SlowOperationsRepository();
      final controller = OperationsController(repo, cache: cache);

      await tester.pumpWidget(
        ChangeNotifierProvider<OperationsController>.value(
          value: controller,
          child: const MaterialApp(home: OperationsScreen()),
        ),
      );
      await tester.pump();

      // Immediate skeleton placeholder while loading (no wake-up banner)
      expect(find.byType(OperationCardSkeleton), findsAtLeastNWidgets(2));
      expect(find.text(serverWakeUpMessage), findsNothing);

      // Even after 4 seconds, stays on clean skeleton loading without wake-up banner
      await tester.pump(const Duration(seconds: 4));
      expect(find.byType(OperationCardSkeleton), findsAtLeastNWidgets(2));
      expect(find.text(serverWakeUpMessage), findsNothing);

      // Offline cache fallback still works when invoked
      await controller.useCachedDataOffline();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Cached Riverbank Relief'), findsOneWidget);
      expect(controller.isUsingCachedData, isTrue);

      repo.listCompleter.complete([]);
      await tester.pump();
    },
  );

  testWidgets(
    'MyTasksScreen and CommunityScreen display smooth skeleton cards while loading',
    (tester) async {
      final opsRepo = _SlowOperationsRepository();
      final opsController = OperationsController(
        opsRepo,
        cache: LocalCache(storage: SecureLocalCacheStorage(useMemoryOnly: true)),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<OperationsController>.value(
          value: opsController,
          child: const MaterialApp(home: MyTasksScreen()),
        ),
      );
      await tester.pump();

      expect(find.byType(MyTasksSkeleton), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      expect(find.byType(MyTasksSkeleton), findsOneWidget);
      expect(find.text(serverWakeUpMessage), findsNothing);

      opsRepo.myOpsCompleter.complete([]);
      await tester.pump();

      final commRepo = _SlowCommunityRepository();
      final commController = CommunityController(
        commRepo,
        cache: LocalCache(storage: SecureLocalCacheStorage(useMemoryOnly: true)),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<CommunityController>.value(
          value: commController,
          child: const MaterialApp(home: CommunityScreen()),
        ),
      );
      await tester.pump();

      expect(find.byType(CommunityHubSkeleton), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      expect(find.byType(CommunityHubSkeleton), findsOneWidget);
      expect(find.text(serverWakeUpMessage), findsNothing);

      commRepo.itemsCompleter.complete([]);
      commRepo.centersCompleter.complete([]);
      commRepo.contactsCompleter.complete([]);
      commRepo.tipsCompleter.complete([]);
      await tester.pump();
    },
  );

  testWidgets(
    'AttendanceScreen highlights confirmed attendance with the green-light banner',
    (tester) async {
      final opsRepo = _SlowOperationsRepository();
      opsRepo.myOpsCompleter.complete([]);
      final opsController = OperationsController(
        opsRepo,
        cache: LocalCache(storage: SecureLocalCacheStorage(useMemoryOnly: true)),
      );
      final attendanceController = AttendanceController(
        _ConfirmedAttendanceRepository(),
        cache: LocalCache(storage: SecureLocalCacheStorage(useMemoryOnly: true)),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<OperationsController>.value(
              value: opsController,
            ),
            ChangeNotifierProvider<AttendanceController>.value(
              value: attendanceController,
            ),
          ],
          child: const MaterialApp(home: AttendanceScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text("Cleared & Confirmed by BDRRMC — you're all set!"),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.verified_rounded), findsOneWidget);
    },
  );

  testWidgets(
    'Login button triggers haptic feedback and immediately shows a spinner',
    (tester) async {
      final hapticCalls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          hapticCalls.add(call);
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final authRepo = _SlowAuthRepository();
      final authController = AuthController(authRepo);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthController>.value(
          value: authController,
          child: const MaterialApp(home: LoginScreen()),
        ),
      );

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'volunteer@santolan.ph',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Password123',
      );

      final loginBtn = find.widgetWithText(FilledButton, 'Log in');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pump();

      expect(hapticCalls, isNotEmpty);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Complete pending timer cleanly
      authRepo.loginCompleter.complete({'id': 1, 'status': 'approved'});
      await tester.pump();
    },
  );
}
