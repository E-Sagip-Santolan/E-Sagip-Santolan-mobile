
import 'package:flutter_test/flutter_test.dart';
import 'package:esagip_mobile/main.dart';

void main() {
  testWidgets('E-Sagip app loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const ESagipApp());

    expect(find.text('E-Sagip'), findsOneWidget);
    expect(find.text('Welcome to E-Sagip!'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Operations'), findsOneWidget);
    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Community'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
