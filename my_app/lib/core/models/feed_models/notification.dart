import 'package:equatable/equatable.dart';
import '../user_model.dart';

class FeedNotification extends Equatable {
  final String id;
  final String type; // like, comment, repost, follow, comment_reply
  final String? entityType; // post, comment (может быть null для follow)
  final String? entityId; // post_id, comment_id (может быть null для follow)
  final User fromUser;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final Map<String, dynamic>? extraData;

  const FeedNotification({
    required this.id,
    required this.type,
    this.entityType,
    this.entityId,
    required this.fromUser,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.extraData,
  });

  factory FeedNotification.fromJson(Map<String, dynamic> json) {
    print('🔔 [FeedNotification] Parsing notification...');

    // 🔥 БЕЗОПАСНЫЕ ФУНКЦИИ ДЛЯ ПАРСИНГА
    String safeString(dynamic value, [String defaultValue = '']) {
      if (value == null) return defaultValue;
      if (value is String) {
        final str = value.trim();
        return str.isEmpty ? defaultValue : str;
      }
      return value.toString().trim();
    }

    bool safeBool(dynamic value, [bool defaultValue = false]) {
      if (value == null) return defaultValue;
      if (value is bool) return value;
      if (value is String) {
        final str = value.trim().toLowerCase();
        return str == 'true' || str == '1' || str == 'yes' || str == 'да';
      }
      if (value is int) return value == 1;
      if (value is num) return value == 1;
      return defaultValue;
    }

    DateTime parseDate(dynamic dateInput) {
      try {
        if (dateInput == null) return DateTime.now();
        if (dateInput is DateTime) return dateInput;
        if (dateInput is String) {
          String dateString = dateInput.trim();
          if (dateString.isEmpty) return DateTime.now();

          // Пробуем разные форматы даты
          try {
            // Стандартный ISO формат с Z
            if (dateString.endsWith('Z')) {
              return DateTime.parse(dateString);
            }

            // ISO формат без Z
            if (dateString.contains('T')) {
              if (dateString.contains('+')) {
                return DateTime.parse(dateString);
              }
              return DateTime.parse('${dateString}Z');
            }

            // Timestamp в миллисекундах или секундах
            final timestamp = int.tryParse(dateString);
            if (timestamp != null) {
              // Если больше 10^12 - это миллисекунды
              if (timestamp > 1000000000000) {
                return DateTime.fromMillisecondsSinceEpoch(timestamp);
              } else {
                return DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
              }
            }

            // Для YDB timestamp (наносекунды)
            if (timestamp != null && timestamp > 1000000000000000) {
              // Преобразуем наносекунды в миллисекунды
              return DateTime.fromMillisecondsSinceEpoch(timestamp ~/ 1000000);
            }
          } catch (e) {
            print('⚠️ Date parsing format error: $e');
          }

          return DateTime.now();
        }
        if (dateInput is int) {
          // Проверяем YDB timestamp (обычно > 10^15 для наносекунд)
          if (dateInput > 1000000000000000) {
            // YDB timestamp (наносекунды) -> миллисекунды
            return DateTime.fromMillisecondsSinceEpoch(dateInput ~/ 1000000);
          }
          // Обычный timestamp (секунды или миллисекунды)
          if (dateInput > 1000000000000) {
            return DateTime.fromMillisecondsSinceEpoch(dateInput);
          } else {
            return DateTime.fromMillisecondsSinceEpoch(dateInput * 1000);
          }
        }
        return DateTime.now();
      } catch (e) {
        print('⚠️ Notification date parsing error: $e for input: $dateInput');
        return DateTime.now();
      }
    }

    // 🔥 ПАРСИНГ ПОЛЬЗОВАТЕЛЯ (from_user)
    User parseFromUser(Map<String, dynamic> jsonData) {
      print('👤 Looking for user data in notification JSON...');

      try {
        // Вариант 1: Полный объект пользователя в 'from_user'
        if (jsonData.containsKey('from_user') &&
            jsonData['from_user'] != null &&
            jsonData['from_user'] is Map<String, dynamic>) {
          final userData = jsonData['from_user'] as Map<String, dynamic>;

          print('✅ Found full from_user object');
          print('👤 User data keys: ${userData.keys.toList()}');

          // Создаем User с помощью fromJson
          return User(
            id: safeString(userData['id'] ?? userData['user_id'], 'unknown'),
            username: safeString(userData['username'], 'Пользователь'),
            firstName: safeString(userData['first_name']),
            lastName: safeString(userData['last_name']),
            avatarUrl: safeString(userData['avatar_url']),
            email: null,
            // В уведомлениях email не передается
            role: 'user',
            createdAt: DateTime.now(),
          );
        }

        // Вариант 2: Вложенные поля пользователя в основном JSON
        // (это может быть при прямой выборке с JOIN)
        if (jsonData.containsKey('username') ||
            jsonData.containsKey('from_user_id') ||
            jsonData.containsKey('user_id')) {
          print('✅ Found user fields directly in JSON');

          return User(
            id: safeString(
              jsonData['from_user_id'] ?? jsonData['user_id'] ?? 'unknown',
            ),
            username: safeString(jsonData['username'], 'Пользователь'),
            firstName: safeString(jsonData['first_name']),
            lastName: safeString(jsonData['last_name']),
            avatarUrl: safeString(jsonData['avatar_url']),
            email: null,
            role: 'user',
            createdAt: DateTime.now(),
          );
        }

        // Вариант 3: Только from_user_id
        if (jsonData.containsKey('from_user_id')) {
          final fromUserId = safeString(jsonData['from_user_id']);
          if (fromUserId.isNotEmpty) {
            print('✅ Found from_user_id only: $fromUserId');

            return User(
              id: fromUserId,
              username: 'Пользователь',
              email: null,
              role: 'user',
              createdAt: DateTime.now(),
            );
          }
        }
      } catch (e) {
        print('❌ Error parsing from_user: $e');
        print('❌ Available keys: ${jsonData.keys.toList()}');
      }

      // Фолбэк: создаем минимального пользователя
      print('⚠️ No user data found, creating minimal user');
      return User(
        id: 'unknown',
        username: 'Пользователь',
        email: null,
        role: 'user',
        createdAt: DateTime.now(),
      );
    }

    // 🔥 ОПРЕДЕЛЕНИЕ СООБЩЕНИЯ
    String determineMessage(
      String notificationType,
      User fromUser,
      Map<String, dynamic> json,
    ) {
      final username = fromUser.username;
      final entityType = safeString(
        json['entity_type'],
      ); // 🔥 ИСПРАВЛЕНИЕ: получаем из json

      // 🔥 СНАЧАЛА ПРОБУЕМ ВЗЯТЬ ГОТОВОЕ СООБЩЕНИЕ ИЗ БЭКЕНДА
      final backendMessage = safeString(json['message']);
      if (backendMessage.isNotEmpty) {
        print('✅ Using message from backend: $backendMessage');
        return backendMessage;
      }

      // 🔥 ЕСЛИ НЕТ - ГЕНЕРИРУЕМ ПО ТИПУ
      print('⚠️ No message in JSON, generating from type');

      switch (notificationType) {
        case 'like':
          return entityType == 'comment'
              ? '$username лайкнул(а) ваш комментарий'
              : '$username лайкнул(а) ваш пост';
        case 'comment':
          return '$username прокомментировал(а) ваш пост';
        case 'comment_reply':
          return '$username ответил(а) на ваш комментарий';
        case 'repost':
          return '$username сделал(а) репост вашего поста';
        case 'follow':
          return '$username подписался(ась) на вас';
        default:
          return '$username взаимодействовал(а) с вами';
      }
    }

    // 🔥 ОСНОВНОЙ ПАРСИНГ
    final notificationId = safeString(
      json['id'] ?? json['notification_id'],
      'notif_${DateTime.now().millisecondsSinceEpoch}',
    );

    if (notificationId.isEmpty) {
      print('❌ Empty notification ID in JSON');
      print('❌ JSON keys: ${json.keys.toList()}');
      return FeedNotification.empty;
    }

    print('🆔 Notification ID: $notificationId');
    print('📋 JSON keys: ${json.keys.toList()}');

    final fromUser = parseFromUser(json);
    final notificationType = safeString(json['type'], 'notification');

    print('🎯 Notification type: $notificationType');
    print('👤 From user: ${fromUser.username} (${fromUser.id})');

    final message = determineMessage(notificationType, fromUser, json);

    print('📝 Final message: $message');
    print('📅 Created at raw: ${json['created_at']}');

    final createdAt = parseDate(json['created_at']);
    print('📅 Parsed date: $createdAt');
    print('📅 Is read: ${json['is_read']}');

    return FeedNotification(
      id: notificationId,
      type: notificationType,
      entityType: safeString(json['entity_type']),
      entityId: safeString(json['entity_id']),
      fromUser: fromUser,
      message: message,
      isRead: safeBool(json['is_read'], false),
      createdAt: createdAt,
      extraData: (json['extra_data'] is Map)
          ? Map<String, dynamic>.from(json['extra_data'])
          : null,
    );
  }

