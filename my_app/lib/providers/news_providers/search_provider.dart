// lib/providers/news_providers/search_provider.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_app/core/api/api_service_feed.dart';
import 'package:my_app/core/models/api_response.dart';
import 'package:my_app/features/feed/domain/entities/feed_post.dart';
import 'package:my_app/core/models/feed_models/hashtag.dart';
import 'package:my_app/core/models/chat_models/user_profile.dart';

class SearchProvider extends ChangeNotifier {
  // ================ ОСНОВНЫЕ ПЕРЕМЕННЫЕ ================

  // Результаты поиска
  List<FeedPost> _posts = [];
  List<UserProfile> _users = [];
  List<Hashtag> _hashtags = [];

  // Состояние
  bool _isSearching = false;
  String? _lastQuery;
  String _searchType = 'posts'; // posts, users, hashtags

  // Пагинация
  Map<String, int> _offsets = {'posts': 0, 'users': 0, 'hashtags': 0};
  Map<String, bool> _hasMore = {'posts': true, 'users': true, 'hashtags': true};
  Map<String, bool> _isLoadingMore = {
    'posts': false,
    'users': false,
    'hashtags': false,
  };

  final int _itemsPerPage = 20;

  // История поиска
  List<String> _searchHistory = [];
  static const int _maxHistoryItems = 10;

  // Кэширование
  Map<String, Map<String, dynamic>> _searchCache = {};
  static const Duration _cacheDuration = Duration(minutes: 5);
  Map<String, DateTime> _cacheTimestamps = {};

  // Предотвращение дублирования запросов
  final Set<String> _pendingSearches = {};

  // Фильтры
  String _postFilter = 'all'; // all, trending, recent, following
  String _userFilter = 'all'; // all, popular, verified
  String _hashtagFilter = 'all'; // all, trending

  // ================ ГЕТТЕРЫ ================

  List<FeedPost> get posts => _posts;

  List<UserProfile> get users => _users;

  List<Hashtag> get hashtags => _hashtags;

  bool get isSearching => _isSearching;

  String? get lastQuery => _lastQuery;

  String get searchType => _searchType;

  List<String> get searchHistory => _searchHistory;

  bool get hasMorePosts => _hasMore['posts']!;

  bool get hasMoreUsers => _hasMore['users']!;

  bool get hasMoreHashtags => _hasMore['hashtags']!;

  bool get isLoadingMorePosts => _isLoadingMore['posts']!;

  bool get isLoadingMoreUsers => _isLoadingMore['users']!;

  bool get isLoadingMoreHashtags => _isLoadingMore['hashtags']!;

  String get postFilter => _postFilter;

  String get userFilter => _userFilter;

  String get hashtagFilter => _hashtagFilter;

  // Новый геттер для загрузки дополнительных результатов
  bool get isLoadingMore => _isLoadingMore[_searchType]!;

  // ================ ИНИЦИАЛИЗАЦИЯ ================

  SearchProvider() {
    _loadSearchHistory();
  }

  // 🟢 ИСТОРИЯ ПОИСКА

