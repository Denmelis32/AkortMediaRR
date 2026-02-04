import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_app/core/api/api_service_feed.dart';
import 'package:my_app/core/models/api_response.dart';
import 'package:my_app/providers/auth_provider.dart';
import 'package:my_app/core/models/feed_models/notification.dart';

class NotificationProvider extends ChangeNotifier {
  // Основные переменные
  List<FeedNotification> _notifications = [];
  bool _isLoading = false;
  int _unreadCount = 0;
  AuthProvider? _authProvider;

  bool get hasAuthProvider => _authProvider != null;

  // Пагинация
  int _currentPage = 0;
  int _currentOffset = 0;
  int _itemsPerPage = 20;
  bool _hasMoreNotifications = true;
  bool _isLoadingMore = false;

  // Кэширование
  List<FeedNotification> _cachedNotifications = [];
  DateTime _lastCacheTime = DateTime.now();

  // Фильтрация
  String _currentFilter =
      'all'; // all, unread, mentions, likes, comments, follows, reposts, comment_replies
  final List<String> _availableFilters = [
    'all',
    'unread',
    'likes',
    'comments',
    'comment_replies',
    'reposts',
    'follows',
  ];

  // Геттеры
  List<FeedNotification> get notifications => _notifications;

  bool get isLoading => _isLoading;

  int get unreadCount => _unreadCount;

  bool get hasMoreNotifications => _hasMoreNotifications;

  bool get isLoadingMore => _isLoadingMore;

  String get currentFilter => _currentFilter;

  List<String> get availableFilters => _availableFilters;

  void setAuthProvider(AuthProvider authProvider) {
    _authProvider = authProvider;
    print('✅ AuthProvider установлен в NotificationProvider');
  }

  // Проверка аутентификации
  bool get _isAuthenticated => _authProvider?.isAuthenticated == true;

  String? get _userId => _authProvider?.user?.id?.toString();

  NotificationProvider() {
    _loadCachedNotifications();
  }

  // 🟢 ЗАГРУЗКА И КЭШИРОВАНИЕ

  Future<void> _loadCachedNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final cachedJson = prefs.getString('cached_notifications');
      if (cachedJson != null) {
        final decoded = json.decode(cachedJson);
        if (decoded is List) {
          _cachedNotifications = decoded
              .map((item) {
                try {
                  return FeedNotification.fromJson(item);
                } catch (e) {
                  print('❌ Error parsing cached notification: $e');
                  return FeedNotification.empty;
                }
              })
              .where((n) => n.id.isNotEmpty)
              .toList();

          _notifications = List.from(_cachedNotifications);
          _unreadCount = _notifications.where((n) => !n.isRead).length;
          print('📥 Loaded ${_notifications.length} cached notifications');
        }
      }

