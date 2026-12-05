import 'package:esagip_mobile/data/auth_controller.dart';
import 'package:esagip_mobile/data/mock_auth_repository.dart';
import 'package:esagip_mobile/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('E-Sagip app loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthController(MockAuthRepository())..initialize(),
        child: const ESagipApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('WELCOME BACK'), findsOneWidget);
    expect(find.text('Log in to E-Sagip'), findsOneWidget);
    expect(find.text('Continue your volunteer journey.'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });
}
