import 'dart:convert';

import 'package:esagip_mobile/data/api_client.dart';
import 'package:esagip_mobile/data/api_guide_repository.dart';
import 'package:esagip_mobile/data/guide_controller.dart';
import 'package:esagip_mobile/data/guide_repository.dart';
import 'package:esagip_mobile/data/mock_guide_repository.dart';
import 'package:esagip_mobile/data/token_storage.dart';
import 'package:esagip_mobile/screens/auth/privacy_consent_screen.dart';
import 'package:esagip_mobile/screens/community/community_widgets.dart';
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

class _FailingGuideRepository implements GuideRepository {
  @override
  Future<Map<String, dynamic>> ask(String question) async {
    throw StateError('No internet connection. Please try again.');
  }
}

void main() {
  tearDown(() {
    debugCommunityPhoneLauncher = null;
  });

  group('Phase 7 Task 1 — Mock Guide Chat & Privacy Disclosure', () {
    testWidgets(
      'shows fixed privacy note, suggested questions, flood sources, urgent sunog contacts, fallback, 200-char limit, and 911 dialer',
      (tester) async {
        final launchedUris = <Uri>[];
        debugCommunityPhoneLauncher = (uri) async {
          launchedUris.add(uri);
          return true;
        };

        final controller = GuideController(MockGuideRepository());

        await tester.pumpWidget(
          ChangeNotifierProvider<GuideController>.value(
            value: controller,
            child: const MaterialApp(
              key: ValueKey('guide_screen_mock_app'),
              home: GuideScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Fixed safety & Gemini privacy note + 911 button visible
        expect(find.text(kGuidePrivacyAndSafetyNote), findsOneWidget);
        expect(find.text('911'), findsOneWidget);
        expect(find.text('SUGGESTED QUESTIONS'), findsOneWidget);

        // Tap 911 emergency button -> opens tel:911
        await tester.tap(find.text('911'));
        await tester.pumpAndSettle();
        expect(launchedUris, contains(Uri(scheme: 'tel', path: '911')));

        // 1) Ask flood question via suggested card -> answer with 2 sources ("Based on:")
        await tester.tap(find.text('What do I do in a flood?'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Based on: Move Early When River Warning Turns Orange'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Pack a 72-Hour Family Emergency Go-Bag'),
          findsOneWidget,
        );
        // Suggested questions remain available after the 1st response
        expect(find.text('SUGGESTED QUESTIONS'), findsOneWidget);

        // 2) Ask urgent "sunog" question -> urgent badge, keyword label, and Call button
        await tester.enterText(find.byType(TextField), 'May sunog dito!');
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.send_rounded));
        await tester.pumpAndSettle();

        expect(find.text('URGENT · EMERGENCY'), findsOneWidget);
        expect(find.text('Keyword match'), findsOneWidget);
        expect(find.text('BFP Pasig Fire Station'), findsOneWidget);

        // Tap first Call button on contact card -> launches tel: URI
        await tester.ensureVisible(find.text('Call').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Call').first);
        await tester.pumpAndSettle();
        expect(launchedUris.length, greaterThanOrEqualTo(2));

        // Suggested questions remain visible after the 2nd response
        expect(find.text('SUGGESTED QUESTIONS'), findsOneWidget);

        // 3) Ask unrelated question -> fallback answer with contacts
        await tester.enterText(
          find.byType(TextField),
          'What is the weather on Mars?',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.send_rounded));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('could not find a direct match'),
          findsOneWidget,
        );
        expect(find.text('Santolan BDRRMC Hotline'), findsWidgets);

        // 4) Enforce 200-character input limit
        final overLimit = 'a' * 250;
        await tester.enterText(find.byType(TextField), overLimit);
        await tester.pumpAndSettle();
        expect(find.text('200/200'), findsOneWidget);
      },
    );

    testWidgets('shows fixed Gemini privacy disclosure on PrivacyConsentScreen',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          key: ValueKey('consent_gemini_app'),
          home: PrivacyConsentScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text(kGuidePrivacyAndSafetyNote),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(kGuidePrivacyAndSafetyNote), findsOneWidget);
    });

    testWidgets(
      'BUG-011: PrivacyConsentScreen(viewOnly: true) shows view-only privacy page without registration consent controls',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('privacy_view_only_app'),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const PrivacyConsentScreen(viewOnly: true),
                        ),
                      );
                    },
                    child: const Text('Open Privacy'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Privacy'));
        await tester.pumpAndSettle();

        // View-only headings & back button present
        expect(find.text('Privacy & Security'), findsOneWidget);
        expect(find.text('Back to profile'), findsWidgets);

        // Registration-only copy & consent controls absent
        expect(find.text('Before you register'), findsNothing);
        expect(find.text('Back to login'), findsNothing);
        expect(find.text('Accept & Continue'), findsNothing);
        expect(find.text('Decline and return to login'), findsNothing);
        expect(find.byType(Checkbox), findsNothing);

        // Gemini privacy disclosure, v1.1 notices, and consent-on-file badge remain visible
        await tester.scrollUntilVisible(
          find.text(kGuidePrivacyAndSafetyNote),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(kGuidePrivacyAndSafetyNote), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Consent on file · Policy v1.1'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Account lifecycle & 60-day recovery'), findsOneWidget);
        expect(find.text('Offline local storage'), findsOneWidget);
        expect(find.text('Consent on file · Policy v1.1'), findsOneWidget);

        // Tapping bottom Back to profile button pops cleanly back to the previous screen
        await tester.ensureVisible(find.text('Back to profile').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Back to profile').last);
        await tester.pumpAndSettle();
        expect(find.text('Open Privacy'), findsOneWidget);
      },
    );

    testWidgets('shows error state with Retry on GuideScreen when request fails',
        (tester) async {
      final controller = GuideController(_FailingGuideRepository());
      await tester.pumpWidget(
        ChangeNotifierProvider<GuideController>.value(
          value: controller,
          child: const MaterialApp(
            key: ValueKey('guide_error_app'),
            home: GuideScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Flood help');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Unable to get an answer'), findsOneWidget);
      expect(find.text('No internet connection. Please try again.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('Phase 7 Task 2 — Live ApiGuideRepository', () {
    test(
      'calls POST /api/guide/ask with Bearer token, parses response, and handles 429 & 500 cleanly',
      () async {
        final tokenStorage = _MemoryTokenStorage('guide-volunteer-token');
        int requestCount = 0;
        String? capturedPath;
        String? capturedAuth;
        Map<String, dynamic>? capturedBody;

        final mockHttp = MockClient((request) async {
          requestCount++;
          capturedPath = request.url.path;
          capturedAuth = request.headers['Authorization'];
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;

          if (capturedBody?['question'] == 'trigger-500') {
            return http.Response(
              jsonEncode({'message': 'Server error.'}),
              500,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          if (requestCount >= 3 && capturedBody?['question'] == 'trigger-429') {
            return http.Response(
              jsonEncode({
                'message': 'You have reached the question limit. Please try again in a minute.',
              }),
              429,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          return http.Response(
            jsonEncode({
              'data': {
                'answer': 'Move to Santolan Elementary School during rising floodwaters.',
                'urgent': false,
                'source': 'gemini',
                'sources': [
                  'Flood Evacuation Protocol',
                  {'title': 'Santolan Evacuation Centers'},
                ],
                'contacts': [
                  {
                    'name': 'Santolan BDRRMC',
                    'phone_number': '(02) 8645-1098',
                    'category': 'BDRRMC',
                  },
                ],
              },
              'message': 'OK',
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });

        final client = ApiClient(client: mockHttp, tokenStorage: tokenStorage);
        final controller = GuideController(ApiGuideRepository(apiClient: client));

        // 1) Standard question
        await controller.ask('What do I do in a flood?');
        expect(capturedPath, endsWith('/guide/ask'));
        expect(capturedAuth, 'Bearer guide-volunteer-token');
        expect(capturedBody, {'question': 'What do I do in a flood?'});
        expect(controller.messages.length, 2);
        final reply = controller.messages.last;
        expect(reply.isUser, false);
        expect(reply.isError, false);
        expect(reply.sources, [
          'Flood Evacuation Protocol',
          'Santolan Evacuation Centers',
        ]);
        expect(reply.contacts.length, 1);

        // 2) Server 500 -> friendly error
        await controller.ask('trigger-500');
        expect(controller.lastStatusCode, 500);
        expect(
          controller.error,
          'The Guide service is temporarily unavailable. Please try again in a moment.',
        );

        // 3) 429 Rate Limit -> exact server message
        await controller.ask('trigger-429');
        expect(controller.lastStatusCode, 429);
        expect(
          controller.error,
          'You have reached the question limit. Please try again in a minute.',
        );
      },
    );
  });
}
