import 'dart:convert';

import 'package:esagip_mobile/data/api_client.dart';
import 'package:esagip_mobile/data/api_community_repository.dart';
import 'package:esagip_mobile/data/community_controller.dart';
import 'package:esagip_mobile/data/community_repository.dart';
import 'package:esagip_mobile/data/guide_controller.dart';
import 'package:esagip_mobile/data/mock_community_repository.dart';
import 'package:esagip_mobile/data/mock_guide_repository.dart';
import 'package:esagip_mobile/data/token_storage.dart';
import 'package:esagip_mobile/screens/community/community_screen.dart';
import 'package:esagip_mobile/screens/community/community_widgets.dart';
import 'package:esagip_mobile/screens/community/emergency_directory_screen.dart';
import 'package:esagip_mobile/screens/community/evacuation_centers_screen.dart';
import 'package:esagip_mobile/screens/community/preparedness_tips_screen.dart';
import 'package:esagip_mobile/screens/guide/guide_screen.dart';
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

class _EmptyCommunityRepository implements CommunityRepository {
  @override
  Future<List<Map<String, dynamic>>> items({String? type}) async => [];

  @override
  Future<List<Map<String, dynamic>>> evacuationCenters() async => [];

  @override
  Future<List<Map<String, dynamic>>> emergencyContacts() async => [];

  @override
  Future<List<Map<String, dynamic>>> tips() async => [];
}

class _ErrorCommunityRepository implements CommunityRepository {
  @override
  Future<List<Map<String, dynamic>>> items({String? type}) async =>
      throw StateError('Unable to load community updates.');

  @override
  Future<List<Map<String, dynamic>>> evacuationCenters() async =>
      throw StateError('Unable to load evacuation centers.');

  @override
  Future<List<Map<String, dynamic>>> emergencyContacts() async =>
      throw StateError('Unable to load emergency directory.');

  @override
  Future<List<Map<String, dynamic>>> tips() async =>
      throw StateError('Unable to load preparedness tips.');
}

