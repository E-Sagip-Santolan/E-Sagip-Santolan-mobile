import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_exception.dart';
import 'community_repository.dart';
import 'local_cache.dart';

class CommunityController extends ChangeNotifier {
  final CommunityRepository _repository;
  final LocalCache _cache;

  CommunityController(
    this._repository, {
    LocalCache? cache,
  }) : _cache = cache ?? LocalCache();

  List<Map<String, dynamic>> items = [];
  List<Map<String, dynamic>> evacuationCenters = [];
  List<Map<String, dynamic>> emergencyContacts = [];
  List<Map<String, dynamic>> tips = [];

  bool isLoadingItems = false;
  bool isLoadingCenters = false;
  bool isLoadingContacts = false;
  bool isLoadingTips = false;
  bool isWakingServer = false;
  bool isUsingCachedData = false;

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
      final type = item['type']?.toString().toLowerCase();
      final isPublished =
          status == null || status.isEmpty || status == 'published';
      return isPublished && type != 'emergency_alert';
    }).toList();
    list.sort((a, b) => _itemTimestamp(b).compareTo(_itemTimestamp(a)));
    return list;
  }

  List<Map<String, dynamic>> get publishedItems => _sortedPublished(items);

  List<Map<String, dynamic>> get announcements =>
      publishedItems.where((i) => i['type'] == 'announcement').toList();

  List<Map<String, dynamic>> get advisories =>
      publishedItems.where((i) => i['type'] == 'advisory').toList();

  /// Returns the primary emergency contact from the API/cache:
  /// 1. Contact flagged `is_primary == true` (or `1`)
  /// 2. First BDRRMC / Command Center / Barangay contact with a phone number
  /// 3. First contact with a phone number
  Map<String, dynamic>? get primaryEmergencyContact {
    if (emergencyContacts.isEmpty) return null;

    for (final c in emergencyContacts) {
      final isPrimary = c['is_primary'] == true || c['is_primary'] == 1;
      final phone = c['phone_number']?.toString().trim() ?? '';
      if (isPrimary && phone.isNotEmpty) return c;
    }

    for (final c in emergencyContacts) {
      final phone = c['phone_number']?.toString().trim() ?? '';
      if (phone.isEmpty) continue;
      final cat = c['category']?.toString().toLowerCase() ?? '';
      final name = c['name']?.toString().toLowerCase() ?? '';
      if (cat.contains('bdrrmc') ||
          name.contains('command center') ||
          name.contains('bdrrmc') ||
          name.contains('barangay')) {
        return c;
      }
    }

    for (final c in emergencyContacts) {
      final phone = c['phone_number']?.toString().trim() ?? '';
      if (phone.isNotEmpty) return c;
    }
    return emergencyContacts.first;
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
    return Timer(const Duration(seconds: 4), () {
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
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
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
      isUsingCachedData = false;
      if (type == null || type.trim().isEmpty) {
        await _cache.saveJson(LocalCache.communityItemsKey, items);
      }
    } catch (e) {
      if (_isConnectivityError(e)) {
        final cached = await _readCachedList(LocalCache.communityItemsKey);
        if (cached != null && cached.isNotEmpty) {
          items = _sortedPublished(cached);
          isUsingCachedData = true;
          itemsError = null;
        } else {
          itemsError = _formatError(e);
        }
      } else {
        itemsError = _formatError(e);
      }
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
      isUsingCachedData = false;
      await _cache.saveJson(
        LocalCache.evacuationCentersKey,
        evacuationCenters,
      );
    } catch (e) {
      if (_isConnectivityError(e)) {
        final cached = await _readCachedList(LocalCache.evacuationCentersKey);
        if (cached != null && cached.isNotEmpty) {
          evacuationCenters = cached;
          isUsingCachedData = true;
          centersError = null;
        } else {
          centersError = _formatError(e);
        }
      } else {
        centersError = _formatError(e);
      }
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
      isUsingCachedData = false;
      await _cache.saveJson(
        LocalCache.emergencyContactsKey,
        emergencyContacts,
      );
    } catch (e) {
      if (_isConnectivityError(e)) {
        final cached = await _readCachedList(LocalCache.emergencyContactsKey);
        if (cached != null && cached.isNotEmpty) {
          emergencyContacts = cached;
          isUsingCachedData = true;
          contactsError = null;
        } else {
          contactsError = _formatError(e);
        }
      } else {
        contactsError = _formatError(e);
      }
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
      isUsingCachedData = false;
      await _cache.saveJson(LocalCache.preparednessTipsKey, tips);
    } catch (e) {
      if (_isConnectivityError(e)) {
        final cached = await _readCachedList(LocalCache.preparednessTipsKey);
        if (cached != null && cached.isNotEmpty) {
          tips = cached;
          isUsingCachedData = true;
          tipsError = null;
        } else {
          tipsError = _formatError(e);
        }
      } else {
        tipsError = _formatError(e);
      }
    } finally {
      wakeTimer.cancel();
      isLoadingTips = false;
      if (!isLoading) isWakingServer = false;
      notifyListeners();
    }
  }

  /// Immediately populates cached emergency items, centers, contacts, and tips
  /// when the volunteer taps "Continue Offline" during a slow server wake-up.
  Future<void> useCachedDataOffline() async {
    final cachedItems = await _readCachedList(LocalCache.communityItemsKey);
    final cachedCenters = await _readCachedList(LocalCache.evacuationCentersKey);
    final cachedContacts =
        await _readCachedList(LocalCache.emergencyContactsKey);
    final cachedTips = await _readCachedList(LocalCache.preparednessTipsKey);

    if (cachedItems != null) items = _sortedPublished(cachedItems);
    if (cachedCenters != null) evacuationCenters = cachedCenters;
    if (cachedContacts != null) emergencyContacts = cachedContacts;
    if (cachedTips != null) tips = cachedTips;

    isLoadingItems = false;
    isLoadingCenters = false;
    isLoadingContacts = false;
    isLoadingTips = false;
    isWakingServer = false;
    isUsingCachedData = true;
    itemsError = null;
    centersError = null;
    contactsError = null;
    tipsError = null;
    notifyListeners();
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
    isUsingCachedData = false;
    itemsError = null;
    centersError = null;
    contactsError = null;
    tipsError = null;
    lastStatusCode = null;
    notifyListeners();
  }
}
