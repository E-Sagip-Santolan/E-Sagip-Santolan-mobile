import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

bool _isRunningUnderFlutterTest() {
  if (kIsWeb) return false;
  try {
    return Platform.environment.containsKey('FLUTTER_TEST');
  } catch (_) {
    return false;
  }
}

/// Persistent key-value cache contract used for offline mode support.
abstract class LocalCacheStorage {
  Future<void> write(String key, String value);
  Future<String?> read(String key);
  Future<void> delete(String key);
}

/// Default persistent storage backed by [FlutterSecureStorage] with an
/// in-memory mirror. During `flutter test` runs, avoids platform-channel
/// MethodChannel calls so widget tests stay isolated and never stall on
/// unmocked plugins.
class SecureLocalCacheStorage implements LocalCacheStorage {
  final FlutterSecureStorage _storage;
  final Map<String, String> _memory = {};
  final bool _useMemoryOnly;

  SecureLocalCacheStorage({
    FlutterSecureStorage? storage,
    bool? useMemoryOnly,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _useMemoryOnly = useMemoryOnly ?? _isRunningUnderFlutterTest();

  @override
  Future<void> write(String key, String value) async {
    _memory[key] = value;
    if (_useMemoryOnly) return;
    try {
      await _storage
          .write(key: key, value: value)
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      // Best-effort persistence.
    }
  }

  @override
  Future<String?> read(String key) async {
    if (_memory.containsKey(key)) {
      return _memory[key];
    }
    if (_useMemoryOnly) return null;
    try {
      final value =
          await _storage.read(key: key).timeout(const Duration(seconds: 2));
      if (value != null) {
        _memory[key] = value;
      }
      return value;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> delete(String key) async {
    _memory.remove(key);
    if (_useMemoryOnly) return;
    try {
      await _storage.delete(key: key).timeout(const Duration(seconds: 2));
    } catch (_) {
      // Best-effort delete.
    }
  }
}

/// Centralized keys and JSON helpers for E-Sagip's offline caches.
class LocalCache {
  static const String userKey = 'cached_user_v1';
  static const String skillsKey = 'cached_skills_v1';
  static const String operationsKey = 'cached_operations_v1';
  static const String myTasksKey = 'cached_my_tasks_v1';
  static const String attendanceHistoryKey = 'cached_attendance_history_v1';
  static const String offlineAttendanceQueueKey = 'offline_attendance_queue_v1';
  static const String communityItemsKey = 'cached_community_items_v1';
  static const String evacuationCentersKey = 'cached_evacuation_centers_v1';
  static const String emergencyContactsKey = 'cached_emergency_contacts_v1';
  static const String preparednessTipsKey = 'cached_preparedness_tips_v1';

  final LocalCacheStorage _storage;

  LocalCache({LocalCacheStorage? storage})
      : _storage = storage ?? SecureLocalCacheStorage();

  Future<void> saveJson(String key, Object value) async {
    await _storage.write(key, jsonEncode(value));
  }

  Future<dynamic> readJson(String key) async {
    final raw = await _storage.read(key);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> delete(String key) => _storage.delete(key);

  /// Clears user-specific cached records on logout or account deactivation
  /// while preserving public skills and community safety data.
  Future<void> clearUserSessionCaches() async {
    await Future.wait([
      delete(userKey),
      delete(operationsKey),
      delete(myTasksKey),
      delete(attendanceHistoryKey),
      delete(offlineAttendanceQueueKey),
    ]);
  }
}

/// Formats a local [DateTime] as an ISO 8601 string with explicit UTC offset
/// (e.g. `2026-12-10T08:05:00+08:00`) as required by the Laravel API.
String formatIso8601WithOffset(DateTime dt) {
  final local = dt.toLocal();
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  final h = local.hour.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  final sec = local.second.toString().padLeft(2, '0');

  final offset = local.timeZoneOffset;
  final sign = offset.isNegative ? '-' : '+';
  final absMinutes = offset.inMinutes.abs();
  final offH = (absMinutes ~/ 60).toString().padLeft(2, '0');
  final offM = (absMinutes % 60).toString().padLeft(2, '0');

  return '$y-$m-${d}T$h:$min:$sec$sign$offH:$offM';
}
