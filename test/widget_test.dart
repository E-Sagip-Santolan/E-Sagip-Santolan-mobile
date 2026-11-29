
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:esagip_mobile/main.dart';
import 'package:esagip_mobile/data/auth_controller.dart';
import 'package:esagip_mobile/data/mock_auth_repository.dart';

void main() {
  testWidgets('E-Sagip app loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthController(MockAuthRepository())..initialize(),
        child: const ESagipApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome Back!'), findsOneWidget);
expect(find.text('Sign in to continue with E-Sagip.'), findsOneWidget);
expect(find.text('Email Address'), findsOneWidget);
expect(find.text('Password'), findsOneWidget);
expect(find.text('Register'), findsOneWidget);
  });
}
