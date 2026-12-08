import 'dart:convert';

import 'package:esagip_mobile/data/api_client.dart';
import 'package:esagip_mobile/data/api_operations_repository.dart';
import 'package:esagip_mobile/data/mock_operations_repository.dart';
import 'package:esagip_mobile/data/operations_controller.dart';
import 'package:esagip_mobile/data/operations_repository.dart';
import 'package:esagip_mobile/data/token_storage.dart';
import 'package:esagip_mobile/screens/operations/my_tasks_screen.dart';
import 'package:esagip_mobile/screens/operations/operation_detail_screen.dart';
import 'package:esagip_mobile/screens/operations_screen.dart';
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

class _StubOperationsRepository implements OperationsRepository {
  final List<Map<String, dynamic>> items;
  final Map<int, Map<String, dynamic>> details;
  final Object? listError;

  _StubOperationsRepository({
    this.items = const [],
    this.details = const {},
    this.listError,
  });

  @override
  Future<List<Map<String, dynamic>>> list() async {
    if (listError != null) throw listError!;
    return items;
  }

  @override
  Future<Map<String, dynamic>> detail(int id) async {
    return details[id]!;
  }

  @override
  Future<Map<String, dynamic>> signup(
    int id, {
    required bool safetyAcknowledged,
    String? reminderVersion,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<Map<String, dynamic>> cancel(int id) async {
    throw UnimplementedError();
  }

  @override
  Future<List<Map<String, dynamic>>> myOperations() async => [];
}

void main() {
  group('Task 1 — Mock Operations Flow', () {
    test('join drops slot count, updates My Tasks, and cancel restores it',
        () async {
      final repo = MockOperationsRepository();
      final controller = OperationsController(repo);

      await controller.loadOperations();
      expect(controller.operations.length, 3);
      expect(controller.operations[0]['title'], 'Flood Relief Distribution');
      expect(controller.operations[0]['remaining_slots'], 8);
      expect(controller.operations[1]['is_full'], true);

      // Join operation #1
      final joined = await controller.signup(
        1,
        safetyAcknowledged: true,
        reminderVersion: '1.0',
      );
      expect(joined, true);
      expect(controller.selectedOperation?['is_signed_up'], true);
      expect(controller.selectedOperation?['signed_up_count'], 13);
      expect(controller.selectedOperation?['remaining_slots'], 7);
      expect(controller.myTasks.length, 1);
      expect(controller.myTasks.first['id'], 1);

      // Full operation cannot be joined
      final joinedFull = await controller.signup(
        2,
        safetyAcknowledged: true,
        reminderVersion: '1.0',
      );
      expect(joinedFull, false);
      expect(controller.error, 'This operation is already full.');

      // Cancel operation #1
      final cancelled = await controller.cancel(1);
      expect(cancelled, true);
      expect(controller.selectedOperation?['is_signed_up'], false);
      expect(controller.selectedOperation?['signed_up_count'], 12);
      expect(controller.selectedOperation?['remaining_slots'], 8);
      expect(controller.myTasks, isEmpty);
    });

    testWidgets(
      'end-to-end UI: safety reminder gate, join drops slots, My Tasks updates, cancel restores',
      (tester) async {
        final controller = OperationsController(MockOperationsRepository());

        await tester.pumpWidget(
          ChangeNotifierProvider<OperationsController>.value(
            value: controller,
            child: const MaterialApp(home: OperationsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Open operations sort before Ongoing operations
        expect(find.text('Post-Flood Medical Mission'), findsOneWidget);
        expect(find.text('15 of 25 slots left'), findsOneWidget);

        // Scroll to Ongoing operation (Flood Relief Distribution) below Open ops
        final ongoingBtnFinder = find.widgetWithText(FilledButton, 'Ongoing');
        await tester.scrollUntilVisible(
          ongoingBtnFinder,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(ongoingBtnFinder);
        await tester.pumpAndSettle();
        expect(ongoingBtnFinder, findsOneWidget);
        await tester.tap(ongoingBtnFinder);
        await tester.pumpAndSettle();
        expect(
          find.text('You cannot join an ongoing operation.'),
          findsOneWidget,
        );

        // Scroll back up to scheduled open operation (Post-Flood Medical Mission) and open detail
        await tester.scrollUntilVisible(
          find.text('Post-Flood Medical Mission'),
          -250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Post-Flood Medical Mission'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Post-Flood Medical Mission'));
        await tester.pumpAndSettle();

        expect(find.text('10 / 25 (15 left)'), findsOneWidget);

        // Scroll to Join Operation button and tap it
        await tester.scrollUntilVisible(
          find.text('Join Operation'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Join Operation'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Join Operation'));
        await tester.pumpAndSettle();

        // Safety reminder dialog appears with disabled Join button
        expect(find.text('Before you join this operation'), findsOneWidget);
        final dialogJoinFinder = find.descendant(
          of: find.byType(Dialog),
          matching: find.widgetWithText(FilledButton, 'Join Operation'),
        );
        expect(
          tester.widget<FilledButton>(dialogJoinFinder).onPressed,
          isNull,
        );

        // Tick checkbox -> button becomes enabled
        await tester.tap(
          find.text('I have read and understood the safety reminder'),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<FilledButton>(dialogJoinFinder).onPressed,
          isNotNull,
        );

        // Confirm join
        await tester.tap(dialogJoinFinder);
        await tester.pumpAndSettle();

        expect(find.text('11 / 25 (14 left)'), findsOneWidget);
        expect(find.text('Cancel Signup'), findsOneWidget);
        expect(controller.myTasks.length, 1);

        // Verify My Tasks screen displays joined operation
        await tester.pumpWidget(
          ChangeNotifierProvider<OperationsController>.value(
            value: controller,
            child: const MaterialApp(
              key: ValueKey('my_tasks_app'),
              home: MyTasksScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Post-Flood Medical Mission'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);

        // Cancel directly from My Tasks
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Yes, cancel sign-up'));
        await tester.pumpAndSettle();

        expect(find.text('No active duty'), findsOneWidget);
        expect(controller.myTasks, isEmpty);
        final op3 = controller.operations.firstWhere((op) => op['id'] == 3);
        expect(op3['remaining_slots'], 15);
      },
    );

    testWidgets('renders cancelled, completed, empty, and error states',
        (tester) async {
      // Cancelled & Completed states on OperationDetailScreen
      final stubRepo = _StubOperationsRepository(
        details: {
          10: {
            'id': 10,
            'title': 'Cancelled Cleanup',
            'description': 'Cancelled due to weather.',
            'location': 'Santolan Creek',
            'starts_at': '2026-12-10T08:00:00+08:00',
            'ends_at': '2026-12-10T12:00:00+08:00',
            'volunteer_slots': 10,
            'signed_up_count': 2,
            'remaining_slots': 8,
            'display_status': 'cancelled',
            'is_full': false,
            'is_signed_up': false,
            'skills': [],
          },
          11: {
            'id': 11,
            'title': 'Completed Distribution',
            'description': 'Already completed.',
            'location': 'Santolan Hall',
            'starts_at': '2026-11-10T08:00:00+08:00',
            'ends_at': '2026-11-10T12:00:00+08:00',
            'volunteer_slots': 10,
            'signed_up_count': 10,
            'remaining_slots': 0,
            'display_status': 'completed',
            'is_full': true,
            'is_signed_up': false,
            'skills': [],
          },
        },
      );

      final detailController = OperationsController(stubRepo);
      await tester.pumpWidget(
        ChangeNotifierProvider<OperationsController>.value(
          value: detailController,
          child: const MaterialApp(
            key: ValueKey('cancelled_detail_app'),
            home: OperationDetailScreen(operationId: 10),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('This operation has been cancelled.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('This operation has been cancelled.'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider<OperationsController>.value(
          value: OperationsController(stubRepo),
          child: const MaterialApp(
            key: ValueKey('completed_detail_app'),
            home: OperationDetailScreen(operationId: 11),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('This operation has been completed.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('This operation has been completed.'), findsOneWidget);

      // Empty state on OperationsScreen
      await tester.pumpWidget(
        ChangeNotifierProvider<OperationsController>.value(
          value: OperationsController(_StubOperationsRepository(items: [])),
          child: const MaterialApp(
            key: ValueKey('empty_ops_app'),
            home: OperationsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No available operations yet'), findsOneWidget);

      // Error state on OperationsScreen
      await tester.pumpWidget(
        ChangeNotifierProvider<OperationsController>.value(
          value: OperationsController(
            _StubOperationsRepository(
              listError: StateError('Unable to reach server.'),
            ),
          ),
          child: const MaterialApp(
            key: ValueKey('error_ops_app'),
            home: OperationsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unable to reach server.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('Task 2 — Live ApiOperationsRepository & Multi-Account Integration', () {
    test(
      'connects list, detail, signup (with reminder_version), cancel-signup, my-tasks, and handles 409/422/401 across accounts',
      () async {
        final tokenStorage = _MemoryTokenStorage('token-volunteer-a');
        final signedUpUsers = <String>{};
        String? capturedAuthHeader;
        Map<String, dynamic>? capturedSignupBody;

        Map<String, dynamic> buildOperation(String currentToken) {
          final count = 1 + signedUpUsers.length;
          final remaining = 3 - count;
          return {
            'id': 7,
            'title': 'Community Relief Distribution',
            'description': 'Distribute relief packs to residents.',
            'location': 'Santolan Multi-Purpose Hall',
            'starts_at': '2026-12-10T08:00:00+08:00',
            'ends_at': '2026-12-10T16:00:00+08:00',
            'volunteer_slots': 3,
            'status': 'scheduled',
            'display_status': 'scheduled',
            'signed_up_count': count,
            'remaining_slots': remaining,
            'is_full': remaining == 0,
            'is_signed_up': signedUpUsers.contains(currentToken),
            'safety_reminder': 'Wear closed-toe shoes.',
            'safety_reminder_version': '1.1',
            'skills': [
              {'id': 1, 'name': 'First Aid', 'category': 'Medical'},
            ],
          };
        }

        final mockHttp = MockClient((request) async {
          final auth = request.headers['Authorization'] ?? '';
          capturedAuthHeader = auth;

          if (auth == 'Bearer expired-token') {
            return http.Response(
              jsonEncode({'message': 'Unauthenticated.'}),
              401,
            );
          }

          if (request.method == 'GET' && request.url.path.endsWith('/operations')) {
            return http.Response(
              jsonEncode({
                'data': [buildOperation(auth)],
                'message': 'OK',
                'meta': {'page': 1, 'per_page': 15, 'total': 1, 'last_page': 1},
              }),
              200,
            );
          }

          if (request.method == 'GET' &&
              request.url.path.endsWith('/operations/7')) {
            return http.Response(
              jsonEncode({'data': buildOperation(auth), 'message': 'OK'}),
              200,
            );
          }

          if (request.method == 'POST' &&
              request.url.path.endsWith('/operations/7/signup')) {
            capturedSignupBody =
                jsonDecode(request.body) as Map<String, dynamic>;

            if (capturedSignupBody?['reminder_version'] != '1.1') {
              return http.Response(
                jsonEncode({
                  'message': 'The given data was invalid.',
                  'errors': {
                    'reminder_version': ['Safety reminder version is outdated.'],
                  },
                }),
                422,
              );
            }

            if (signedUpUsers.contains(auth)) {
              return http.Response(
                jsonEncode({
                  'message': 'You have already signed up for this operation.',
                }),
                409,
              );
            }

            signedUpUsers.add(auth);
            return http.Response(
              jsonEncode({
                'data': {
                  'operation_id': 7,
                  'user_id': 12,
                  'status': 'signed_up',
                  'acknowledged_at': '2026-11-29T09:10:00+08:00',
                  'reminder_version': '1.1',
                },
                'message': 'Signed up for operation.',
              }),
              201,
            );
          }

          if (request.method == 'POST' &&
              request.url.path.endsWith('/operations/7/cancel-signup')) {
            signedUpUsers.remove(auth);
            return http.Response(
              jsonEncode({
                'data': {
                  'operation_id': 7,
                  'user_id': 12,
                  'status': 'cancelled',
                },
                'message': 'Sign-up cancelled.',
              }),
              200,
            );
          }

          if (request.method == 'GET' && request.url.path.endsWith('/my-tasks')) {
            return http.Response(
              jsonEncode({
                'data': signedUpUsers.contains(auth)
                    ? [buildOperation(auth)]
                    : [],
                'message': 'OK',
              }),
              200,
            );
          }

          return http.Response(jsonEncode({'message': 'Not found.'}), 404);
        });

        final apiClient = ApiClient(
          client: mockHttp,
          tokenStorage: tokenStorage,
        );
        final repo = ApiOperationsRepository(apiClient: apiClient);
        final controller = OperationsController(repo);

        // Volunteer A loads operations & detail
        await controller.loadOperations();
        expect(capturedAuthHeader, 'Bearer token-volunteer-a');
        expect(controller.operations.length, 1);
        expect(controller.operations.first['remaining_slots'], 2);

        await controller.loadDetail(7);
        expect(
          controller.selectedOperation?['safety_reminder_version'],
          '1.1',
        );

        // Stale reminder version returns 422 specific message
        final staleAttempt = await controller.signup(
          7,
          safetyAcknowledged: true,
          reminderVersion: '1.0',
        );
        expect(staleAttempt, false);
        expect(controller.lastStatusCode, 422);
        expect(controller.error, 'Safety reminder version is outdated.');

        // Volunteer A signs up with current version
        final joinedA = await controller.signup(
          7,
          safetyAcknowledged: true,
          reminderVersion: '1.1',
        );
        expect(joinedA, true);
        expect(capturedSignupBody, {
          'safety_acknowledged': true,
          'reminder_version': '1.1',
        });
        expect(controller.selectedOperation?['is_signed_up'], true);
        expect(controller.selectedOperation?['remaining_slots'], 1);
        expect(controller.myTasks.length, 1);

        // Duplicate signup returns 409 conflict message
        final duplicateA = await controller.signup(
          7,
          safetyAcknowledged: true,
          reminderVersion: '1.1',
        );
        expect(duplicateA, false);
        expect(controller.lastStatusCode, 409);
        expect(
          controller.error,
          'You have already signed up for this operation.',
        );

        // Switch to Volunteer B: reset controller + switch token
        controller.reset();
        await tokenStorage.saveToken('token-volunteer-b');

        await controller.loadOperations();
        await controller.loadMyTasks();
        expect(controller.operations.first['remaining_slots'], 1);
        expect(controller.operations.first['is_signed_up'], false);
        expect(controller.myTasks, isEmpty);

        // Volunteer B signs up -> operation becomes full (0 left)
        await controller.loadDetail(7);
        final joinedB = await controller.signup(7, safetyAcknowledged: true);
        expect(joinedB, true);
        expect(controller.selectedOperation?['is_full'], true);
        expect(controller.selectedOperation?['remaining_slots'], 0);
        expect(controller.myTasks.length, 1);

        // Volunteer B cancels -> 1 slot opens back up
        final cancelledB = await controller.cancel(7);
        expect(cancelledB, true);
        expect(controller.selectedOperation?['is_signed_up'], false);
        expect(controller.selectedOperation?['remaining_slots'], 1);
        expect(controller.myTasks, isEmpty);

        // Expired token clears storage and reports 401 cleanly
        await tokenStorage.saveToken('expired-token');
        await controller.loadOperations();
        expect(controller.lastStatusCode, 401);
        expect(controller.error, 'Your session expired. Please sign in again.');
        expect(await tokenStorage.readToken(), isNull);
      },
    );
  });
}
