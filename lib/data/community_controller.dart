import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_exception.dart';
import 'community_repository.dart';

class CommunityController extends ChangeNotifier {
  final CommunityRepository _repository;

  CommunityController(this._repository);

  List<Map<String, dynamic>> items = [];
  List<Map<String, dynamic>> evacuationCenters = [];
  List<Map<String, dynamic>> emergencyContacts = [];
  List<Map<String, dynamic>> tips = [];

  bool isLoadingItems = false;
  bool isLoadingCenters = false;
  bool isLoadingContacts = false;
  bool isLoadingTips = false;
  bool isWakingServer = false;

  String? itemsError;
  String? centersError;
  String? contactsError;
  String? tipsError;
  int? lastStatusCode;

  bool get isLoading =>
      isLoadingItems || isLoadingCenters || isLoadingContacts || isLoadingTips;

  String? get error =>
      itemsError ?? centersError ?? contactsError ?? tipsError;

  DateTime _itemTimestamp(Map<String, dynamic> item) {
    final raw = item['published_at'] ?? item['created_at'] ?? item['updated_at'];
    return DateTime.tryParse(raw?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }

  List<Map<String, dynamic>> _sortedPublished(
    Iterable<Map<String, dynamic>> source,
  ) {
    final list = source.where((item) {
      final status = item['status']?.toString().toLowerCase();
      return status == null || status.isEmpty || status == 'published';
    }).toList();
    list.sort((a, b) => _itemTimestamp(b).compareTo(_itemTimestamp(a)));
    return list;
  }

  List<Map<String, dynamic>> get publishedItems => _sortedPublished(items);

  List<Map<String, dynamic>> get emergencyAlerts =>
      publishedItems.where((i) => i['type'] == 'emergency_alert').toList();

  List<Map<String, dynamic>> get announcements =>
      publishedItems.where((i) => i['type'] == 'announcement').toList();

  List<Map<String, dynamic>> get advisories =>
      publishedItems.where((i) => i['type'] == 'advisory').toList();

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
            : 'You do not have access to view community updates.',
        404 => e.message.isNotEmpty ? e.message : 'Community resource not found.',
        429 => 'Too many requests. Please try again in a moment.',
        _ => e.message,
      };
    }

    lastStatusCode = null;
    if (e is StateError) {
      return e.message;
    }
    return e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
  }

  Timer _startWakeTimer(bool Function() checkLoading) {
    return Timer(const Duration(seconds: 5), () {
      if (checkLoading()) {
        isWakingServer = true;
        notifyListeners();
      }
    });
  }

  Future<void> loadAll() async {
    await Future.wait([
      loadItems(),
      loadEvacuationCenters(),
      loadEmergencyContacts(),
      loadTips(),
    ]);
  }

  Future<void> loadItems({String? type}) async {
    isLoadingItems = true;
    itemsError = null;
    lastStatusCode = null;
    notifyListeners();

    final wakeTimer = _startWakeTimer(() => isLoadingItems);

    try {
      final result = await _repository.items(type: type);
      items = _sortedPublished(result);
    } catch (e) {
      itemsError = _formatError(e);
    } finally {
      wakeTimer.cancel();
      isLoadingItems = false;
      if (!isLoading) isWakingServer = false;
      notifyListeners();
    }
  }

  Future<void> loadEvacuationCenters() async {
    isLoadingCenters = true;
    centersError = null;
    lastStatusCode = null;
    notifyListeners();

    final wakeTimer = _startWakeTimer(() => isLoadingCenters);

    try {
      evacuationCenters = await _repository.evacuationCenters();
    } catch (e) {
      centersError = _formatError(e);
    } finally {
      wakeTimer.cancel();
      isLoadingCenters = false;
      if (!isLoading) isWakingServer = false;
      notifyListeners();
    }
  }

  Future<void> loadEmergencyContacts() async {
    isLoadingContacts = true;
    contactsError = null;
    lastStatusCode = null;
    notifyListeners();

    final wakeTimer = _startWakeTimer(() => isLoadingContacts);

    try {
      emergencyContacts = await _repository.emergencyContacts();
    } catch (e) {
      contactsError = _formatError(e);
    } finally {
      wakeTimer.cancel();
      isLoadingContacts = false;
      if (!isLoading) isWakingServer = false;
      notifyListeners();
    }
  }

  Future<void> loadTips() async {
    isLoadingTips = true;
    tipsError = null;
    lastStatusCode = null;
    notifyListeners();

    final wakeTimer = _startWakeTimer(() => isLoadingTips);

    try {
      tips = await _repository.tips();
    } catch (e) {
      tipsError = _formatError(e);
    } finally {
      wakeTimer.cancel();
      isLoadingTips = false;
      if (!isLoading) isWakingServer = false;
      notifyListeners();
    }
  }

  void clearError() {
    itemsError = null;
    centersError = null;
    contactsError = null;
    tipsError = null;
    lastStatusCode = null;
    notifyListeners();
  }

  void reset() {
    items = [];
    evacuationCenters = [];
    emergencyContacts = [];
    tips = [];
    isLoadingItems = false;
    isLoadingCenters = false;
    isLoadingContacts = false;
    isLoadingTips = false;
    isWakingServer = false;
    itemsError = null;
    centersError = null;
    contactsError = null;
    tipsError = null;
    lastStatusCode = null;
    notifyListeners();
  }
}
