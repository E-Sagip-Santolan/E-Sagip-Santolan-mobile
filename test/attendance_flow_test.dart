import 'dart:convert';

import 'package:esagip_mobile/data/api_attendance_repository.dart';
import 'package:esagip_mobile/data/api_client.dart';
import 'package:esagip_mobile/data/attendance_controller.dart';
import 'package:esagip_mobile/data/attendance_repository.dart';
import 'package:esagip_mobile/data/mock_attendance_repository.dart';
import 'package:esagip_mobile/data/mock_operations_repository.dart';
import 'package:esagip_mobile/data/operations_controller.dart';
import 'package:esagip_mobile/data/token_storage.dart';
import 'package:esagip_mobile/screens/attendance/attendance_screen.dart';
import 'package:esagip_mobile/screens/attendance/participation_history_screen.dart';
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

class _ErrorAttendanceRepository implements AttendanceRepository {
  @override
  Future<Map<String, dynamic>> checkIn(int operationId, String code) async {
    throw StateError('Check-in not open yet.');
  }

  @override
  Future<Map<String, dynamic>> checkOut(int operationId) async {
    throw StateError('Unable to check out.');
  }

  @override
  Future<Map<String, dynamic>> history() async {
    throw StateError('Unable to load history.');
  }
}

void main() {
  group('Phase 4 Task 1 — Mock Attendance Flow', () {
    test('wrong code fails with exact message, 123456 succeeds, check-out sets time',
        () async {
      final controller = AttendanceController(MockAttendanceRepository());

      // Wrong code fails
      final wrong = await controller.checkIn(1, '000000');
      expect(wrong, false);
      expect(controller.error, 'That code is not correct.');

      // Right code 123456 succeeds
      final ok = await controller.checkIn(1, '123456');
      expect(ok, true);
      final rec = controller.recordForOperation(1);
      expect(rec, isNotNull);
      expect(rec!['status'], 'pending');
      expect(AttendanceController.statusLabel(rec), 'Waiting for confirmation');
      expect(rec['checkin_at'], isNotNull);
      expect(rec['checkout_at'], isNull);

      // Check-out sets checkout_at
      final outOk = await controller.checkOut(1);
      expect(outOk, true);
      final afterOut = controller.recordForOperation(1);
      expect(afterOut?['checkout_at'], isNotNull);
      expect(afterOut?['status'], 'pending');
      expect(controller.totalHours, 7.5);
    });

    testWidgets(
      'UI flow: check in with wrong code shows error, 123456 shows Waiting for confirmation, check out and view history',
      (tester) async {
        final opsController = OperationsController(MockOperationsRepository());
        final attendanceController =
            AttendanceController(MockAttendanceRepository());

        // Join ongoing mock operation #1
        await opsController.signup(1, safetyAcknowledged: true);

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

        expect(find.text('Flood Relief Distribution'), findsOneWidget);
        expect(find.text('NOT CHECKED IN'), findsOneWidget);
        expect(find.text('Enter 6-digit Check-In Code'), findsOneWidget);

        // Open CheckInScreen
        await tester.tap(find.text('Enter 6-digit Check-In Code'));
        await tester.pumpAndSettle();
        expect(find.text('Check in for duty'), findsOneWidget);

        // Enter wrong code -> shows server error message
        await tester.enterText(find.byType(TextField), '999999');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm check-in'));
        await tester.pumpAndSettle();
        expect(find.text('That code is not correct.'), findsOneWidget);

        // Enter valid code 123456 -> succeeds and returns to AttendanceScreen
        await tester.enterText(find.byType(TextField), '123456');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm check-in'));
        await tester.pumpAndSettle();

        expect(find.text('WAITING FOR CONFIRMATION'), findsOneWidget);
        expect(find.text('Check Out Now'), findsOneWidget);

        // Tap Check Out Now
        await tester.tap(find.text('Check Out Now'));
        await tester.pumpAndSettle();
        expect(find.text('Check Out Now'), findsNothing);
        expect(find.text('WAITING FOR CONFIRMATION'), findsOneWidget);

        // Open History from Header
        await tester.tap(find.text('History'));
        await tester.pumpAndSettle();

        expect(find.text('Participation History'), findsOneWidget);
        expect(find.text('7.50 hrs'), findsOneWidget);
        expect(find.text('Flood Relief Distribution'), findsOneWidget);
        expect(find.text('Evacuation Center Support'), findsOneWidget);
      },
    );

    testWidgets('shows error state and retry on ParticipationHistoryScreen',
        (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AttendanceController>.value(
          value: AttendanceController(_ErrorAttendanceRepository()),
          child: const MaterialApp(home: ParticipationHistoryScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Unable to load history.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('Phase 4 Task 2 — Live ApiAttendanceRepository', () {
    test(
      'calls checkin, checkout, and me/attendance and surfaces 409 & 422 messages',
      () async {
        final tokenStorage = _MemoryTokenStorage('live-volunteer-token');
        bool checkedIn = false;
        bool checkedOut = false;
        bool adminConfirmed = false;
        String? lastAuth;

        final mockHttp = MockClient((request) async {
          lastAuth = request.headers['Authorization'];

          if (request.method == 'POST' &&
              request.url.path.endsWith('/operations/7/checkin')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (checkedIn) {
              return http.Response(
                jsonEncode({
                  'message': 'You have already checked in for this operation.',
                }),
                409,
              );
            }
            if (body['code'] != '482910') {
              return http.Response(
                jsonEncode({
                  'message': 'The given data was invalid.',
                  'errors': {
                    'code': ['That code is not correct.'],
                  },
                }),
                422,
              );
            }
            checkedIn = true;
            return http.Response(
              jsonEncode({
                'data': {
                  'id': 15,
                  'signup_id': 22,
                  'operation_id': 7,
                  'checkin_at': '2026-12-10T08:05:00+08:00',
                  'checkout_at': null,
                  'status': 'pending',
                  'source': 'app',
                },
                'message': 'Checked in successfully.',
              }),
              201,
            );
          }

          if (request.method == 'POST' &&
              request.url.path.endsWith('/operations/7/checkout')) {
            if (!checkedIn || checkedOut) {
              return http.Response(
                jsonEncode({'message': 'Checkout is not available.'}),
                409,
              );
            }
            checkedOut = true;
            return http.Response(
              jsonEncode({
                'data': {
                  'id': 15,
                  'signup_id': 22,
                  'operation_id': 7,
                  'checkin_at': '2026-12-10T08:05:00+08:00',
                  'checkout_at': '2026-12-10T12:35:00+08:00',
                  'status': 'pending',
                  'source': 'app',
                  'hours': 0,
                },
                'message': 'Checked out successfully.',
              }),
              200,
            );
          }

          if (request.method == 'GET' &&
              request.url.path.endsWith('/me/attendance')) {
            final records = checkedIn
                ? [
                    {
                      'id': 15,
                      'operation_id': 7,
                      'operation_title': 'Community Relief Distribution',
                      'operation_starts_at': '2026-12-10T08:00:00+08:00',
                      'checkin_at': '2026-12-10T08:05:00+08:00',
                      'checkout_at':
                          checkedOut ? '2026-12-10T12:35:00+08:00' : null,
                      'status': adminConfirmed ? 'confirmed' : 'pending',
                      'source': 'app',
                      'hours': adminConfirmed ? 4.5 : 0,
                    },
                  ]
                : [];
            return http.Response(
              jsonEncode({
                'data': {
                  'records': records,
                  'total_hours': adminConfirmed ? 4.5 : 0,
                },
                'message': 'OK',
              }),
              200,
            );
          }

          return http.Response(jsonEncode({'message': 'Not found.'}), 404);
        });

        final client = ApiClient(client: mockHttp, tokenStorage: tokenStorage);
        final controller =
            AttendanceController(ApiAttendanceRepository(apiClient: client));

        // 422 wrong code
        final wrongCode = await controller.checkIn(7, '111111');
        expect(wrongCode, false);
        expect(controller.lastStatusCode, 422);
        expect(controller.error, 'That code is not correct.');
        expect(lastAuth, 'Bearer live-volunteer-token');

        // 201 valid code
        final validCheckIn = await controller.checkIn(7, '482910');
        expect(validCheckIn, true);
        expect(controller.recordForOperation(7)?['status'], 'pending');

        // 409 duplicate check-in
        final dup = await controller.checkIn(7, '482910');
        expect(dup, false);
        expect(controller.lastStatusCode, 409);
        expect(
          controller.error,
          'You have already checked in for this operation.',
        );

        // 200 check-out
        final out = await controller.checkOut(7);
        expect(out, true);
        expect(
          controller.recordForOperation(7)?['checkout_at'],
          '2026-12-10T12:35:00+08:00',
        );
        expect(controller.totalHours, 0.0);

        // Admin confirms -> history updates to confirmed with 4.5 hours
        adminConfirmed = true;
        await controller.loadHistory();
        expect(controller.recordForOperation(7)?['status'], 'confirmed');
        expect(controller.totalHours, 4.5);
      },
    );
  });
}