  Future<void> _loadSearchHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString('search_history');
      if (historyJson != null) {
        final decoded = json.decode(historyJson);
        if (decoded is List) {
          _searchHistory = decoded.cast<String>();
        }
      }
    } catch (e) {
      print('❌ Error loading search history: $e');
    }
  }

  // Публичный метод для загрузки истории поиска
  Future<void> loadSearchHistory() async {
    await _loadSearchHistory();
    notifyListeners();
  }

  Future<void> _saveSearchHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('search_history', json.encode(_searchHistory));
    } catch (e) {
      print('❌ Error saving search history: $e');
    }
  }

  void addToHistory(String query) {
    if (query.trim().isEmpty) return;

    final cleanQuery = query.trim().toLowerCase();

    // Удаляем если уже есть
    _searchHistory.removeWhere((item) => item.toLowerCase() == cleanQuery);

    // Добавляем в начало
    _searchHistory.insert(0, cleanQuery);

    // Ограничиваем размер истории
    if (_searchHistory.length > _maxHistoryItems) {
      _searchHistory = _searchHistory.sublist(0, _maxHistoryItems);
    }

    _saveSearchHistory();
    notifyListeners();
  }

  void removeFromHistory(String query) {
    _searchHistory.removeWhere(
      (item) => item.toLowerCase() == query.toLowerCase(),
    );
    _saveSearchHistory();
    notifyListeners();
  }

  void clearHistory() {
    _searchHistory.clear();
    _saveSearchHistory();
    notifyListeners();
  }

  // 🟢 ОСНОВНОЙ ПОИСК

  Future<ApiResponse<Map<String, dynamic>>> search({
    required String query,
    String type = 'posts',
    bool clearPrevious = true,
  }) async {
    if (query.trim().isEmpty) {
      clear();
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Пустой запрос',
        statusCode: 400,
        success: false,
      );
    }

    final searchKey = '${type}_${query}_${_getFilterKey(type)}';

    // Проверяем кэш
    if (_isCacheValid(searchKey)) {
      final cached = _searchCache[searchKey]!;
      _processSearchResults(cached, type, clearPrevious);
      return ApiResponse<Map<String, dynamic>>(
        data: cached,
        success: true,
        statusCode: 200,
      );
    }

    // Проверяем дублирование запросов
    if (_pendingSearches.contains(searchKey)) {
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Поиск уже выполняется',
        statusCode: 429,
        success: false,
      );
    }

    try {
      _pendingSearches.add(searchKey);
      _isSearching = true;
      _lastQuery = query;
      _searchType = type;

      if (clearPrevious) {
        _clearResults(type);
        _resetPagination(type);
      }

      notifyListeners();

      // Добавляем в историю
      addToHistory(query);

      final api = ApiServiceFeed();
      final response = await api.search(
        query: query,
        type: type,
        limit: _itemsPerPage,
        offset: _offsets[type]!,
      );

      if (response.isSuccess && response.data != null) {
        final data = response.data!;

        // Сохраняем в кэш
        _searchCache[searchKey] = data;
        _cacheTimestamps[searchKey] = DateTime.now();

        // Обрабатываем результаты
        _processSearchResults(data, type, clearPrevious);

        // Обновляем пагинацию
        _updatePagination(data, type);

        return response;
      } else {
        return ApiResponse<Map<String, dynamic>>(
          data: null,
          error: response.error ?? 'Ошибка поиска',
          statusCode: response.statusCode ?? 500,
          success: false,
          message: response.message,
        );
      }
    } catch (e) {
      print('❌ Search error: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: e.toString(),
        statusCode: 500,
        success: false,
        message: 'Ошибка поиска',
      );
    } finally {
      _isSearching = false;
      _pendingSearches.remove(searchKey);
      notifyListeners();
    }
  }

  Future<void> searchMore({String? query}) async {
    final currentQuery = query ?? _lastQuery;
    if (currentQuery == null || currentQuery.isEmpty) return;

    final type = _searchType;
    final isLoadingMore = _isLoadingMore[type]!;

    if (isLoadingMore || !_hasMore[type]! || _isSearching) return;

    try {
      _isLoadingMore[type] = true;
      notifyListeners();

      final api = ApiServiceFeed();
      final response = await api.search(
        query: currentQuery,
        type: type,
        limit: _itemsPerPage,
        offset: _offsets[type]!,
      );

      if (response.isSuccess && response.data != null) {
        final data = response.data!;

        // Обрабатываем дополнительные результаты
        _processMoreResults(data, type);

        // Обновляем пагинацию
        _updatePagination(data, type);
      } else {
        _hasMore[type] = false;
      }
    } catch (e) {
      print('❌ Search more error: $e');
      _hasMore[type] = false;
    } finally {
      _isLoadingMore[type] = false;
      notifyListeners();
    }
  }

  // 🟢 ОБРАБОТКА РЕЗУЛЬТАТОВ

  void _processSearchResults(
    Map<String, dynamic> data,
    String type,
    bool clearPrevious,
  ) {
    if (type == 'posts') {
      final postsData = data['posts'] as List<dynamic>? ?? [];
      if (clearPrevious) {
        _posts = postsData.map((item) => FeedPost.fromJson(item)).toList();
      } else {
        final newPosts = postsData
            .map((item) => FeedPost.fromJson(item))
            .toList();
        _posts.addAll(newPosts);
      }
    } else if (type == 'users') {
      final usersData = data['users'] as List<dynamic>? ?? [];
      if (clearPrevious) {
        _users = usersData.map((user) => UserProfile.fromJson(user)).toList();
      } else {
        final newUsers = usersData
            .map((user) => UserProfile.fromJson(user))
            .toList();
        _users.addAll(newUsers);
      }
    } else if (type == 'hashtags') {
      final hashtagsData = data['hashtags'] as List<dynamic>? ?? [];
      if (clearPrevious) {
        _hashtags = hashtagsData.map((tag) => Hashtag.fromJson(tag)).toList();
      } else {
        final newHashtags = hashtagsData
            .map((tag) => Hashtag.fromJson(tag))
            .toList();
        _hashtags.addAll(newHashtags);
      }
    }
    notifyListeners();
  }

  void _processMoreResults(Map<String, dynamic> data, String type) {
    if (type == 'posts') {
      final newPosts = (data['posts'] as List<dynamic>? ?? [])
          .map((item) => FeedPost.fromJson(item))
          .toList();
      _posts.addAll(newPosts);
    } else if (type == 'users') {
      final newUsers = (data['users'] as List<dynamic>? ?? [])
          .map((user) => UserProfile.fromJson(user))
          .toList();
      _users.addAll(newUsers);
    } else if (type == 'hashtags') {
      final newHashtags = (data['hashtags'] as List<dynamic>? ?? [])
          .map((tag) => Hashtag.fromJson(tag))
          .toList();
      _hashtags.addAll(newHashtags);
    }
    notifyListeners();
  }

  void _updatePagination(Map<String, dynamic> data, String type) {
    final total = data['total'] as int? ?? 0;
    final currentCount = _getCurrentCount(type);

    _offsets[type] = currentCount;
    _hasMore[type] = currentCount < total;
  }

  int _getCurrentCount(String type) {
    switch (type) {
      case 'posts':
        return _posts.length;
      case 'users':
        return _users.length;
      case 'hashtags':
        return _hashtags.length;
      default:
        return 0;
    }
  }

  void _clearResults(String type) {
    switch (type) {
      case 'posts':
        _posts.clear();
        break;
      case 'users':
        _users.clear();
        break;
      case 'hashtags':
        _hashtags.clear();
        break;
      default:
        clear();
    }
  }

  // 🟢 УПРАВЛЕНИЕ ФИЛЬТРАМИ

  void setSearchType(String type) {
    if (_searchType != type && ['posts', 'users', 'hashtags'].contains(type)) {
      _searchType = type;
      notifyListeners();
    }
  }

  void setPostFilter(String filter) {
    if (_postFilter != filter) {
      _postFilter = filter;
      notifyListeners();
      if (_lastQuery != null) {
        search(query: _lastQuery!, type: 'posts');
      }
    }
  }

  void setUserFilter(String filter) {
    if (_userFilter != filter) {
      _userFilter = filter;
      notifyListeners();
      if (_lastQuery != null) {
        search(query: _lastQuery!, type: 'users');
      }
    }
  }

  void setHashtagFilter(String filter) {
    if (_hashtagFilter != filter) {
      _hashtagFilter = filter;
      notifyListeners();
      if (_lastQuery != null) {
        search(query: _lastQuery!, type: 'hashtags');
      }
    }
  }

  String _getFilterKey(String type) {
    switch (type) {
      case 'posts':
        return _postFilter;
      case 'users':
        return _userFilter;
      case 'hashtags':
        return _hashtagFilter;
      default:
        return 'all';
    }
  }

  // 🟢 КЭШИРОВАНИЕ

  bool _isCacheValid(String key) {
    if (!_searchCache.containsKey(key)) return false;

    final timestamp = _cacheTimestamps[key];
    if (timestamp == null) return false;

    return DateTime.now().difference(timestamp) < _cacheDuration;
  }

  void clearCache() {
    _searchCache.clear();
    _cacheTimestamps.clear();
  }

  void clearCacheForQuery(String query) {
    final keysToRemove = _searchCache.keys
        .where((key) => key.contains(query))
        .toList();

    for (final key in keysToRemove) {
      _searchCache.remove(key);
      _cacheTimestamps.remove(key);
    }
  }

  // 🟢 ПАГИНАЦИЯ

  void _resetPagination(String type) {
    _offsets[type] = 0;
    _hasMore[type] = true;
    _isLoadingMore[type] = false;
  }

  void resetAllPagination() {
    for (final type in ['posts', 'users', 'hashtags']) {
      _resetPagination(type);
    }
  }

  // 🟢 ОЧИСТКА

  void clear() {
    _posts.clear();
    _users.clear();
    _hashtags.clear();
    _lastQuery = null;
    resetAllPagination();
    notifyListeners();
  }

  void clearResults() {
    _posts.clear();
    _users.clear();
    _hashtags.clear();
    resetAllPagination();
    notifyListeners();
  }

  // 🟢 УТИЛИТЫ

  bool hasResults() {
    return _posts.isNotEmpty || _users.isNotEmpty || _hashtags.isNotEmpty;
  }

  int getTotalResults() {
    return _posts.length + _users.length + _hashtags.length;
  }

  Map<String, int> getResultsCount() {
    return {
      'posts': _posts.length,
      'users': _users.length,
      'hashtags': _hashtags.length,
    };
  }

  // 🟢 БЫСТРЫЙ ПОИСК (ДЕБАУНС)

  final _searchDebounce = Debouncer(milliseconds: 500);

  void debouncedSearch({required String query, String type = 'posts'}) {
    _searchDebounce.run(() {
      if (query.isNotEmpty) {
        search(query: query, type: type);
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce.dispose();
    super.dispose();
  }
}

// 🟢 КЛАСС ДЛЯ ДЕБАУНСА

class Debouncer {
  final int milliseconds;
  Timer? _timer;

  Debouncer({required this.milliseconds});

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), action);
  }

  void dispose() {
    _timer?.cancel();
  }
}
