import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';

class ApiService {
  static final Random _random = Random();
  static List<Map<String, dynamic>> _mockNews = [];
  static List<Map<String, dynamic>> _mockComments = [];
  static List<Map<String, dynamic>> _mockUsers = [];
  static Map<String, dynamic> _mockUser = {
    'id': 'user_123',
    'name': 'Тестовый Пользователь',
    'email': 'test@example.com',
    'avatar': 'https://ui-avatars.com/api/?name=Тест+Пользователь',
    'followers': 42,
    'following': 15,
  };
  static List<Map<String, dynamic>> _mockFollowing = [];
  static List<Map<String, dynamic>> _mockFollowers = [];

  // Инициализация всех мок-данных
  static void _initMockData() {
    if (_mockNews.isNotEmpty) return;

    final names = ['Иван Иванов', 'Анна Петрова', 'Сергей Сидоров', 'Мария Ковалева', 'Алексей Волков'];
    final hashtags = ['flutter', 'dart', 'mobile', 'news', 'tech', 'programming'];

    // Создаем мок-пользователей
    _mockUsers = List.generate(10, (index) {
      final name = names[index % names.length];
      final initials = name.split(' ').map((n) => n[0]).join();

      return {
        'id': 'user_${index + 1}',
        'name': name,
        'email': 'user${index + 1}@example.com',
        'avatar': 'https://ui-avatars.com/api/?name=$initials&background=random',
        'followers': _random.nextInt(100),
        'following': _random.nextInt(50),
        'bio': 'Тестовое описание профиля ${index + 1}',
        'created_at': DateTime.now().subtract(Duration(days: _random.nextInt(365))).toIso8601String(),
      };
    });

    // Создаем 20 мок-новостей
    _mockNews = List.generate(20, (index) {
      final authorIndex = index % _mockUsers.length;
      final author = _mockUsers[authorIndex];

      return {
        'id': 'news_${index + 1}',
        'title': 'Тестовая новость ${index + 1}',
        'content': 'Это тестовое содержание новости номер ${index + 1}. ' +
            'Здесь может быть длинный текст с описанием новости или события.',
        'author_name': author['name'],
        'author_id': author['id'],
        'author_avatar': author['avatar'],
        'hashtags': hashtags.sublist(0, _random.nextInt(3) + 1),
        'created_at': DateTime.now().subtract(Duration(days: _random.nextInt(30))).toIso8601String(),
        'updated_at': DateTime.now().subtract(Duration(days: _random.nextInt(10))).toIso8601String(),
        'likes_count': _random.nextInt(100),
        'reposts_count': _random.nextInt(50),
        'comments_count': _random.nextInt(30),
        'bookmarks_count': _random.nextInt(20),
        'isLiked': _random.nextBool(),
        'isBookmarked': _random.nextBool(),
        'isReposted': _random.nextBool(),
        'original_author_id': author['id'],
        'is_repost': index % 5 == 0, // Каждая 5-я новость - репост
        'reposted_from': index % 5 == 0 ? _mockUsers[(index + 1) % _mockUsers.length]['name'] : null,
      };
    });

    // Создаем мок-комментарии
    _mockComments = List.generate(15, (index) {
      final author = _mockUsers[index % _mockUsers.length];

      return {
        'id': 'comment_${index + 1}',
        'text': 'Тестовый комментарий номер ${index + 1}. Это интересная новость!',
        'author_name': author['name'],
        'author_id': author['id'],
        'news_id': 'news_${_random.nextInt(5) + 1}',
        'created_at': DateTime.now().subtract(Duration(hours: _random.nextInt(48))).toIso8601String(),
      };
    });

    // Создаем мок-подписки (которые пользователь отслеживает)
    _mockFollowing = List.generate(5, (index) {
      final user = _mockUsers[(index + 2) % _mockUsers.length];
      return {
        'id': user['id'],
        'name': user['name'],
        'avatar': user['avatar'],
        'isFollowing': true,
      };
    });

    // Создаем мок-подписчиков
    _mockFollowers = List.generate(3, (index) {
      final user = _mockUsers[(index + 3) % _mockUsers.length];
      return {
        'id': user['id'],
        'name': user['name'],
        'avatar': user['avatar'],
        'isFollowing': index % 2 == 0,
      };
    });
  }

  // 🟢 РЕПОСТЫ - отдельный метод
  static Future<List<dynamic>> getUserReposts() async {
    await Future.delayed(const Duration(milliseconds: 800));
    _initMockData();

    // Возвращаем новости, которые являются репостами
    final reposts = _mockNews
        .where((news) => news['is_repost'] == true)
        .take(8)
        .toList()
        .map((news) => {
      ...news,
      'repost_date': DateTime.now().subtract(Duration(hours: _random.nextInt(72))).toIso8601String(),
    })
        .toList();

    return reposts;
  }