      final lastUpdate = prefs.getString('notifications_last_update');
      if (lastUpdate != null) {
        _lastCacheTime = DateTime.parse(lastUpdate);
      }
    } catch (e) {
      print('❌ Error loading cached notifications: $e');
    }
  }

  Future<void> _saveCachedNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(
        'cached_notifications',
        json.encode(_notifications.map((n) => n.toJson()).toList()),
      );

      await prefs.setString(
        'notifications_last_update',
        DateTime.now().toIso8601String(),
      );
    } catch (e) {
      print('❌ Error saving cached notifications: $e');
    }
  }

  // 🟢 ОСНОВНЫЕ МЕТОДЫ

  Future<void> loadNotifications({
    bool unreadOnly = false,
    bool refresh = false,
    String? filter,
  }) async {
    print('🔄 Loading notifications...');
    print('🔐 Is authenticated: $_isAuthenticated');
    print('👤 Auth provider: $_authProvider');
    print('👤 User ID: $_userId');

    if (_isLoading) {
      print('⏳ Already loading, skipping...');
      return;
    }

    if (!_isAuthenticated) {
      print('❌ Not authenticated, cannot load notifications');
      _notifications.clear();
      _unreadCount = 0;
      notifyListeners();
      return;
    }

    try {
      if (filter != null) {
        _currentFilter = filter;
        print('🎯 Setting filter to: $filter');
      }

      if (refresh) {
        _resetPagination();
        _notifications.clear();
        notifyListeners();
      }

      if (!_hasMoreNotifications) {
        print('⏹️ No more notifications available');
        return;
      }

      _isLoading = true;
      notifyListeners();

      // Проверка кэша (используем кэш только для первого захода и если он свежий)
      if (_cachedNotifications.isNotEmpty &&
          !refresh &&
          _notifications.isEmpty &&
          DateTime.now().difference(_lastCacheTime).inMinutes < 10) {
        _notifications = List.from(_cachedNotifications);
        _unreadCount = _notifications.where((n) => !n.isRead).length;
        print('📊 Using cache: ${_notifications.length} notifications');
        _isLoading = false;
        notifyListeners();
        return;
      }

      final api = ApiServiceFeed();
      print('📡 Requesting notifications from API...');

      final bool isUnreadFilter = unreadOnly || _currentFilter == 'unread';
      final response = await api.getNotifications(
        limit: _itemsPerPage,
        offset: _currentOffset,
        unreadOnly: isUnreadFilter,
      );

      print(
        '📥 API Response: success=${response.success}, data=${response.data != null}',
      );

      if (response.success && response.data != null) {
        await _processNotifications(response.data!, refresh: refresh);
      } else {
        print('❌ Failed to load notifications: ${response.error}');
        print('❌ Status code: ${response.statusCode}');
        print('❌ Message: ${response.message}');
      }
    } catch (e) {
      print('❌ Error loading notifications: $e');
      print('❌ Stack trace: ${e.toString()}');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreNotifications() async {
    if (_isLoadingMore ||
        !_hasMoreNotifications ||
        _isLoading ||
        !_isAuthenticated)
      return;

    try {
      _isLoadingMore = true;
      notifyListeners();

      final api = ApiServiceFeed();
      final response = await api.getNotifications(
        limit: _itemsPerPage,
        offset: _currentOffset,
        unreadOnly: _currentFilter == 'unread',
      );

      if (response.success && response.data != null) {
        await _processNotifications(response.data!, refresh: false);
      } else {
        _hasMoreNotifications = false;
        print('❌ Load more failed: ${response.error}');
      }
    } catch (e) {
      print('❌ Load more notifications error: $e');
      _hasMoreNotifications = false;
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> _processNotifications(
    List<FeedNotification> serverNotifications, {
    bool refresh = false,
  }) async {
    try {
      print('🔧 Processing ${serverNotifications.length} notifications...');

      if (serverNotifications.isEmpty) {
        _hasMoreNotifications = false;
        print('📭 No notifications received from server');
        return;
      }

      if (serverNotifications.length < _itemsPerPage) {
        _hasMoreNotifications = false;
      }

      // Фильтрация по типу
      List<FeedNotification> filteredNotifications = serverNotifications;

      if (_currentFilter != 'all' && _currentFilter != 'unread') {
        filteredNotifications = serverNotifications.where((n) {
          // 🔥 ИСПРАВЛЕНИЕ: правильное сопоставление фильтров с типами уведомлений
          switch (_currentFilter) {
            case 'likes':
              return n.isLike;
            case 'comments':
              return n.isComment;
            case 'comment_replies':
              return n.isCommentReply;
            case 'reposts':
              return n.isRepost;
            case 'follows':
              return n.isFollow;
            default:
              return false;
          }
        }).toList();

        print(
          '🎯 Filtered to ${filteredNotifications.length} ${_currentFilter} notifications',
        );
      }

      if (refresh || _notifications.isEmpty) {
        _notifications = filteredNotifications;
      } else {
        final existingIds = _notifications.map((n) => n.id).toSet();
        final newItems = filteredNotifications
            .where((item) => !existingIds.contains(item.id))
            .toList();
        _notifications.addAll(newItems);
        print('➕ Added ${newItems.length} new notifications');
      }

      // Обновляем счетчик непрочитанных
      _unreadCount = _notifications.where((n) => !n.isRead).length;
      print(
        '📊 Total notifications: ${_notifications.length}, Unread: $_unreadCount',
      );

      // Сохраняем в кэш
      _cachedNotifications = List.from(_notifications);
      _lastCacheTime = DateTime.now();
      await _saveCachedNotifications();

      _currentPage++;
      _currentOffset += serverNotifications.length;
      print(
        '📈 Updated pagination: page=$_currentPage, offset=$_currentOffset, hasMore=$_hasMoreNotifications',
      );
    } catch (e) {
      print('❌ Error processing notifications: $e');
    }
  }

  // 🟢 ОТМЕТКА ПРОЧИТАННЫМИ

  Future<void> markAsRead(String notificationId) async {
    try {
      print('📌 Marking notification $notificationId as read...');

      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index == -1) {
        print('⚠️ Notification not found: $notificationId');
        return;
      }

      final wasUnread = !_notifications[index].isRead;

      // Оптимистичное обновление
      _notifications[index] = _notifications[index].markAsRead();
      if (wasUnread) {
        _unreadCount--;
      }
      notifyListeners();

      // API вызов
      final api = ApiServiceFeed();
      final response = await api.markSingleNotificationAsRead(notificationId);

      if (!response.success) {
        // Откат при ошибке
        _notifications[index] = _notifications[index].copyWith(
          isRead: !wasUnread,
        );
        if (wasUnread) {
          _unreadCount++;
        }
        notifyListeners();
        print('❌ Failed to mark notification as read: ${response.error}');
      } else {
        // Обновляем кэш
        await _saveCachedNotifications();
        print('✅ Notification marked as read successfully');
      }
    } catch (e) {
      print('❌ Error marking notification as read: $e');
    }
  }

  Future<void> markAllAsRead() async {
    try {
      print('📌 Marking all notifications as read...');

      if (_notifications.isEmpty) {
        print('📭 No notifications to mark as read');
        return;
      }

      final oldNotifications = List<FeedNotification>.from(_notifications);
      final oldUnreadCount = _unreadCount;

      // Оптимистичное обновление
      for (int i = 0; i < _notifications.length; i++) {
        if (!_notifications[i].isRead) {
          _notifications[i] = _notifications[i].markAsRead();
        }
      }
      _unreadCount = 0;
      notifyListeners();

      // API вызов
      final api = ApiServiceFeed();
      final response = await api.markAllNotificationsAsRead();

      if (!response.success) {
        // Откат при ошибке
        _notifications = oldNotifications;
        _unreadCount = oldUnreadCount;
        notifyListeners();
        print('❌ Failed to mark all notifications as read: ${response.error}');
      } else {
        // Обновляем кэш
        await _saveCachedNotifications();
        print('✅ All notifications marked as read successfully');
      }
    } catch (e) {
      print('❌ Error marking all notifications as read: $e');
    }
  }

  // 🟢 ПОЛУЧЕНИЕ КОЛИЧЕСТВА НЕПРОЧИТАННЫХ (ОТДЕЛЬНЫЙ МЕТОД)

  Future<void> loadUnreadCount() async {
    if (!_isAuthenticated) {
      _unreadCount = 0;
      notifyListeners();
      return;
    }

    try {
      final api = ApiServiceFeed();
      final response = await api.getUnreadNotificationsCount();

      if (response.success) {
        _unreadCount = response.data ?? 0;
        print('📊 Unread count: $_unreadCount');
        notifyListeners();
      } else {
        print('❌ Failed to load unread count: ${response.error}');

        // Fallback: считаем из загруженных уведомлений
        if (_notifications.isNotEmpty) {
          _unreadCount = _notifications.where((n) => !n.isRead).length;
          notifyListeners();
        }
      }
    } catch (e) {
      print('❌ Error loading unread count: $e');

      // Fallback
      if (_notifications.isNotEmpty) {
        _unreadCount = _notifications.where((n) => !n.isRead).length;
        notifyListeners();
      }
    }
  }

  // 🟢 ФИЛЬТРАЦИЯ

  void setFilter(String filter) {
    if (_availableFilters.contains(filter) && _currentFilter != filter) {
      print('🎯 Changing filter from $_currentFilter to $filter');
      _currentFilter = filter;
      _resetPagination();
      _notifications.clear();
      notifyListeners();

      // Перезагружаем с новым фильтром
      loadNotifications(unreadOnly: filter == 'unread', refresh: true);
    }
  }

  List<FeedNotification> getFilteredNotifications() {
    if (_currentFilter == 'all') {
      return _notifications;
    } else if (_currentFilter == 'unread') {
      return _notifications.where((n) => !n.isRead).toList();
    } else {
      // 🔥 ИСПРАВЛЕНИЕ: правильная фильтрация по типам
      return _notifications.where((n) {
        switch (_currentFilter) {
          case 'likes':
            return n.isLike;
          case 'comments':
            return n.isComment;
          case 'comment_replies':
            return n.isCommentReply;
          case 'reposts':
            return n.isRepost;
          case 'follows':
            return n.isFollow;
          default:
            return false;
        }
      }).toList();
    }
  }

  // 🟢 ОБРАБОТКА ВХОДЯЩИХ УВЕДОМЛЕНИЙ (ДЛЯ WEB SOCKETS/REAL-TIME)

  void addNotification(FeedNotification notification) {
    // Проверяем, нет ли уже такого уведомления
    final existingIndex = _notifications.indexWhere(
      (n) => n.id == notification.id,
    );

    if (existingIndex != -1) {
      // Обновляем существующее
      _notifications[existingIndex] = notification;
      print('🔄 Updated existing notification: ${notification.id}');
    } else {
      // Добавляем новое в начало
      _notifications.insert(0, notification);
      print('➕ Added new notification: ${notification.id}');
    }

    // Обновляем счетчик
    if (!notification.isRead) {
      _unreadCount++;
      print('📈 Unread count incremented to: $_unreadCount');
    }

    notifyListeners();

    // Обновляем кэш
    _saveCachedNotifications();
  }

  void removeNotification(String notificationId) {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      final wasUnread = !_notifications[index].isRead;
      _notifications.removeAt(index);

      if (wasUnread) {
        _unreadCount--;
      }

      notifyListeners();
      _saveCachedNotifications();
      print('🗑️ Removed notification: $notificationId');
    }
  }

  // 🟢 ОБНОВЛЕНИЕ (PULL TO REFRESH)

  Future<void> refreshNotifications() async {
    if (_isLoading || !_isAuthenticated) return;

    try {
      print('🔄 Refreshing notifications...');
      _resetPagination();
      await loadNotifications(refresh: true);
      await loadUnreadCount(); // Обновляем счетчик после рефреша
    } catch (e) {
      print('❌ Refresh notifications failed: $e');
    }
  }

  // 🟢 УТИЛИТЫ

  void _resetPagination() {
    _currentPage = 0;
    _currentOffset = 0;
    _hasMoreNotifications = true;
    _isLoadingMore = false;
    print('🔄 Pagination reset');
  }

  void clear() {
    _notifications.clear();
    _cachedNotifications.clear();
    _unreadCount = 0;
    _resetPagination();
    notifyListeners();

    // Очищаем кэш
    _clearCache();
    print('🧹 Notification provider cleared');
  }

  Future<void> _clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cached_notifications');
      await prefs.remove('notifications_last_update');
      print('🗑️ Notification cache cleared');
    } catch (e) {
      print('❌ Error clearing notifications cache: $e');
    }
  }

  // 🟢 СТАТИСТИКА И ИНФОРМАЦИЯ

  Map<String, int> getNotificationStats() {
    final stats = <String, int>{
      'all': _notifications.length,
      'unread': _unreadCount,
      'likes': _notifications.where((n) => n.isLike).length,
      'comments': _notifications.where((n) => n.isComment).length,
      'comment_replies': _notifications.where((n) => n.isCommentReply).length,
      'reposts': _notifications.where((n) => n.isRepost).length,
      'follows': _notifications.where((n) => n.isFollow).length,
    };

    print('📊 Notification stats: $stats');
    return stats;
  }

  // 🔥 ИСПРАВЛЕНИЕ: В бэкенде нет уведомлений типа 'mention', убираем этот метод
  // bool hasUnreadMentions() {
  //   return _notifications.any((n) =>
  //     !n.isRead && n.type == 'mention'
  //   );
  // }

  // 🔥 ДОБАВИМ МЕТОД ДЛЯ ПРОВЕРКИ УВЕДОМЛЕНИЙ КОНКРЕТНОГО ТИПА
  bool hasUnreadByType(String type) {
    return _notifications.any((n) => !n.isRead && n.type == type);
  }

  // Дополнительный метод для получения уведомлений по типу
  List<FeedNotification> getNotificationsByType(String type) {
    return _notifications.where((n) => n.type == type).toList();
  }

  // Проверка, есть ли уведомления для определенного поста
  bool hasNotificationsForPost(String postId) {
    return _notifications.any(
      (n) =>
          n.hasEntity &&
          n.entityId == postId &&
          (n.isLike || n.isComment || n.isRepost),
    );
  }

  // Получение уведомлений для определенного поста
  List<FeedNotification> getNotificationsForPost(String postId) {
    return _notifications
        .where(
          (n) =>
              n.hasEntity &&
              n.entityId == postId &&
              (n.isLike || n.isComment || n.isRepost),
        )
        .toList();
  }

  // 🟢 ОБРАБОТКА ОШИБОК

  void clearError() {
    // Можно добавить переменную для хранения ошибок если нужно
    notifyListeners();
  }

  @override
  void dispose() {
    print('👋 NotificationProvider disposed');
    super.dispose();
  }
}