class _SortingCommunityRepository implements CommunityRepository {
  @override
  Future<List<Map<String, dynamic>>> items({String? type}) async => [
        {
          'id': 10,
          'type': 'announcement',
          'title': 'Older Announcement',
          'body': 'Published earlier.',
          'status': 'published',
          'published_at': '2026-12-01T08:00:00+08:00',
        },
        {
          'id': 11,
          'type': 'announcement',
          'title': 'Archived Announcement',
          'body': 'Should be hidden.',
          'status': 'archived',
          'published_at': '2026-12-01T12:00:00+08:00',
        },
        {
          'id': 12,
          'type': 'announcement',
          'title': 'Newest Announcement',
          'body': 'Published most recently.',
          'status': 'published',
          'published_at': '2026-12-01T11:00:00+08:00',
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> evacuationCenters() async => [];

  @override
  Future<List<Map<String, dynamic>>> emergencyContacts() async => [];

  @override
  Future<List<Map<String, dynamic>>> tips() async => [];
}

void main() {
  tearDown(() {
    debugCommunityPhoneLauncher = null;
  });

  group('Phase 5 Task 1 — Mock Community Data & Controller', () {
    test('loads alerts, announcements, advisories, centers, contacts, and tips',
        () async {
      final controller = CommunityController(MockCommunityRepository());
      await controller.loadAll();

      expect(controller.emergencyAlerts, isNotEmpty);
      expect(controller.announcements, isNotEmpty);
      expect(controller.advisories, isNotEmpty);
      expect(controller.evacuationCenters.length, 3);
      expect(controller.emergencyContacts.length, 6);
      expect(controller.tips.length, 4);
      expect(controller.error, isNull);
    });

    test('filters out archived items and sorts published items newest first',
        () async {
      final controller = CommunityController(_SortingCommunityRepository());
      await controller.loadItems();

      expect(controller.announcements.length, 2);
      expect(controller.announcements.first['title'], 'Newest Announcement');
      expect(controller.announcements.last['title'], 'Older Announcement');
    });
  });

  group('Phase 5 Task 1 — Community Screens & Phone Dialer', () {
    testWidgets(
      'shows sections, red alert badge, 911 button, and navigates to all sub-screens',
      (tester) async {
        final launchedUris = <Uri>[];
        debugCommunityPhoneLauncher = (uri) async {
          launchedUris.add(uri);
          return true;
        };

        final controller = CommunityController(MockCommunityRepository());
        final guideController = GuideController(MockGuideRepository());

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<CommunityController>.value(
                value: controller,
              ),
              ChangeNotifierProvider<GuideController>.value(
                value: guideController,
              ),
            ],
            child: const MaterialApp(
              key: ValueKey('community_hub_app'),
              home: CommunityScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Always-visible 911 button & red Emergency Alert badge
        expect(find.text('911'), findsOneWidget);
        expect(find.text('EMERGENCY ALERT'), findsOneWidget);
        expect(
          find.text('Orange Rainfall Warning — Marikina River Level Rising'),
          findsOneWidget,
        );
        expect(find.text('ANNOUNCEMENTS'), findsOneWidget);

        // Scroll down to verify Advisories section renders below the fold
        await tester.scrollUntilVisible(
          find.text('ADVISORIES'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('ADVISORIES'), findsOneWidget);

        // Scroll back up to section cards
        await tester.scrollUntilVisible(
          find.text('Emergency Directory'),
          -250,
          scrollable: find.byType(Scrollable).first,
        );

        // Tap 911 button -> opens tel:911
        await tester.tap(find.text('911'));
        await tester.pumpAndSettle();
        expect(launchedUris, contains(Uri(scheme: 'tel', path: '911')));

        // Navigate to Emergency Directory and tap Call button
        await tester.tap(find.text('Emergency Directory'));
        await tester.pumpAndSettle();
        expect(find.text('Santolan BDRRMC Hotline'), findsOneWidget);
        expect(find.text('VERIFIED RESPONSE AGENCIES'), findsOneWidget);

        await tester.tap(find.text('Call (02) 8645-1098 Now'));
        await tester.pumpAndSettle();
        expect(launchedUris, contains(Uri(scheme: 'tel', path: '0286451098')));

        // Go back to Community Hub
        await tester.tap(find.text('Back to Community'));
        await tester.pumpAndSettle();

        // Navigate to Evacuation Centers
        await tester.tap(find.text('Evacuation Centers'));
        await tester.pumpAndSettle();
        expect(find.text('Santolan Elementary School'), findsOneWidget);
        expect(find.text('Santolan Covered Court'), findsOneWidget);

        // Go back and open Disaster Guide -> opens Phase 7 GuideScreen
        await tester.tap(find.text('Back to Community'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Disaster Guide'));
        await tester.pumpAndSettle();
        expect(find.text('E-Sagip Guide'), findsOneWidget);
        expect(find.text('What do I do in a flood?'), findsOneWidget);
      },
    );

    testWidgets('renders empty and error states cleanly with retry',
        (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<CommunityController>.value(
          value: CommunityController(_ErrorCommunityRepository()),
          child: const MaterialApp(
            key: ValueKey('community_error_app'),
            home: CommunityScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unable to load community updates.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider<CommunityController>.value(
          value: CommunityController(_EmptyCommunityRepository()),
          child: const MaterialApp(
            key: ValueKey('centers_empty_app'),
            home: EvacuationCentersScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No evacuation centers listed'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider<CommunityController>.value(
          value: CommunityController(_EmptyCommunityRepository()),
          child: const MaterialApp(
            key: ValueKey('directory_empty_app'),
            home: EmergencyDirectoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No emergency contacts available'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider<CommunityController>.value(
          value: CommunityController(_EmptyCommunityRepository()),
          child: const MaterialApp(
            key: ValueKey('tips_empty_app'),
            home: PreparednessTipsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No preparedness tips yet'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider<GuideController>.value(
          value: GuideController(MockGuideRepository()),
          child: const MaterialApp(
            key: ValueKey('guide_entry_app'),
            home: GuideScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('E-Sagip Guide'), findsOneWidget);
    });
  });

  group('Phase 5 Task 2 — Live ApiCommunityRepository', () {
    test(
      'connects community, evacuation-centers, emergency-contacts, preparedness-tips and reflects publish/archive refresh',
      () async {
        final tokenStorage = _MemoryTokenStorage('live-volunteer-token');
        bool alertArchived = false;
        final requestedUris = <Uri>[];
        String? lastAuth;

        final mockHttp = MockClient((request) async {
          requestedUris.add(request.url);
          lastAuth = request.headers['Authorization'];

          if (lastAuth == 'Bearer expired-token') {
            return http.Response(
              jsonEncode({'message': 'Unauthenticated.'}),
              401,
            );
          }

          if (request.method == 'GET' &&
              request.url.path.endsWith('/community')) {
            final typeFilter = request.url.queryParameters['type'];
            final allPublished = [
              if (!alertArchived)
                {
                  'id': 9,
                  'type': 'emergency_alert',
                  'title': 'Red Flood Alert — Marikina River',
                  'body': 'Evacuate immediately to Santolan Elementary School.',
                  'status': 'published',
                  'published_by': 2,
                  'published_at': '2026-12-01T10:00:00+08:00',
                  'created_at': '2026-12-01T09:55:00+08:00',
                  'updated_at': '2026-12-01T10:00:00+08:00',
                },
              {
                'id': 4,
                'type': 'announcement',
                'title': 'Community clean-up',
                'body': 'Join the community clean-up this Saturday.',
                'status': 'published',
                'published_by': 2,
                'published_at': '2026-11-30T08:00:00+08:00',
                'created_at': '2026-11-29T10:00:00+08:00',
                'updated_at': '2026-11-30T08:00:00+08:00',
              },
            ];
            final filtered = typeFilter == null
                ? allPublished
                : allPublished
                    .where((item) => item['type'] == typeFilter)
                    .toList();
            return http.Response(
              jsonEncode({'data': filtered, 'message': 'OK'}),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          if (request.method == 'GET' &&
              request.url.path.endsWith('/evacuation-centers')) {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': 1,
                    'name': 'Santolan Elementary School',
                    'address': 'F. Mariano Ave., Santolan',
                    'notes': 'Open for flood evacuees.',
                    'updated_at': '2026-12-01T08:00:00+08:00',
                  },
                ],
                'message': 'OK',
              }),
              200,
            );
          }

          if (request.method == 'GET' &&
              request.url.path.endsWith('/emergency-contacts')) {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': 1,
                    'name': 'Santolan BDRRMC',
                    'phone_number': '(02) 8645-1098',
                    'category': 'BDRRMC',
                    'updated_at': '2026-12-01T08:00:00+08:00',
                  },
                ],
                'message': 'OK',
              }),
              200,
            );
          }

          if (request.method == 'GET' &&
              request.url.path.endsWith('/preparedness-tips')) {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': 1,
                    'title': 'Prepare a Go-Bag',
                    'body': 'Keep water, food, flashlight, and IDs ready.',
                    'source': 'Santolan BDRRMC',
                    'updated_at': '2026-12-01T08:00:00+08:00',
                  },
                ],
                'message': 'OK',
              }),
              200,
            );
          }

          return http.Response(jsonEncode({'message': 'Not found.'}), 404);
        });

        final client = ApiClient(client: mockHttp, tokenStorage: tokenStorage);
        final repo = ApiCommunityRepository(apiClient: client);
        final controller = CommunityController(repo);

        // Initial loadAll fetches all 4 live endpoints with Bearer token
        await controller.loadAll();
        expect(lastAuth, 'Bearer live-volunteer-token');
        expect(controller.emergencyAlerts.length, 1);
        expect(
          controller.emergencyAlerts.first['title'],
          'Red Flood Alert — Marikina River',
        );
        expect(controller.announcements.length, 1);
        expect(controller.evacuationCenters.length, 1);
        expect(controller.emergencyContacts.length, 1);
        expect(controller.tips.length, 1);

        // Optional ?type= filter reaches GET /api/community?type=emergency_alert
        final onlyAlerts = await repo.items(type: 'emergency_alert');
        expect(onlyAlerts.length, 1);
        expect(
          requestedUris.any(
            (u) =>
                u.path.endsWith('/community') &&
                u.queryParameters['type'] == 'emergency_alert',
          ),
          true,
        );

        // Admin archives the alert -> pull-to-refresh removes it from feed
        alertArchived = true;
        await controller.loadItems();
        expect(controller.emergencyAlerts, isEmpty);
        expect(controller.announcements.length, 1);

        // Expired token reports 401 and clears storage
        await tokenStorage.saveToken('expired-token');
        await controller.loadItems();
        expect(controller.lastStatusCode, 401);
        expect(
          controller.itemsError,
          'Your session expired. Please sign in again.',
        );
        expect(await tokenStorage.readToken(), isNull);
      },
    );
  });
}