  // 🟢 ПОДПИСЧИКИ (которые подписаны на пользователя)
  static Future<List<dynamic>> getUserFollowers() async {
    await Future.delayed(const Duration(milliseconds: 800));
    _initMockData();

    return _mockFollowers;
  }

  // 🟢 ПОДПИСКИ (на кого подписан пользователь)
  static Future<List<dynamic>> getUserFollowing() async {
    await Future.delayed(const Duration(milliseconds: 800));
    _initMockData();

    return _mockFollowing;
  }

  // 🟢 ПОДПИСКА/ОТПИСКА
  static Future<Map<String, dynamic>> followUser(String targetUserId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _initMockData();

    final targetUser = _mockUsers.firstWhere(
          (user) => user['id'] == targetUserId,
      orElse: () => {
        'id': targetUserId,
        'name': 'Пользователь $targetUserId',
        'avatar': 'https://ui-avatars.com/api/?name=User&background=random',
      },
    );

    // Добавляем в подписки если еще нет
    if (!_mockFollowing.any((user) => user['id'] == targetUserId)) {
      _mockFollowing.add({
        'id': targetUser['id'],
        'name': targetUser['name'],
        'avatar': targetUser['avatar'],
        'isFollowing': true,
      });
    }

    return {
      'success': true,
      'message': 'Вы подписались на пользователя',
      'user': targetUser,
    };
  }

  static Future<Map<String, dynamic>> unfollowUser(String targetUserId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _initMockData();

    _mockFollowing.removeWhere((user) => user['id'] == targetUserId);

    return {
      'success': true,
      'message': 'Вы отписались от пользователя',
    };
  }

  // 🟢 УНИВЕРСАЛЬНЫЙ МЕТОД ДЛЯ ДЕЙСТВИЙ
  static Future<Map<String, dynamic>> action(Map<String, dynamic> data) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _initMockData();

    final actionType = data['action']?.toString() ?? '';
    final newsId = data['newsId']?.toString() ?? '';

