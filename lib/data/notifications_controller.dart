import 'package:flutter/foundation.dart';

import 'notifications_repository.dart';

class NotificationsController extends ChangeNotifier {
  final NotificationsRepository _repository;

  NotificationsController({NotificationsRepository? repository})
      : _repository = repository ?? NotificationsRepository();

  List<Map<String, dynamic>> _items = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  bool _isMarkingAll = false;
  String? _error;

  List<Map<String, dynamic>> get items => List.unmodifiable(_items);
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  bool get isMarkingAll => _isMarkingAll;
  String? get error => _error;

  Future<void> loadNotifications({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final result = await _repository.fetchNotifications();
      _items = result.items;
      _unreadCount = result.unreadCount;
      _error = null;
    } catch (e) {
      if (!silent) {
        _error = 'Unable to load notifications right now.';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markAsRead(int id) async {
    final index = _items.indexWhere((item) => item['id'] == id);
    if (index == -1) return;
    if (_items[index]['read_at'] != null) return;

    final previousItem = Map<String, dynamic>.from(_items[index]);
    final previousUnread = _unreadCount;

    _items[index] = {
      ..._items[index],
      'read_at': DateTime.now().toIso8601String(),
    };
    if (_unreadCount > 0) {
      _unreadCount -= 1;
    }
    notifyListeners();

    try {
      await _repository.markAsRead(id);
    } catch (_) {
      _items[index] = previousItem;
      _unreadCount = previousUnread;
      notifyListeners();
    }
  }

  Future<bool> markAllAsRead() async {
    if (_unreadCount == 0 || _isMarkingAll) return false;

    final previousItems =
        _items.map((item) => Map<String, dynamic>.from(item)).toList();
    final previousUnread = _unreadCount;

    _isMarkingAll = true;
    final nowIso = DateTime.now().toIso8601String();
    _items = _items
        .map(
          (item) => item['read_at'] == null
              ? {...item, 'read_at': nowIso}
              : item,
        )
        .toList();
    _unreadCount = 0;
    notifyListeners();

    try {
      await _repository.markAllAsRead();
      _isMarkingAll = false;
      notifyListeners();
      return true;
    } catch (_) {
      _items = previousItems;
      _unreadCount = previousUnread;
      _isMarkingAll = false;
      notifyListeners();
      return false;
    }
  }

  void clear() {
    _items = [];
    _unreadCount = 0;
    _error = null;
    _isLoading = false;
    _isMarkingAll = false;
    notifyListeners();
  }
}
