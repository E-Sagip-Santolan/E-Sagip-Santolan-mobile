import 'package:flutter/foundation.dart';

import '../theme/app_colors.dart';
import 'local_cache.dart';

/// Persists user appearance & accessibility preferences:
/// - Dark Mode (`isDarkMode`)
/// - Readable Text Size (`textScale`), capped at 1.30x (senior-friendly max)
class SettingsController extends ChangeNotifier {
  static const String _darkModeKey = 'pref_dark_mode_v1';
  static const String _textScaleKey = 'pref_text_scale_v1';

  static const double scaleNormal = 1.0;
  static const double scaleLarge = 1.15;
  static const double scaleExtraLarge = 1.30;

  final LocalCache _cache;

  bool _isDarkMode = false;
  double _textScale = scaleNormal;
  bool _initialized = false;

  SettingsController({LocalCache? cache}) : _cache = cache ?? LocalCache();

  bool get isDarkMode => _isDarkMode;
  double get textScale => _textScale;
  bool get initialized => _initialized;

  String get textScaleLabel {
    if (_textScale >= 1.25) return 'Extra Large';
    if (_textScale >= 1.10) return 'Large';
    return 'Normal';
  }

  Future<void> initialize() async {
    try {
      final savedDark = await _cache.readJson(_darkModeKey);
      if (savedDark is bool) {
        _isDarkMode = savedDark;
        AppColors.isDark = _isDarkMode;
      }

      final savedScale = await _cache.readJson(_textScaleKey);
      if (savedScale is num) {
        _textScale = savedScale.toDouble().clamp(scaleNormal, scaleExtraLarge);
      }
    } catch (_) {
      // Fall back to defaults safely if storage is unavailable
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  Future<void> setDarkMode(bool enabled) async {
    if (_isDarkMode == enabled) return;
    _isDarkMode = enabled;
    AppColors.isDark = enabled;
    notifyListeners();
    try {
      await _cache.saveJson(_darkModeKey, enabled);
    } catch (_) {
      // Non-fatal persistence error
    }
  }

  Future<void> toggleDarkMode() => setDarkMode(!_isDarkMode);

  Future<void> setTextScale(double scale) async {
    final clamped = scale.clamp(scaleNormal, scaleExtraLarge);
    if ((_textScale - clamped).abs() < 0.001) return;
    _textScale = clamped;
    notifyListeners();
    try {
      await _cache.saveJson(_textScaleKey, clamped);
    } catch (_) {
      // Non-fatal persistence error
    }
  }
}