    // Обрабатываем разные типы действий
    switch (actionType) {
      case 'like':
        return await likeNews(newsId);
      case 'unlike':
        return await unlikeNews(newsId);
      case 'bookmark':
        return await bookmarkNews(newsId);
      case 'unbookmark':
        return await unbookmarkNews(newsId);
      case 'repost':
        return await repostNews(newsId);
      case 'unrepost':
        return await unrepostNews(newsId);
      case 'comment':
        final text = data['text']?.toString() ?? '';
        final userName = data['author_name']?.toString() ?? 'Пользователь';
        return await addComment(newsId, text, userName);
      case 'check_like':
        return await checkLike(newsId);
      default:
        return {
          'success': false,
          'message': 'Неизвестное действие: $actionType',
        };
    }
  }

  // 🟢 РЕПОСТ новости
  static Future<Map<String, dynamic>> repostNews(String newsId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _initMockData();

    final originalNews = _mockNews.firstWhere(
          (news) => news['id'] == newsId,
      orElse: () => throw _createHttpException('Новость не найдена'),
    );

    final user = await _getCurrentUser();

    // Создаем репост как новую запись
    final repost = {
      ...originalNews,
      'id': 'repost_${DateTime.now().millisecondsSinceEpoch}',
      'is_repost': true,
      'reposted_from': originalNews['author_name'],
      'original_author_id': originalNews['author_id'],
      'author_id': user['id'],
      'author_name': user['name'],
      'author_avatar': user['avatar'],
      'created_at': DateTime.now().toIso8601String(),
      'reposts_count': (originalNews['reposts_count'] as int) + 1,
      'isReposted': true,
    };

    _mockNews.insert(0, repost);

    return {
      'success': true,
      'message': 'Новость успешно репостнута',
      'news': repost,
    };
  }

  static Future<Map<String, dynamic>> unrepostNews(String newsId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _initMockData();

    // Ищем репост текущего пользователя
    final user = await _getCurrentUser();
    final repostIndex = _mockNews.indexWhere(
          (news) => news['is_repost'] == true &&
          news['id'] == newsId &&
          news['author_id'] == user['id'],
    );

    if (repostIndex == -1) {
      throw _createHttpException('Репост не найден');
    }

    final repost = _mockNews[repostIndex];
    final originalNewsId = repost['original_news_id'] ?? 'unknown';

    // Уменьшаем счетчик репостов у оригинальной новости
    final originalIndex = _mockNews.indexWhere((news) => news['id'] == originalNewsId);
    if (originalIndex != -1) {
      _mockNews[originalIndex]['reposts_count'] =
          max(0, (_mockNews[originalIndex]['reposts_count'] as int) - 1);
    }

    _mockNews.removeAt(repostIndex);

    return {
      'success': true,
      'message': 'Репост удален',
    };
  }

  // 🟢 ПРОВЕРКА ЛАЙКА
  static Future<Map<String, dynamic>> checkLike(String newsId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _initMockData();

    final news = _mockNews.firstWhere(
          (n) => n['id'] == newsId,
      orElse: () => {'isLiked': false},
    );

    return {
      'success': true,
      'isLiked': news['isLiked'] ?? false,
    };
  }

  // 🟢 ОСТАЛЬНЫЕ МЕТОДЫ (из предыдущего кода)
  static Future<Map<String, String>> _getHeaders() async {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'User-Agent': 'Akort-Media-App/1.0 (MOCK)',
    };
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    await Future.delayed(const Duration(seconds: 1));

    if (email.isEmpty || password.isEmpty) {
      throw _createHttpException('Email и пароль обязательны');
    }

    await AuthService.saveToken('mock_jwt_token_${DateTime.now().millisecondsSinceEpoch}');

    _mockUser = {
      ..._mockUser,
      'email': email,
      'name': email.split('@').first,
    };

    await AuthService.saveUser(_mockUser);

    return {
      'success': true,
      'message': 'Вход выполнен успешно',
      'token': 'mock_jwt_token_${DateTime.now().millisecondsSinceEpoch}',
      'user': _mockUser,
    };
  }

  static Future<Map<String, dynamic>> register(String name, String email, String password) async {
    await Future.delayed(const Duration(seconds: 1));

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      throw _createHttpException('Все поля обязательны');
    }

    final token = 'mock_jwt_token_${DateTime.now().millisecondsSinceEpoch}';
    await AuthService.saveToken(token);

    _mockUser = {
      'id': 'user_${DateTime.now().millisecondsSinceEpoch}',
      'name': name,
      'email': email,
      'avatar': 'https://ui-avatars.com/api/?name=${Uri.encodeComponent(name)}&background=random',
      'followers': 0,
      'following': 0,
    };

    await AuthService.saveUser(_mockUser);

    return {
      'success': true,
      'message': 'Регистрация выполнена успешно',
      'token': token,
      'user': _mockUser,
    };
  }

  static Future<List<dynamic>> getNews({
    int page = 0,
    int limit = 20,
    String? authorId,
    bool refresh = false,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));
    _initMockData();

    List<Map<String, dynamic>> filteredNews = List.from(_mockNews);
    if (authorId != null) {
      filteredNews = filteredNews.where((news) => news['author_id'] == authorId).toList();
    }

    final start = page * limit;
    final end = start + limit;
    final paginatedNews = filteredNews.sublist(
      start.clamp(0, filteredNews.length),
      end.clamp(0, filteredNews.length),
    );

    return paginatedNews;
  }

  static Future<Map<String, dynamic>> createNews(Map<String, dynamic> newsData) async {
    await Future.delayed(const Duration(seconds: 1));
    _initMockData();

    final user = await _getCurrentUser();

    final newNews = {
      'id': 'news_${DateTime.now().millisecondsSinceEpoch}',
      'title': newsData['title']?.toString().trim() ?? 'Без названия',
      'content': newsData['content'].toString().trim(),
      'author_name': user['name'] ?? 'Пользователь',
      'author_id': user['id'] ?? 'user_123',
      'author_avatar': user['avatar'] ?? '',
      'hashtags': newsData['hashtags'] is List ? newsData['hashtags'] : [],
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
      'likes_count': 0,
      'reposts_count': 0,
      'comments_count': 0,
      'bookmarks_count': 0,
      'isLiked': false,
      'isBookmarked': false,
      'isReposted': false,
      'is_repost': false,
      'original_author_id': user['id'],
    };

    _mockNews.insert(0, newNews);
    return newNews;
  }

  static Future<Map<String, dynamic>> updateNews(String newsId, Map<String, dynamic> updateData) async {
    await Future.delayed(const Duration(seconds: 1));
    _initMockData();

    final index = _mockNews.indexWhere((news) => news['id'] == newsId);
    if (index == -1) throw _createHttpException('Новость не найдена');

    final updatedNews = {
      ..._mockNews[index],
      'title': updateData['title'] ?? _mockNews[index]['title'],
      'content': updateData['content'] ?? _mockNews[index]['content'],
      'hashtags': updateData['hashtags'] ?? _mockNews[index]['hashtags'],
      'updated_at': DateTime.now().toIso8601String(),
    };

    _mockNews[index] = updatedNews;
    return updatedNews;
  }

  static Future<bool> deleteNews(String newsId) async {
    await Future.delayed(const Duration(seconds: 1));
    _initMockData();

    final initialLength = _mockNews.length;
    _mockNews.removeWhere((news) => news['id'] == newsId);
    return _mockNews.length < initialLength;
  }

  static Future<Map<String, dynamic>> likeNews(String newsId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _toggleInteraction(newsId, 'likes_count', 'isLiked');
  }

  static Future<Map<String, dynamic>> unlikeNews(String newsId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _toggleInteraction(newsId, 'likes_count', 'isLiked', increment: false);
  }

  static Future<Map<String, dynamic>> bookmarkNews(String newsId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _toggleInteraction(newsId, 'bookmarks_count', 'isBookmarked');
  }

  static Future<Map<String, dynamic>> unbookmarkNews(String newsId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _toggleInteraction(newsId, 'bookmarks_count', 'isBookmarked', increment: false);
  }

  static Future<Map<String, dynamic>> _toggleInteraction(
      String newsId,
      String countField,
      String boolField, {
        bool increment = true,
      }) async {
    _initMockData();

    final index = _mockNews.indexWhere((news) => news['id'] == newsId);
    if (index == -1) {
      return {'success': false, 'message': 'Новость не найдена'};
    }

    final currentCount = _mockNews[index][countField] as int;
    final currentBool = _mockNews[index][boolField] as bool;

    _mockNews[index] = {
      ..._mockNews[index],
      countField: increment ? currentCount + 1 : max(0, currentCount - 1),
      boolField: increment ? true : false,
    };

    return {
      'success': true,
      'message': increment ? 'Действие выполнено' : 'Действие отменено',
      'count': _mockNews[index][countField],
      'isActive': increment,
    };
  }

  static Future<Map<String, dynamic>> addComment(
      String newsId,
      String text,
      String userName,
      ) async {
    await Future.delayed(const Duration(seconds: 1));
    _initMockData();

    final user = await _getCurrentUser();

    final newComment = {
      'id': 'comment_${DateTime.now().millisecondsSinceEpoch}',
      'text': text.trim(),
      'author_name': userName,
      'author_id': user['id'] ?? 'user_123',
      'news_id': newsId,
      'created_at': DateTime.now().toIso8601String(),
    };

    _mockComments.insert(0, newComment);

    final newsIndex = _mockNews.indexWhere((news) => news['id'] == newsId);
    if (newsIndex != -1) {
      _mockNews[newsIndex]['comments_count'] =
          (_mockNews[newsIndex]['comments_count'] as int) + 1;
    }

    return newComment;
  }

  static Future<List<dynamic>> getComments(String newsId) async {
    await Future.delayed(const Duration(milliseconds: 800));
    _initMockData();

    return _mockComments
        .where((comment) => comment['news_id'] == newsId)
        .toList();
  }

  static Future<Map<String, dynamic>> getUserProfile(String userId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _initMockData();

    final user = _mockUsers.firstWhere(
          (u) => u['id'] == userId,
      orElse: () => {
        'id': userId,
        'name': 'Пользователь $userId',
        'email': 'user$userId@example.com',
        'avatar': 'https://ui-avatars.com/api/?name=User+$userId&background=random',
        'followers': _random.nextInt(100),
        'following': _random.nextInt(50),
        'bio': 'Тестовое описание профиля',
        'created_at': DateTime.now().subtract(Duration(days: _random.nextInt(365))).toIso8601String(),
      },
    );

    return user;
  }

  static Future<List<dynamic>> getUserLikes() async {
    await Future.delayed(const Duration(milliseconds: 800));
    _initMockData();

    return _mockNews
        .where((news) => news['isLiked'] == true)
        .take(10)
        .toList();
  }

  static Future<List<dynamic>> getUserBookmarks() async {
    await Future.delayed(const Duration(milliseconds: 800));
    _initMockData();

    return _mockNews
        .where((news) => news['isBookmarked'] == true)
        .take(10)
        .toList();
  }

  static Future<bool> testConnection() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }

  static Future<Map<String, dynamic>> getSystemMetrics() async {
    await Future.delayed(const Duration(seconds: 1));

    return {
      'status': 'operational',
      'uptime': '99.9%',
      'users_online': _random.nextInt(1000),
      'total_news': _mockNews.length,
      'total_users': _mockUsers.length,
      'server_time': DateTime.now().toIso8601String(),
    };
  }

  static Future<Map<String, dynamic>> _getCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString('user');
      if (userJson != null) {
        return Map<String, dynamic>.from(json.decode(userJson));
      }
    } catch (e) {
      print('Error getting current user: $e');
    }

    return _mockUser;
  }

  static HttpException _createHttpException(String message) {
    return HttpException(message);
  }
}

class HttpException implements Exception {
  final String message;
  final Uri? uri;
  final String? body;

  HttpException(this.message, {this.uri, this.body});

  @override
  String toString() {
    return 'HttpException: $message${uri != null ? ' ($uri)' : ''}${body != null ? ' - $body' : ''}';
  }
}