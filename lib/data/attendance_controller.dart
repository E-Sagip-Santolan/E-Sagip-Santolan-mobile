import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_exception.dart';
import 'attendance_repository.dart';
import 'local_cache.dart';

class OfflineAttendanceAction {
  final int operationId;
  final String action; // 'checkin' or 'checkout'
  final String? code;
  final String timestamp;
  final String? operationTitle;

  const OfflineAttendanceAction({
    required this.operationId,
    required this.action,
    required this.timestamp,
    this.code,
    this.operationTitle,
  });

  factory OfflineAttendanceAction.fromJson(Map<String, dynamic> json) {
    return OfflineAttendanceAction(
      operationId: int.parse(json['operation_id'].toString()),
      action: json['action'].toString(),
      code: json['code']?.toString(),
      timestamp: json['timestamp'].toString(),
      operationTitle: json['operation_title']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'operation_id': operationId,
        'action': action,
        if (code != null) 'code': code,
        'timestamp': timestamp,
        if (operationTitle != null) 'operation_title': operationTitle,
      };
}

class AttendanceController extends ChangeNotifier {
  final AttendanceRepository _repository;
  final LocalCache _cache;

  AttendanceController(
    this._repository, {
    LocalCache? cache,
  }) : _cache = cache ?? LocalCache();

  List<Map<String, dynamic>> records = [];
  double totalHours = 0.0;
  List<OfflineAttendanceAction> _offlineQueue = [];
  bool _queueLoaded = false;

  bool isLoading = false;
  bool isSubmitting = false;
  bool isSyncingQueue = false;
  bool isWakingServer = false;
  bool isUsingCachedData = false;
  bool lastActionQueuedOffline = false;
  String? error;
  String? syncNotice;
  int? lastStatusCode;

  List<OfflineAttendanceAction> get offlineQueue =>
      List.unmodifiable(_offlineQueue);
  int get pendingOfflineCount => _offlineQueue.length;

  bool hasPendingOfflineForOperation(int operationId) {
    return _offlineQueue.any((item) => item.operationId == operationId);
  }

  Map<String, dynamic>? recordForOperation(int operationId) {
    for (final record in records) {
      final rawId = record['operation_id'];
      final parsedId =
          rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      if (parsedId == operationId) {
        return record;
      }
    }
    return null;
  }

  static String statusLabel(Map<String, dynamic>? record) {
    if (record == null) return 'Not checked in';
    if (record['pending_sync'] == true) return 'Saved offline';
    return switch (record['status']?.toString()) {
      'pending' => 'Waiting for confirmation',
      'confirmed' => 'Confirmed',
      'rejected' => 'Rejected',
      'absent' => 'Absent',
      _ => 'Waiting for confirmation',
    };
  }

  bool _isConnectivityError(Object e) {
    if (e is ApiException) {
      return e.statusCode == null || e.statusCode! >= 500;
    }
    return e is! StateError;
  }

  String _formatError(Object e) {
    if (e is ApiException) {
      lastStatusCode = e.statusCode;

      if (e.fieldErrors.isNotEmpty) {
        final firstFieldMessages = e.fieldErrors.values.first;
        if (firstFieldMessages.isNotEmpty &&
            firstFieldMessages.first.trim().isNotEmpty) {
          return firstFieldMessages.first.trim();
        }
      }

      return switch (e.statusCode) {
        401 => 'Your session expired. Please sign in again.',
        403 => e.message.isNotEmpty
            ? e.message
            : 'Only approved active volunteers can record attendance.',
        404 => e.message.isNotEmpty
            ? e.message
            : 'Operation or attendance record not found.',
        409 => e.message.isNotEmpty
            ? e.message
            : 'Attendance action is not allowed right now.',
        422 => e.message.isNotEmpty
            ? e.message
            : 'Please check the code and try again.',
        429 => 'Too many attempts. Please wait a moment and try again.',
        _ => e.message,
      };
    }

    lastStatusCode = null;
    if (e is StateError) {
      return e.message;
    }
    return e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
  }

