import 'package:material_ui/material_ui.dart';

class AppColors {
  /// Synchronized by [SettingsController] whenever dark mode is toggled.
  static bool isDark = false;

  static const Color primaryBlue = Color(0xFF3B82F6);
  static const Color secondaryLightBlue = Color(0xFF93C5FD);
  static const Color accentOrange = Color(0xFFFB923C);

  static Color get background =>
      isDark ? const Color(0xFF0B1220) : const Color(0xFFF8FAFC);

  static Color get surface =>
      isDark ? const Color(0xFF131C2E) : const Color(0xFFFFFFFF);

  static Color get elevatedSurface =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);

  static Color get primaryText =>
      isDark ? const Color(0xFFF1F5F9) : const Color(0xFF1E293B);

  static Color get darkHeading =>
      isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);

  static Color get secondaryText =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

  static Color get border =>
      isDark ? const Color(0xFF263248) : const Color(0xFFE2E8F0);

  static Color get softBlueBg =>
      isDark ? const Color(0xFF172554) : const Color(0xFFEFF6FF);

  static Color get softBlueBorder =>
      isDark ? const Color(0xFF1E3A8A) : const Color(0xFFBFDBFE);

  static Color get softBlueFg =>
      isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);

  static Color get softAmberBg =>
      isDark ? const Color(0xFF2A1F0D) : const Color(0xFFFFFBEB);

  static Color get softAmberBorder =>
      isDark ? const Color(0xFF78350F) : const Color(0xFFFDE68A);

  static Color get softAmberText =>
      isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E);

  static Color get softGreenBg =>
      isDark ? const Color(0xFF0D2818) : const Color(0xFFECFDF5);

  static Color get softGreenBorder =>
      isDark ? const Color(0xFF166534) : const Color(0xFF86EFAC);

  static Color get softGreenText =>
      isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);

  static Color get softRedBg =>
      isDark ? const Color(0xFF2D1215) : const Color(0xFFFEF2F2);

  static Color get softRedBorder =>
      isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA);

  static Color get softRedText =>
      isDark ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626);

  static Color get softOrangeBg =>
      isDark ? const Color(0xFF2A190D) : const Color(0xFFFFEDD5);

  static Color get softOrangeText =>
      isDark ? const Color(0xFFFDBA74) : const Color(0xFFC2410C);

  static Color get disabledBg =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);

  static Color get disabledFg =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

  static const Color success = Color(0xFF15803D);
  static const Color warning = Color(0xFFB45309);
  static const Color error = Color(0xFFDC2626);
}
