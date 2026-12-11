import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/attendance_controller.dart';
import 'data/auth_controller.dart';
import 'data/community_controller.dart';
import 'data/guide_controller.dart';
import 'data/notifications_controller.dart';
import 'data/operations_controller.dart';
import 'data/repositories.dart';
import 'data/settings_controller.dart';
import 'screens/auth/auth_gate.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SettingsController()..initialize(),
        ),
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
        ChangeNotifierProvider(
          create: (_) => NotificationsController(),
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
    SettingsController? settings;
    try {
      settings = context.watch<SettingsController>();
    } on ProviderNotFoundException {
      settings = null;
    }

    final isDark = settings?.isDarkMode ?? false;
    final textScale = (settings?.textScale ?? SettingsController.scaleNormal)
        .clamp(SettingsController.scaleNormal, SettingsController.scaleExtraLarge);

    return MaterialApp(
      title: 'E-Sagip',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const AuthGate(),
    );
  }
}