  // 🔥 ДОБАВЬТЕ ЭТОТ МЕТОД ДЛЯ ПАРСИНГА СПИСКА ИЗ API ОТВЕТА
  static List<FeedNotification> parseListFromApiResponse(
    Map<String, dynamic> apiResponse,
  ) {
    try {
      print('📋 Parsing notifications list from API response...');

      if (apiResponse['success'] != true) {
        print('❌ API response not successful');
        return [];
      }

      final data = apiResponse['data'];
      if (data == null || data is! Map<String, dynamic>) {
        print('❌ No data in API response');
        return [];
      }

      final notificationsData = data['notifications'];
      if (notificationsData == null || notificationsData is! List) {
        print('❌ No notifications array in data');
        return [];
      }

      print(
        '📊 Found ${notificationsData.length} notifications in API response',
      );

      final notifications = <FeedNotification>[];
      for (var i = 0; i < notificationsData.length; i++) {
        try {
          if (notificationsData[i] is Map<String, dynamic>) {
            final notificationJson =
                notificationsData[i] as Map<String, dynamic>;
            print('\n📝 Parsing notification $i...');

            final notification = FeedNotification.fromJson(notificationJson);
            if (notification.id.isNotEmpty) {
              notifications.add(notification);
              print('✅ Notification $i parsed successfully');
            } else {
              print('⚠️ Notification $i has empty ID, skipping');
            }
          } else {
            print('⚠️ Notification $i is not a Map, skipping');
          }
        } catch (e) {
          print('❌ Error parsing notification $i: $e');
          if (i < notificationsData.length && notificationsData[i] != null) {
            print(
              '❌ Notification $i data type: ${notificationsData[i].runtimeType}',
            );
          }
        }
      }

      print('✅ Successfully parsed ${notifications.length} notifications');
      return notifications;
    } catch (e) {
      print('❌ Error parsing notifications list: $e');
      return [];
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'entity_type': entityType,
    'entity_id': entityId,
    'from_user': fromUser.toJson(),
    'message': message,
    'is_read': isRead,
    'created_at': createdAt.toIso8601String(),
    if (extraData != null) 'extra_data': extraData,
  };

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inSeconds < 60) return 'Только что';
    if (difference.inMinutes < 60) return '${difference.inMinutes} мин';
    if (difference.inHours < 24) return '${difference.inHours} ч';
    if (difference.inDays < 30) return '${difference.inDays} д';
    if (difference.inDays < 365)
      return '${(difference.inDays / 30).floor()} мес';
    return '${(difference.inDays / 365).floor()} г';
  }

  String get icon {
    switch (type) {
      case 'like':
        return '❤️';
      case 'comment':
      case 'comment_reply':
        return '💬';
      case 'repost':
        return '🔁';
      case 'follow':
        return '👤';
      case 'mention':
        return '📍';
      default:
        return '📢';
    }
  }

  String get actionText {
    switch (type) {
      case 'like':
        return 'лайкнул(а)';
      case 'comment':
        return 'прокомментировал(а)';
      case 'comment_reply':
        return 'ответил(а)';
      case 'repost':
        return 'сделал(а) репост';
      case 'follow':
        return 'подписался(ась)';
      case 'mention':
        return 'упомянул(а)';
      default:
        return 'взаимодействовал(а)';
    }
  }

  // 🔥 УДОБНЫЕ ПРОВЕРКИ
  bool get isLike => type == 'like';

  bool get isComment => type == 'comment';

  bool get isCommentReply => type == 'comment_reply';

  bool get isRepost => type == 'repost';

  bool get isFollow => type == 'follow';

  bool get isMention => type == 'mention';

  bool get hasEntity => entityId != null && entityId!.isNotEmpty;

  String get displayMessage {
    if (message.isNotEmpty) return message;

    final username = fromUser.username.isNotEmpty
        ? fromUser.username
        : 'Пользователь';

    return '$username $actionText';
  }

  // 🔥 ДОПОЛНИТЕЛЬНЫЕ УТИЛИТЫ
  bool get isPostLike => isLike && entityType == 'post';

  bool get isCommentLike => isLike && entityType == 'comment';

  bool get canNavigateToEntity =>
      hasEntity && (isLike || isComment || isCommentReply || isRepost);

  String? get navigateToEntityId {
    if (!hasEntity) return null;
    return entityId;
  }

  String get navigateToEntityType {
    if (!hasEntity) return '';

    if (isLike || isRepost) return 'post';
    if (isComment || isCommentReply) return 'comment';
    return '';
  }

  @override
  List<Object?> get props => [
    id,
    type,
    entityType,
    entityId,
    fromUser,
    message,
    isRead,
    createdAt,
  ];

  FeedNotification copyWith({
    String? id,
    String? type,
    String? entityType,
    String? entityId,
    User? fromUser,
    String? message,
    bool? isRead,
    DateTime? createdAt,
    Map<String, dynamic>? extraData,
  }) {
    return FeedNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      fromUser: fromUser ?? this.fromUser,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      extraData: extraData ?? this.extraData,
    );
  }

  FeedNotification markAsRead() {
    return copyWith(isRead: true);
  }

  static final FeedNotification empty = FeedNotification(
    id: '',
    type: 'unknown',
    fromUser: User.empty,
    message: '',
    isRead: false,
    createdAt: DateTime.now(),
  );

  // 🔥 ДЛЯ ТЕСТИРОВАНИЯ И РАЗРАБОТКИ
  static FeedNotification createTest({
    String type = 'like',
    String entityType = 'post',
    String? entityId,
    bool isRead = false,
    int minutesAgo = 5,
    User? user,
  }) {
    final now = DateTime.now();
    final createdAt = now.subtract(Duration(minutes: minutesAgo));

    return FeedNotification(
      id: 'test_${DateTime.now().millisecondsSinceEpoch}',
      type: type,
      entityType: entityType,
      entityId: entityId ?? (type == 'follow' ? null : 'post_123'),
      fromUser:
          user ??
          User(
            id: 'user_456',
            username: 'test_user',
            email: null,
            role: 'user',
            createdAt: DateTime.now(),
          ),
      message: getTestMessage(type, user?.username ?? 'Пользователь'),
      isRead: isRead,
      createdAt: createdAt,
    );
  }

  static String getTestMessage(String type, String username) {
    switch (type) {
      case 'like':
        return '$username лайкнул(а) ваш пост';
      case 'comment':
        return '$username прокомментировал(а) ваш пост';
      case 'comment_reply':
        return '$username ответил(а) на ваш комментарий';
      case 'repost':
        return '$username сделал(а) репост вашего поста';
      case 'follow':
        return '$username подписался(ась) на вас';
      default:
        return '$username взаимодействовал(а) с вами';
    }
  }

  static List<FeedNotification> createTestList() {
    final testUser = User(
      id: 'user_456',
      username: 'test_user',
      email: null,
      role: 'user',
      createdAt: DateTime.now(),
    );

    return [
      createTest(type: 'like', isRead: false, minutesAgo: 2, user: testUser),
      createTest(
        type: 'comment',
        isRead: false,
        minutesAgo: 10,
        user: testUser,
      ),
      createTest(
        type: 'comment_reply',
        isRead: true,
        minutesAgo: 30,
        user: testUser,
      ),
      createTest(type: 'repost', isRead: false, minutesAgo: 45, user: testUser),
      createTest(type: 'follow', isRead: false, minutesAgo: 60, user: testUser),
      createTest(
        type: 'like',
        isRead: true,
        minutesAgo: 90,
        user: testUser,
        entityType: 'comment',
      ),
    ];
  }

  // 🔥 ПРИМЕР СОЗДАНИЯ УВЕДОМЛЕНИЙ ИЗ БЭКЕНДНЫХ ДАННЫХ
  static FeedNotification createFromBackendData({
    required String id,
    required String type,
    required String fromUserId,
    required String fromUsername,
    String? entityType,
    String? entityId,
    String? message,
    bool isRead = false,
    DateTime? createdAt,
  }) {
    return FeedNotification(
      id: id,
      type: type,
      entityType: entityType,
      entityId: entityId,
      fromUser: User(
        id: fromUserId,
        username: fromUsername,
        email: null,
        role: 'user',
        createdAt: DateTime.now(),
      ),
      message: message ?? getTestMessage(type, fromUsername),
      isRead: isRead,
      createdAt: createdAt ?? DateTime.now(),
    );
  }
}
