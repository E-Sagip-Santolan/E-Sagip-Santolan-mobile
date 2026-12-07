import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/attendance_controller.dart';
import 'data/auth_controller.dart';
import 'data/community_controller.dart';
import 'data/guide_controller.dart';
import 'data/operations_controller.dart';
import 'data/repositories.dart';
import 'screens/auth/auth_gate.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthController(
            authRepository,
            googleAuthService: googleAuthService,
          )..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => OperationsController(operationsRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => AttendanceController(attendanceRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => CommunityController(communityRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => GuideController(guideRepository),
        ),
      ],
      child: const ESagipApp(),
    ),
  );
}

class ESagipApp extends StatelessWidget {
  const ESagipApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'E-Sagip',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthGate(),
    );
  }
}
