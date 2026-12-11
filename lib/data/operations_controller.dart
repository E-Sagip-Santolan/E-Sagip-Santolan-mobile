import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_exception.dart';
import 'api_operations_repository.dart';
import 'local_cache.dart';
import 'operations_repository.dart';

class OperationsController extends ChangeNotifier {
  final OperationsRepository _repository;
  final LocalCache _cache;

  OperationsController(
    this._repository, {
    LocalCache? cache,
  }) : _cache = cache ?? LocalCache();

  List<Map<String, dynamic>> operations = [];
  List<Map<String, dynamic>> recommendedOperations = [];
  Map<int, Map<String, dynamic>> _recommendedById = {};
  List<Map<String, dynamic>> myTasks = [];
  Map<String, dynamic>? selectedOperation;

  bool isLoading = false;
  bool isWakingServer = false;
  bool isUsingCachedData = false;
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

  bool _isConnectivityError(Object e) {
    if (e is ApiException) {
      return e.statusCode == null || e.statusCode! >= 500;
    }
    return e is! StateError;
  }

  Future<List<Map<String, dynamic>>?> _readCachedList(String key) async {
    final raw = await _cache.readJson(key);
    if (raw is! List) return null;
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Map<String, dynamic>? matchMetaFor(int? operationId) {
    if (operationId == null) return null;
    return _recommendedById[operationId];
  }

  Future<void> loadRecommended() async {
    if (_repository is! ApiOperationsRepository) return;
    try {
      final list = await _repository.recommended();
      recommendedOperations = list;
      _recommendedById = {
        for (final item in list)
          if (item['id'] is int) item['id'] as int: item,
      };
      notifyListeners();
    } catch (_) {
      // Non-fatal: keep normal operations feed usable if offline or unavailable
    }
  }

  Future<void> loadOperations() async {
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
      operations = await _repository.list();
      isUsingCachedData = false;
      await _cache.saveJson(LocalCache.operationsKey, operations);
    } catch (e) {
      if (_isConnectivityError(e)) {
        final cached = await _readCachedList(LocalCache.operationsKey);
        if (cached != null) {
          operations = cached;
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

  Future<void> loadDetail(int id) async {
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
      selectedOperation = await _repository.detail(id);
    } catch (e) {
      error = _formatError(e);
    } finally {
      wakeTimer.cancel();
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

    final wakeTimer = Timer(const Duration(seconds: 4), () {
      if (isLoading) {
        isWakingServer = true;
        notifyListeners();
      }
    });

    try {
      myTasks = await _repository.myOperations();
      isUsingCachedData = false;
      await _cache.saveJson(LocalCache.myTasksKey, myTasks);
    } catch (e) {
      if (_isConnectivityError(e)) {
        final cached = await _readCachedList(LocalCache.myTasksKey);
        if (cached != null) {
          myTasks = cached;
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

  /// Immediately displays locally cached operations & tasks when the volunteer
  /// taps "Continue Offline" during a slow server wake-up.
  Future<void> useCachedDataOffline() async {
    final cachedOps = await _readCachedList(LocalCache.operationsKey);
    final cachedTasks = await _readCachedList(LocalCache.myTasksKey);
    if (cachedOps != null) {
      operations = cachedOps;
    }
    if (cachedTasks != null) {
      myTasks = cachedTasks;
    }
    isUsingCachedData = true;
    isLoading = false;
    isWakingServer = false;
    error = null;
    notifyListeners();
  }

  void reset() {
    operations = [];
    myTasks = [];
    selectedOperation = null;
    isLoading = false;
    isWakingServer = false;
    isUsingCachedData = false;
    error = null;
    lastStatusCode = null;
    notifyListeners();
  }
}
