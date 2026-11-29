import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_exception.dart';
import 'operations_repository.dart';

class OperationsController extends ChangeNotifier {
  final OperationsRepository _repository;

  OperationsController(this._repository);

  List<Map<String, dynamic>> operations = [];
  List<Map<String, dynamic>> myTasks = [];
  Map<String, dynamic>? selectedOperation;

  bool isLoading = false;
  bool isWakingServer = false;
  String? error;
  int? lastStatusCode;

  String _formatError(Object e) {
    if (e is ApiException) {
      lastStatusCode = e.statusCode;

      // Prefer specific validation/conflict error messages from Laravel
      if (e.fieldErrors.isNotEmpty) {
        final firstFieldMessages = e.fieldErrors.values.first;
        if (firstFieldMessages.isNotEmpty) {
          final specific = firstFieldMessages.first.trim();
          if (specific.isNotEmpty) {
            return specific;
          }
        }
      }

      return switch (e.statusCode) {
        401 => 'Your session expired. Please sign in again.',
        403 => e.message.isNotEmpty
            ? e.message
            : 'Only approved active volunteers can access operations.',
        404 => e.message.isNotEmpty
            ? e.message
            : 'This operation is no longer available.',
        409 => e.message.isNotEmpty
            ? e.message
            : 'This operation is full or you have already joined.',
        422 => e.message.isNotEmpty
            ? e.message
            : 'Unable to complete this action. Please check the operation status.',
        429 => 'Too many requests. Please wait a moment and try again.',
        _ => e.message,
      };
    }

    lastStatusCode = null;
    if (e is StateError) {
      return e.message;
    }
    return e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
  }

  Future<void> loadOperations() async {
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
      operations = await _repository.list();
    } catch (e) {
      error = _formatError(e);
    } finally {
      wakeTimer.cancel();
      isLoading = false;
      isWakingServer = false;
      notifyListeners();
    }
  }

  Future<void> loadDetail(int id) async {
    isLoading = true;
    isWakingServer = false;
    error = null;
    lastStatusCode = null;
    notifyListeners();

    try {
      selectedOperation = await _repository.detail(id);
    } catch (e) {
      error = _formatError(e);
    } finally {
      isLoading = false;
      isWakingServer = false;
      notifyListeners();
    }
  }

  Future<bool> signup(
    int id, {
    required bool safetyAcknowledged,
    String? reminderVersion,
  }) async {
    error = null;
    lastStatusCode = null;

    final resolvedVersion = reminderVersion ??
        selectedOperation?['safety_reminder_version']?.toString() ??
        '1.0';

    try {
      selectedOperation = await _repository.signup(
        id,
        safetyAcknowledged: safetyAcknowledged,
        reminderVersion: resolvedVersion,
      );
      await loadOperations();
      await loadMyTasks();
      return true;
    } catch (e) {
      error = _formatError(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancel(int id) async {
    error = null;
    lastStatusCode = null;

    try {
      selectedOperation = await _repository.cancel(id);
      await loadOperations();
      await loadMyTasks();
      return true;
    } catch (e) {
      error = _formatError(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> loadMyTasks() async {
    isLoading = true;
    isWakingServer = false;
    error = null;
    lastStatusCode = null;
    notifyListeners();

    try {
      myTasks = await _repository.myOperations();
    } catch (e) {
      error = _formatError(e);
    } finally {
      isLoading = false;
      isWakingServer = false;
      notifyListeners();
    }
  }

  void reset() {
    operations = [];
    myTasks = [];
    selectedOperation = null;
    isLoading = false;
    isWakingServer = false;
    error = null;
    lastStatusCode = null;
    notifyListeners();
  }
}