  Future<void> _ensureQueueLoaded() async {
    if (_queueLoaded) return;
    _queueLoaded = true;
    final raw = await _cache.readJson(LocalCache.offlineAttendanceQueueKey);
    if (raw is List) {
      _offlineQueue = raw
          .whereType<Map>()
          .map(
            (e) => OfflineAttendanceAction.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
    }
  }

  Future<void> _persistQueue() async {
    await _cache.saveJson(
      LocalCache.offlineAttendanceQueueKey,
      _offlineQueue.map((e) => e.toJson()).toList(),
    );
  }

  Future<void> _saveHistoryCache() async {
    await _cache.saveJson(LocalCache.attendanceHistoryKey, {
      'records': records,
      'total_hours': totalHours,
    });
  }

  Future<bool> _loadHistoryFromCache() async {
    final raw = await _cache.readJson(LocalCache.attendanceHistoryKey);
    if (raw is! Map) return false;
    final rawRecords = raw['records'];
    records = rawRecords is List
        ? rawRecords
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : [];
    final rawTotal = raw['total_hours'];
    totalHours = rawTotal is num
        ? rawTotal.toDouble()
        : double.tryParse(rawTotal?.toString() ?? '') ?? 0.0;
    _applyOfflineQueueOverlay();
    return true;
  }

  void _applyOfflineQueueOverlay() {
    for (final item in _offlineQueue) {
      if (item.action == 'checkin') {
        _upsertLocalRecord({
          'operation_id': item.operationId,
          if (item.operationTitle != null)
            'operation_title': item.operationTitle,
          'checkin_at': item.timestamp,
          'status': 'pending',
          'source': 'app',
          'hours': 0.0,
          'recorded_offline': true,
          'client_recorded_at': item.timestamp,
          'pending_sync': true,
        });
      } else if (item.action == 'checkout') {
        _upsertLocalRecord({
          'operation_id': item.operationId,
          if (item.operationTitle != null)
            'operation_title': item.operationTitle,
          'checkout_at': item.timestamp,
          'status': 'pending',
          'recorded_offline': true,
          'client_checkout_at': item.timestamp,
          'pending_sync': true,
        });
      }
    }
  }

  void _upsertLocalRecord(Map<String, dynamic> updated) {
    final opId = updated['operation_id'];
    final index = records.indexWhere((r) => r['operation_id'] == opId);
    if (index == -1) {
      records = [updated, ...records];
    } else {
      final merged = {
        ...records[index],
        ...updated,
      };
      records = [
        ...records.sublist(0, index),
        merged,
        ...records.sublist(index + 1),
      ];
    }
  }

  Future<void> loadHistory() async {
    await _ensureQueueLoaded();
    isLoading = true;
    isWakingServer = false;
    error = null;
    lastStatusCode = null;
    notifyListeners();

    final wakeTimer = Timer(const Duration(seconds: 4), () {
      if (isLoading) {
        isWakingServer = true;
        notifyListeners();
      }
    });

    try {
      final result = await _repository.history();
      final rawRecords = result['records'];
      records = rawRecords is List
          ? rawRecords
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : [];
      totalHours = (result['total_hours'] as num?)?.toDouble() ?? 0.0;
      isUsingCachedData = false;
      _applyOfflineQueueOverlay();
      await _saveHistoryCache();
    } catch (e) {
      if (_isConnectivityError(e)) {
        final loaded = await _loadHistoryFromCache();
        if (loaded || _offlineQueue.isNotEmpty) {
          isUsingCachedData = true;
          error = null;
        } else {
          error = _formatError(e);
        }
      } else {
        error = _formatError(e);
      }
    } finally {
      wakeTimer.cancel();
      isLoading = false;
      isWakingServer = false;
      notifyListeners();
    }
  }

  /// Immediately loads cached attendance records & queued offline actions when
  /// the volunteer taps "Continue Offline" during a slow server wake-up.
  Future<void> useCachedDataOffline() async {
    await _ensureQueueLoaded();
    await _loadHistoryFromCache();
    isUsingCachedData = true;
    isLoading = false;
    isWakingServer = false;
    error = null;
    notifyListeners();
  }

  Future<bool> checkIn(
    int operationId,
    String code, {
    String? operationTitle,
  }) async {
    await _ensureQueueLoaded();
    isSubmitting = true;
    lastActionQueuedOffline = false;
    error = null;
    syncNotice = null;
    lastStatusCode = null;
    notifyListeners();

    final trimmedCode = code.trim();
    if (trimmedCode.length != 6 || !RegExp(r'^\d{6}$').hasMatch(trimmedCode)) {
      error = 'Please enter a valid 6-digit code.';
      lastStatusCode = 422;
      isSubmitting = false;
      notifyListeners();
      return false;
    }

    try {
      final record = await _repository.checkIn(operationId, trimmedCode);
      _upsertLocalRecord({...record, 'pending_sync': false});
      isSubmitting = false;
      notifyListeners();
      // Refresh full history in background so operation_title/hours stay in sync
      await loadHistory();
      return true;
    } catch (e) {
      if (_isConnectivityError(e)) {
        final nowIso = formatIso8601WithOffset(DateTime.now());
        final alreadyQueued = _offlineQueue.any(
          (q) => q.operationId == operationId && q.action == 'checkin',
        );
        if (!alreadyQueued) {
          _offlineQueue = [
            ..._offlineQueue,
            OfflineAttendanceAction(
              operationId: operationId,
              action: 'checkin',
              code: trimmedCode,
              timestamp: nowIso,
              operationTitle: operationTitle,
            ),
          ];
          await _persistQueue();
        }
        _applyOfflineQueueOverlay();
        await _saveHistoryCache();
        lastActionQueuedOffline = true;
        isUsingCachedData = true;
        error = null;
        isSubmitting = false;
        notifyListeners();
        return true;
      }

      error = _formatError(e);
      isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> checkOut(
    int operationId, {
    String? operationTitle,
  }) async {
    await _ensureQueueLoaded();
    isSubmitting = true;
    lastActionQueuedOffline = false;
    error = null;
    syncNotice = null;
    lastStatusCode = null;
    notifyListeners();

    try {
      // If check-in is still queued offline, queue check-out behind it so FIFO
      // sync sends check-in first and then check-out once back online.
      final hasPendingCheckin = _offlineQueue.any(
        (q) => q.operationId == operationId && q.action == 'checkin',
      );
      if (hasPendingCheckin) {
        final nowIso = formatIso8601WithOffset(DateTime.now());
        final alreadyQueued = _offlineQueue.any(
          (q) => q.operationId == operationId && q.action == 'checkout',
        );
        if (!alreadyQueued) {
          _offlineQueue = [
            ..._offlineQueue,
            OfflineAttendanceAction(
              operationId: operationId,
              action: 'checkout',
              timestamp: nowIso,
              operationTitle: operationTitle,
            ),
          ];
          await _persistQueue();
        }
        _applyOfflineQueueOverlay();
        await _saveHistoryCache();
        lastActionQueuedOffline = true;
        isUsingCachedData = true;
        isSubmitting = false;
        notifyListeners();
        return true;
      }

      final record = await _repository.checkOut(operationId);
      _upsertLocalRecord({...record, 'pending_sync': false});
      isSubmitting = false;
      notifyListeners();
      await loadHistory();
      return true;
    } catch (e) {
      if (_isConnectivityError(e)) {
        final nowIso = formatIso8601WithOffset(DateTime.now());
        final alreadyQueued = _offlineQueue.any(
          (q) => q.operationId == operationId && q.action == 'checkout',
        );
        if (!alreadyQueued) {
          _offlineQueue = [
            ..._offlineQueue,
            OfflineAttendanceAction(
              operationId: operationId,
              action: 'checkout',
              timestamp: nowIso,
              operationTitle: operationTitle,
            ),
          ];
          await _persistQueue();
        }
        _applyOfflineQueueOverlay();
        await _saveHistoryCache();
        lastActionQueuedOffline = true;
        isUsingCachedData = true;
        error = null;
        isSubmitting = false;
        notifyListeners();
        return true;
      }

      error = _formatError(e);
      isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  /// Replays queued offline check-ins and check-outs in FIFO order using the
  /// v1.2 idempotent offline sync fields (`recorded_offline`,
  /// `client_recorded_at`, `client_checkout_at`).
  ///
  /// Returns the number of queued actions successfully synced.
  Future<int> syncOfflineQueue() async {
    await _ensureQueueLoaded();
    if (_offlineQueue.isEmpty || isSyncingQueue) return 0;

    isSyncingQueue = true;
    syncNotice = null;
    notifyListeners();

    var syncedCount = 0;
    final remaining = <OfflineAttendanceAction>[];
    var stoppedDueToNetwork = false;

    for (var i = 0; i < _offlineQueue.length; i++) {
      final item = _offlineQueue[i];
      if (stoppedDueToNetwork) {
        remaining.add(item);
        continue;
      }

      try {
        if (item.action == 'checkin') {
          final record = await _repository.checkIn(
            item.operationId,
            item.code ?? '',
            recordedOffline: true,
            clientRecordedAt: item.timestamp,
          );
          _upsertLocalRecord({...record, 'pending_sync': false});
          syncedCount++;
        } else if (item.action == 'checkout') {
          final record = await _repository.checkOut(
            item.operationId,
            recordedOffline: true,
            clientCheckoutAt: item.timestamp,
          );
          _upsertLocalRecord({...record, 'pending_sync': false});
          syncedCount++;
        }
      } catch (e) {
        if (_isConnectivityError(e)) {
          // Still offline — keep this item and all following items queued.
          stoppedDueToNetwork = true;
          remaining.add(item);
        } else {
          // Permanent validation/conflict rejection (e.g. wrong code or expired
          // 30-day window) -> drop so queue doesn't deadlock, and report notice.
          syncNotice = _formatError(e);
        }
      }
    }

    _offlineQueue = remaining;
    await _persistQueue();
    isSyncingQueue = false;
    notifyListeners();

    if (syncedCount > 0) {
      await loadHistory();
    }

    return syncedCount;
  }

  void clearError() {
    error = null;
    syncNotice = null;
    lastStatusCode = null;
    notifyListeners();
  }

  void reset() {
    records = [];
    totalHours = 0.0;
    _offlineQueue = [];
    _queueLoaded = false;
    isLoading = false;
    isSubmitting = false;
    isSyncingQueue = false;
    isWakingServer = false;
    isUsingCachedData = false;
    lastActionQueuedOffline = false;
    error = null;
    syncNotice = null;
    lastStatusCode = null;
    notifyListeners();
  }
}
