import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_exception.dart';
import 'attendance_repository.dart';

class AttendanceController extends ChangeNotifier {
  final AttendanceRepository _repository;

  AttendanceController(this._repository);

  List<Map<String, dynamic>> records = [];
  double totalHours = 0.0;

  bool isLoading = false;
  bool isSubmitting = false;
  bool isWakingServer = false;
  String? error;
  int? lastStatusCode;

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
    return switch (record['status']?.toString()) {
      'pending' => 'Waiting for confirmation',
      'confirmed' => 'Confirmed',
      'rejected' => 'Rejected',
      'absent' => 'Absent',
      _ => 'Waiting for confirmation',
    };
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
    isLoading = true;
    isWakingServer = false;
    error = null;
    lastStatusCode = null;
    notifyListeners();

    final wakeTimer = Timer(const Duration(seconds: 5), () {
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
    } catch (e) {
      error = _formatError(e);
    } finally {
      wakeTimer.cancel();
      isLoading = false;
      isWakingServer = false;
      notifyListeners();
    }
  }

  Future<bool> checkIn(int operationId, String code) async {
    isSubmitting = true;
    error = null;
    lastStatusCode = null;
    notifyListeners();

    try {
      final record = await _repository.checkIn(operationId, code);
      _upsertLocalRecord(record);
      isSubmitting = false;
      notifyListeners();
      // Refresh full history in background so operation_title/hours stay in sync
      await loadHistory();
      return true;
    } catch (e) {
      error = _formatError(e);
      isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> checkOut(int operationId) async {
    isSubmitting = true;
    error = null;
    lastStatusCode = null;
    notifyListeners();

    try {
      final record = await _repository.checkOut(operationId);
      _upsertLocalRecord(record);
      isSubmitting = false;
      notifyListeners();
      await loadHistory();
      return true;
    } catch (e) {
      error = _formatError(e);
      isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    error = null;
    lastStatusCode = null;
    notifyListeners();
  }

  void reset() {
    records = [];
    totalHours = 0.0;
    isLoading = false;
    isSubmitting = false;
    isWakingServer = false;
    error = null;
    lastStatusCode = null;
    notifyListeners();
  }
}
