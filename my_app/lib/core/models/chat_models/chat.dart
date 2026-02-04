// lib/core/models/chat_models/chat.dart - ПОЛНОСТЬЮ ИСПРАВЛЕННАЯ ВЕРСИЯ
import 'package:equatable/equatable.dart';
import '../user_model.dart';

class Chat extends Equatable {
  final String id;
  final String name;
  final String type;
  final String? avatarUrl;
  final String? description;
  final String createdBy;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? lastMessageAt;
  final String? lastMessagePreview;
  final String? lastMessageSender;
  final String userRole;
  final DateTime? joinedAt;
  final DateTime? lastReadAt;
  final bool isPublic;
  final int maxMembers;
  final Map<String, dynamic>? settings;
  final int participantsCount;
  final int unreadCount;
  final String? category;
  final List<String>? tags;
  final bool isMember;

  // НОВОЕ: Поле для собеседника в приватном чате
  final User? privateChatPartner;

  // НОВОЕ: Статус и активность
  final bool isActive;
  final bool isArchived;
  final bool isPinned;
  final bool isMuted;
  final DateTime? mutedUntil;

  // НОВОЕ: Для каналов
  final String? channelLink;
  final bool isFeatured;
  final bool isVerified;
  final bool canMembersPost;
  final bool postApprovalRequired;
  final bool allowComments;
  final bool showSubscriberCount;

  // НОВОЕ: Кросс-постинг и модерация
  final bool allowCrossPosting;
  final bool crossPostingRequiresApproval;
  final int maxCrossPostsPerDay;
  final bool requireMemberVerification;
  final bool isSlowModeEnabled;
  final int slowModeInterval;

  // НОВОЕ: Статистика
  final int messageCount;
  final int mediaCount;
  final int fileCount;
  final int pinnedMessagesCount;
  final int crossPostsCount;
  final int todayMessagesCount;
  final DateTime? lastActivityAt;

  // НОВОЕ: Метаданные
  final Map<String, dynamic>? metadata;
  final List<String>? adminIds;
  final List<String>? moderatorIds;
  final String? welcomeMessage;
  final String? rules;

  const Chat({
    required this.id,
    required this.name,
    required this.type,
    this.avatarUrl,
    this.description,
    required this.createdBy,
    required this.createdAt,
    this.updatedAt,
    this.lastMessageAt,
    this.lastMessagePreview,
    this.lastMessageSender,
    required this.userRole,
    this.joinedAt,
    this.lastReadAt,
    this.isPublic = false,
    this.maxMembers = 100,
    this.settings,
    this.participantsCount = 0,
    this.unreadCount = 0,
    this.category,
    this.tags,
    this.isMember = false,

    // НОВОЕ: Собеседник для приватных чатов
    this.privateChatPartner,

    // НОВОЕ: Инициализация новых полей
    this.isActive = true,
    this.isArchived = false,
    this.isPinned = false,
    this.isMuted = false,
    this.mutedUntil,

    this.channelLink,
    this.isFeatured = false,
    this.isVerified = false,
    this.canMembersPost = false,
    this.postApprovalRequired = false,
    this.allowComments = true,
    this.showSubscriberCount = true,

    this.allowCrossPosting = false,
    this.crossPostingRequiresApproval = true,
    this.maxCrossPostsPerDay = 5,
    this.requireMemberVerification = false,
    this.isSlowModeEnabled = false,
    this.slowModeInterval = 30,

    this.messageCount = 0,
    this.mediaCount = 0,
    this.fileCount = 0,
    this.pinnedMessagesCount = 0,
    this.crossPostsCount = 0,
    this.todayMessagesCount = 0,
    this.lastActivityAt,

    this.metadata = const {},
    this.adminIds,
    this.moderatorIds,
    this.welcomeMessage,
    this.rules,
  });

  // Фабричный метод для создания из JSON
  factory Chat.fromJson(Map<String, dynamic> json, {User? currentUser}) {
    // Helper функция для правильной обработки nullable строк
    String? parseStringOrNull(dynamic value) {
      if (value == null) return null;

      final stringValue = value.toString().trim();

      // Проверяем все возможные варианты "null" или пустых значений
      if (stringValue.isEmpty ||
          stringValue.toLowerCase() == 'null' ||
          stringValue == '""' ||
          stringValue == "''" ||
          stringValue == '{}' ||
          stringValue == '[]') {
        return null;
      }

      return stringValue;
    }

    User? privateChatPartner;

    // ✅ ИСПРАВЛЕНО: Извлекаем данные из объекта last_message
    String? lastMessagePreview;
    String? lastMessageSender;
    DateTime? lastMessageAt;

    // Получаем время из прямого поля или из объекта last_message
    lastMessageAt = json['last_message_at'] != null
        ? DateTime.parse(json['last_message_at'] as String)
        : null;

    // ✅ ВАЖНОЕ ИСПРАВЛЕНИЕ: Извлекаем из объекта last_message
    if (json['last_message'] != null && json['last_message'] is Map) {
      final lastMessage = json['last_message'] as Map<String, dynamic>;

      // Получаем текст сообщения
      final messageContent = parseStringOrNull(lastMessage['content']);
      if (messageContent != null && messageContent.isNotEmpty) {
        lastMessagePreview = messageContent;
      }

      // Получаем отправителя
      final senderUsername = parseStringOrNull(lastMessage['sender_username']);
      if (senderUsername != null && senderUsername.isNotEmpty) {
        lastMessageSender = senderUsername;
      } else {
        // Если нет username, используем sender_id как fallback
        final senderId = parseStringOrNull(lastMessage['sender_id']);
        if (senderId != null) {
          lastMessageSender = senderId;
        }
      }

      // Получаем время сообщения, если нет в основном поле
      final messageCreatedAt = lastMessage['created_at']?.toString();
      if (messageCreatedAt != null &&
          messageCreatedAt.isNotEmpty &&
          lastMessageAt == null) {
        try {
          lastMessageAt = DateTime.parse(messageCreatedAt);
        } catch (e) {
          print('⚠️ Error parsing last_message.created_at: $e');
        }
      }
    }

    // Отладка
    print('🔍 Chat.fromJson parsing for ${json['name']}:');
    print('   raw last_message object: ${json['last_message']}');
    print('   parsed lastMessagePreview: "$lastMessagePreview"');
    print('   parsed lastMessageSender: "$lastMessageSender"');
    print('   parsed lastMessageAt: $lastMessageAt');

    // Пытаемся распарсить собеседника, если это приватный чат
    if (json['type'] == 'private') {
      if (json['private_chat_partner'] != null) {
        try {
          privateChatPartner = User.fromJson(json['private_chat_partner']);
        } catch (e) {
          print('⚠️ Ошибка парсинга собеседника из private_chat_partner: $e');
        }
      }

      // Также проверяем поле other_user для приватных чатов
      if (privateChatPartner == null && json['other_user'] != null) {
        try {
          privateChatPartner = User.fromJson(json['other_user']);
        } catch (e) {
          print('⚠️ Ошибка парсинга собеседника из other_user: $e');
        }
      }

      // Также проверяем в participants, если собеседника нет в основном поле
      if (privateChatPartner == null &&
          json['participants'] != null &&
          currentUser != null) {
        try {
          final participants = (json['participants'] as List)
              .map((item) => User.fromJson(item))
              .toList();
          // Находим собеседника (всех кроме текущего пользователя)
          final partners = participants
              .where((user) => user.id != currentUser.id)
              .toList();
          if (partners.isNotEmpty) {
            privateChatPartner = partners.first;
          }
        } catch (e) {
          print('⚠️ Ошибка парсинга собеседника из participants: $e');
        }
      }
    }

    return Chat(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? 'private',
      avatarUrl: parseStringOrNull(json['avatar_url']),
      description: parseStringOrNull(json['description']),
      createdBy: json['created_by']?.toString() ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      // ✅ ИСПРАВЛЕНО: Используем извлеченные данные
      lastMessageAt: lastMessageAt,
      lastMessagePreview: lastMessagePreview,
      lastMessageSender: lastMessageSender,
      userRole: json['user_role']?.toString() ?? 'member',
      joinedAt: json['joined_at'] != null
          ? DateTime.parse(json['joined_at'] as String)
          : null,
      lastReadAt: json['last_read_at'] != null
          ? DateTime.parse(json['last_read_at'] as String)
          : null,
      isPublic: json['is_public'] ?? false,
      maxMembers: json['max_members'] ?? 100,
      settings: json['settings'] != null
          ? Map<String, dynamic>.from(json['settings'])
          : null,
      participantsCount: json['participants_count'] ?? 0,
      unreadCount: json['unread_count'] ?? 0,
      category: parseStringOrNull(json['category']),
      tags: json['tags'] != null ? List<String>.from(json['tags']) : null,
      isMember: json['is_member'] ?? false,

      // Собеседник
      privateChatPartner: privateChatPartner,

      isActive: json['is_active'] ?? true,
      isArchived: json['is_archived'] ?? false,
      isPinned: json['is_pinned'] ?? false,
      isMuted: json['is_muted'] ?? false,
      mutedUntil: json['muted_until'] != null
          ? DateTime.parse(json['muted_until'] as String)
          : null,

      channelLink: parseStringOrNull(json['channel_link']),
      isFeatured: json['is_featured'] ?? false,
      isVerified: json['is_verified'] ?? false,
      canMembersPost: json['can_members_post'] ?? false,
      postApprovalRequired: json['post_approval_required'] ?? false,
      allowComments: json['allow_comments'] ?? true,
      showSubscriberCount: json['show_subscriber_count'] ?? true,

      allowCrossPosting: json['allow_cross_posting'] ?? false,
      crossPostingRequiresApproval:
          json['cross_posting_requires_approval'] ?? true,
      maxCrossPostsPerDay: json['max_cross_posts_per_day'] ?? 5,
      requireMemberVerification: json['require_member_verification'] ?? false,
      isSlowModeEnabled: json['is_slow_mode_enabled'] ?? false,
      slowModeInterval: json['slow_mode_interval'] ?? 30,

      messageCount: json['message_count'] ?? 0,
      mediaCount: json['media_count'] ?? 0,
      fileCount: json['file_count'] ?? 0,
      pinnedMessagesCount: json['pinned_messages_count'] ?? 0,
      crossPostsCount: json['cross_posts_count'] ?? 0,
      todayMessagesCount: json['today_messages_count'] ?? 0,
      lastActivityAt: json['last_activity_at'] != null
          ? DateTime.parse(json['last_activity_at'] as String)
          : null,

      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'])
          : const {},
      adminIds: json['admin_ids'] != null
          ? List<String>.from(json['admin_ids'])
          : null,
      moderatorIds: json['moderator_ids'] != null
          ? List<String>.from(json['moderator_ids'])
          : null,
      welcomeMessage: parseStringOrNull(json['welcome_message']),
      rules: parseStringOrNull(json['rules']),
    );
  }

  // ✅ НОВЫЕ ГЕТТЕРЫ ДЛЯ БЕЗОПАСНОГО ДОСТУПА
  String? get safeLastMessagePreview {
    if (lastMessagePreview == null) return null;

    final trimmed = lastMessagePreview!.trim();

    // Проверяем все возможные варианты "пустых" значений
    if (trimmed.isEmpty ||
        trimmed.toLowerCase() == 'null' ||
        trimmed == '""' ||
        trimmed == "''") {
      return null;
    }

    return trimmed;
  }

  String? get safeLastMessageSender {
    if (lastMessageSender == null) return null;

    final trimmed = lastMessageSender!.trim();

    if (trimmed.isEmpty ||
        trimmed.toLowerCase() == 'null' ||
        trimmed == '""' ||
        trimmed == "''") {
      return null;
    }

    return trimmed;
  }

  // ✅ НОВЫЙ МЕТОД: Получить текст для отображения последнего сообщения
  String get displayLastMessage {
    final safePreview = safeLastMessagePreview;
    final safeSender = safeLastMessageSender;

    if (safePreview != null && safePreview.isNotEmpty) {
      return safeSender != null ? '$safeSender: $safePreview' : safePreview;
    }

    if (lastMessageAt != null) {
      final timeString = _formatLastMessageTime();
      return safeSender != null
          ? '$safeSender • $timeString'
          : 'Сообщение $timeString';
    }

    if (type == 'private') {
      return privateChatPartner != null
          ? 'Приватный чат с ${privateChatPartner!.displayName}'
          : 'Приватный чат';
    } else if (type == 'group') {
      return 'Группа • $participantsCount участников';
    } else if (type == 'channel') {
      return 'Канал • $participantsCount подписчиков';
    }

    return 'Начните общение';
  }

  String _formatLastMessageTime() {
    if (lastMessageAt == null) return '';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (lastMessageAt!.isAfter(today)) {
      return '${lastMessageAt!.hour.toString().padLeft(2, '0')}:${lastMessageAt!.minute.toString().padLeft(2, '0')}';
    } else if (lastMessageAt!.isAfter(yesterday)) {
      return 'Вчера';
    } else if (lastMessageAt!.year == now.year) {
      return '${lastMessageAt!.day.toString().padLeft(2, '0')}.${lastMessageAt!.month.toString().padLeft(2, '0')}';
    } else {
      return '${lastMessageAt!.day.toString().padLeft(2, '0')}.${lastMessageAt!.month.toString().padLeft(2, '0')}.${lastMessageAt!.year.toString().substring(2)}';
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'avatar_url': avatarUrl,
    'description': description,
    'created_by': createdBy,
    'created_at': createdAt.toIso8601String(),
    if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    if (lastMessageAt != null)
      'last_message_at': lastMessageAt!.toIso8601String(),
    if (lastMessagePreview != null) 'last_message_preview': lastMessagePreview,
    if (lastMessageSender != null) 'last_message_sender': lastMessageSender,
    'user_role': userRole,
    if (joinedAt != null) 'joined_at': joinedAt!.toIso8601String(),
    if (lastReadAt != null) 'last_read_at': lastReadAt!.toIso8601String(),
    'is_public': isPublic,
    'max_members': maxMembers,
    if (settings != null && settings!.isNotEmpty) 'settings': settings,
    'participants_count': participantsCount,
    'unread_count': unreadCount,
    if (category != null) 'category': category,
    if (tags != null && tags!.isNotEmpty) 'tags': tags,
    'is_member': isMember,

    // НОВОЕ: Сериализация собеседника
    if (privateChatPartner != null)
      'private_chat_partner': privateChatPartner!.toJson(),

    // НОВОЕ: Сериализация новых полей
    'is_active': isActive,
    'is_archived': isArchived,
    'is_pinned': isPinned,
    'is_muted': isMuted,
    if (mutedUntil != null) 'muted_until': mutedUntil!.toIso8601String(),

    if (channelLink != null) 'channel_link': channelLink,
    'is_featured': isFeatured,
    'is_verified': isVerified,
    'can_members_post': canMembersPost,
    'post_approval_required': postApprovalRequired,
    'allow_comments': allowComments,
    'show_subscriber_count': showSubscriberCount,

    'allow_cross_posting': allowCrossPosting,
    'cross_posting_requires_approval': crossPostingRequiresApproval,
    'max_cross_posts_per_day': maxCrossPostsPerDay,
    'require_member_verification': requireMemberVerification,
    'is_slow_mode_enabled': isSlowModeEnabled,
    'slow_mode_interval': slowModeInterval,

    'message_count': messageCount,
    'media_count': mediaCount,
    'file_count': fileCount,
    'pinned_messages_count': pinnedMessagesCount,
    'cross_posts_count': crossPostsCount,
    'today_messages_count': todayMessagesCount,
    if (lastActivityAt != null)
      'last_activity_at': lastActivityAt!.toIso8601String(),

    'metadata': metadata,
    if (adminIds != null && adminIds!.isNotEmpty) 'admin_ids': adminIds,
    if (moderatorIds != null && moderatorIds!.isNotEmpty)
      'moderator_ids': moderatorIds,
    if (welcomeMessage != null) 'welcome_message': welcomeMessage,
    if (rules != null) 'rules': rules,
  };

  // ========== ГЕТТЕРЫ ==========

  // Основные типы
  bool get isPrivate => type == 'private';

  bool get isGroup => type == 'group';

  bool get isChannel => type == 'channel';

  bool get isDirect => isPrivate;

  bool get isPublicChat => isPublic;

  // НОВОЕ: Геттер для отображаемого имени
  String get displayName {
    if (isPrivate && privateChatPartner != null) {
      return privateChatPartner!.displayName;
    }
    return name;
  }

  // НОВОЕ: Геттер для отображаемой аватарки
  String? get displayAvatarUrl {
    if (isPrivate && privateChatPartner != null) {
      return privateChatPartner!.avatarUrl;
    }
    return avatarUrl;
  }

  // НОВОЕ: Онлайн статус для приватных чатов
  bool get isOnline {
    if (isPrivate && privateChatPartner != null) {
      return privateChatPartner!.isOnline ?? false;
    }
    return false;
  }

  // НОВОЕ: Username собеседника
  String get partnerUsername {
    if (isPrivate && privateChatPartner != null) {
      return privateChatPartner!.username;
    }
    return '';
  }

  // Статусы
  bool get hasUnread => unreadCount > 0;

  bool get isUnread => unreadCount > 0;

  bool get isRead => unreadCount == 0;

  // Роли пользователя
  bool get isOwner => userRole == 'owner';

  bool get isAdmin => userRole == 'admin';

  bool get isModerator => userRole == 'moderator';

  bool get isRegularMember => userRole == 'member';

  // Права доступа
  bool get canJoin => isPublic && !isMember && !isArchived;

  bool get canLeave => isMember && !isOwner;

  bool get canEdit => isOwner || isAdmin;

  bool get canAddMembers => isOwner || isAdmin;

  bool get canRemoveMembers => isOwner || isAdmin;

  bool get canDelete => isOwner;

  bool get canPin => isOwner || isAdmin || isModerator;

  bool get canMute => isOwner || isAdmin || isModerator;

  bool get canBan => isOwner || isAdmin || isModerator;

  // Права для каналов
  bool get canPost => isChannel
      ? (isOwner || isAdmin || (canMembersPost && isMember))
      : (isOwner || isAdmin || isModerator || isMember);

  bool get canCrossPost => isChannel && allowCrossPosting && isMember;

  bool get crossPostNeedsApproval =>
      crossPostingRequiresApproval && !(isOwner || isAdmin);

  // Просмотр
  bool get canViewMembers => isMember || isPublic;

  bool get canViewMedia => isMember || isPublic;

  bool get canViewFiles => isMember || isPublic;

  bool get canViewStats => isOwner || isAdmin;

  // Статистика и анализ
  bool get hasMedia => mediaCount > 0;

  bool get hasFiles => fileCount > 0;

  bool get hasPinnedMessages => pinnedMessagesCount > 0;

  bool get hasCrossPosts => crossPostsCount > 0;

  bool get isActiveToday => todayMessagesCount > 0;

  bool get isPopular => participantsCount >= 100;

  bool get isNew =>
      createdAt.isAfter(DateTime.now().subtract(const Duration(days: 7)));

  // Ограничения
  bool get isFull => maxMembers > 0 && participantsCount >= maxMembers;

  double get membershipPercentage =>
      maxMembers > 0 ? (participantsCount / maxMembers) * 100 : 0;

  bool get needsVerification =>
      requireMemberVerification && !(isOwner || isAdmin || isModerator);

  bool get isSlowMode => isSlowModeEnabled;

  int get slowModeSeconds => slowModeInterval;

  // ДОБАВЛЕННЫЕ ГЕТТЕРЫ для исправления ошибок:
  bool get isValid =>
      id.isNotEmpty && id != '0' && id != 'null' && name.isNotEmpty;

  bool get isDeleted => !isActive;

  bool get canBeForwarded => true; // TODO: Реализовать логику
  bool get canReact => true; // TODO: Реализовать логику

  // UI Helpers (старый метод, оставлен для обратной совместимости)
  String get lastMessagePreviewForUI {
    final preview = safeLastMessagePreview;
    final sender = safeLastMessageSender;

    if (preview != null && preview.isNotEmpty) {
      return sender != null ? '$sender: $preview' : preview;
    }

    if (hasUnread) {
      return 'Новые сообщения: $unreadCount';
    }

    if (isChannel && lastMessageAt != null) {
      return 'Канал обновлен';
    }

    return 'Нет сообщений';
  }

  String get badgeText {
    if (unreadCount > 99) return '99+';
    if (unreadCount > 0) return unreadCount.toString();
    return '';
  }

  // НОВОЕ: Полное имя для отображения
  String get fullDisplayName {
    if (isPrivate && privateChatPartner != null) {
      return privateChatPartner!.displayName;
    }
    return name;
  }

  // ========== МЕТОДЫ КОПИРОВАНИЯ ==========

  Chat copyWith({
    String? id,
    String? name,
    String? type,
    String? avatarUrl,
    String? description,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastMessageAt,
    String? lastMessagePreview,
    String? lastMessageSender,
    String? userRole,
    DateTime? joinedAt,
    DateTime? lastReadAt,
    bool? isPublic,
    int? maxMembers,
    Map<String, dynamic>? settings,
    int? participantsCount,
    int? unreadCount,
    String? category,
    List<String>? tags,
    bool? isMember,

    // НОВОЕ: Собеседник
    User? privateChatPartner,

    // НОВОЕ: Новые поля
    bool? isActive,
    bool? isArchived,
    bool? isPinned,
    bool? isMuted,
    DateTime? mutedUntil,

    String? channelLink,
    bool? isFeatured,
    bool? isVerified,
    bool? canMembersPost,
    bool? postApprovalRequired,
    bool? allowComments,
    bool? showSubscriberCount,

    bool? allowCrossPosting,
    bool? crossPostingRequiresApproval,
    int? maxCrossPostsPerDay,
    bool? requireMemberVerification,
    bool? isSlowModeEnabled,
    int? slowModeInterval,

    int? messageCount,
    int? mediaCount,
    int? fileCount,
    int? pinnedMessagesCount,
    int? crossPostsCount,
    int? todayMessagesCount,
    DateTime? lastActivityAt,

    Map<String, dynamic>? metadata,
    List<String>? adminIds,
    List<String>? moderatorIds,
    String? welcomeMessage,
    String? rules,
  }) {
    return Chat(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      description: description ?? this.description,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastMessageSender: lastMessageSender ?? this.lastMessageSender,
      userRole: userRole ?? this.userRole,
      joinedAt: joinedAt ?? this.joinedAt,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      isPublic: isPublic ?? this.isPublic,
      maxMembers: maxMembers ?? this.maxMembers,
      settings: settings ?? this.settings,
      participantsCount: participantsCount ?? this.participantsCount,
      unreadCount: unreadCount ?? this.unreadCount,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      isMember: isMember ?? this.isMember,

      // НОВОЕ: Копирование собеседника
      privateChatPartner: privateChatPartner ?? this.privateChatPartner,

      // НОВОЕ: Копирование новых полей
      isActive: isActive ?? this.isActive,
      isArchived: isArchived ?? this.isArchived,
      isPinned: isPinned ?? this.isPinned,
      isMuted: isMuted ?? this.isMuted,
      mutedUntil: mutedUntil ?? this.mutedUntil,

      channelLink: channelLink ?? this.channelLink,
      isFeatured: isFeatured ?? this.isFeatured,
      isVerified: isVerified ?? this.isVerified,
      canMembersPost: canMembersPost ?? this.canMembersPost,
      postApprovalRequired: postApprovalRequired ?? this.postApprovalRequired,
      allowComments: allowComments ?? this.allowComments,
      showSubscriberCount: showSubscriberCount ?? this.showSubscriberCount,

      allowCrossPosting: allowCrossPosting ?? this.allowCrossPosting,
      crossPostingRequiresApproval:
          crossPostingRequiresApproval ?? this.crossPostingRequiresApproval,
      maxCrossPostsPerDay: maxCrossPostsPerDay ?? this.maxCrossPostsPerDay,
      requireMemberVerification:
          requireMemberVerification ?? this.requireMemberVerification,
      isSlowModeEnabled: isSlowModeEnabled ?? this.isSlowModeEnabled,
      slowModeInterval: slowModeInterval ?? this.slowModeInterval,

      messageCount: messageCount ?? this.messageCount,
      mediaCount: mediaCount ?? this.mediaCount,
      fileCount: fileCount ?? this.fileCount,
      pinnedMessagesCount: pinnedMessagesCount ?? this.pinnedMessagesCount,
      crossPostsCount: crossPostsCount ?? this.crossPostsCount,
      todayMessagesCount: todayMessagesCount ?? this.todayMessagesCount,
      lastActivityAt: lastActivityAt ?? this.lastActivityAt,

      metadata: metadata ?? this.metadata,
      adminIds: adminIds ?? this.adminIds,
      moderatorIds: moderatorIds ?? this.moderatorIds,
      welcomeMessage: welcomeMessage ?? this.welcomeMessage,
      rules: rules ?? this.rules,
    );
  }

  // Специальные методы копирования с обновлением собеседника
  Chat withPartner(User partner) {
    return copyWith(
      privateChatPartner: partner,
      name: partner.displayName,
      avatarUrl: partner.avatarUrl,
    );
  }

  // Специальные методы копирования
  Chat markAsRead() {
    return copyWith(unreadCount: 0, lastReadAt: DateTime.now());
  }

  Chat markAsUnread({int count = 1}) {
    return copyWith(unreadCount: unreadCount + count, lastReadAt: lastReadAt);
  }

  Chat updateLastMessage({
    required String preview,
    required String sender,
    DateTime? timestamp,
  }) {
    return copyWith(
      lastMessageAt: timestamp ?? DateTime.now(),
      lastMessagePreview: preview,
      lastMessageSender: sender,
      todayMessagesCount: todayMessagesCount + 1,
      lastActivityAt: DateTime.now(),
    );
  }

  Chat join() {
    return copyWith(
      isMember: true,
      joinedAt: DateTime.now(),
      participantsCount: participantsCount + 1,
    );
  }

  Chat leave() {
    return copyWith(
      isMember: false,
      joinedAt: null,
      participantsCount: participantsCount > 0 ? participantsCount - 1 : 0,
    );
  }

  Chat mute({DateTime? until}) {
    return copyWith(isMuted: true, mutedUntil: until);
  }

  Chat unmute() {
    return copyWith(isMuted: false, mutedUntil: null);
  }

  Chat pin() {
    return copyWith(isPinned: true);
  }

  Chat unpin() {
    return copyWith(isPinned: false);
  }

  Chat archive() {
    return copyWith(isArchived: true, isActive: false);
  }

  Chat unarchive() {
    return copyWith(isArchived: false, isActive: true);
  }

  Chat addCrossPost() {
    return copyWith(crossPostsCount: crossPostsCount + 1);
  }

  Chat addPinnedMessage() {
    return copyWith(pinnedMessagesCount: pinnedMessagesCount + 1);
  }

  Chat removePinnedMessage() {
    return copyWith(
      pinnedMessagesCount: pinnedMessagesCount > 0
          ? pinnedMessagesCount - 1
          : 0,
    );
  }

  // ========== ФАБРИКИ ==========

  // Пустой чат
  static Chat get empty => Chat(
    id: '',
    name: '',
    type: 'private',
    createdBy: '',
    createdAt: DateTime.now(),
    userRole: 'member',
    isPublic: false,
  );

  // Чаты по умолчанию
  static Chat private({
    required String id,
    required String name,
    required String createdBy,
    String? avatarUrl,
    String? description,
    User? partner,
  }) {
    return Chat(
      id: id,
      name: name,
      type: 'private',
      avatarUrl: avatarUrl,
      description: description,
      createdBy: createdBy,
      createdAt: DateTime.now(),
      userRole: 'member',
      isPublic: false,
      maxMembers: 2,
      privateChatPartner: partner,
    );
  }

  static Chat group({
    required String id,
    required String name,
    required String createdBy,
    String? avatarUrl,
    String? description,
    bool isPublic = false,
    int maxMembers = 100,
  }) {
    return Chat(
      id: id,
      name: name,
      type: 'group',
      avatarUrl: avatarUrl,
      description: description,
      createdBy: createdBy,
      createdAt: DateTime.now(),
      userRole: 'owner',
      isPublic: isPublic,
      maxMembers: maxMembers,
    );
  }

  static Chat channel({
    required String id,
    required String name,
    required String createdBy,
    String? avatarUrl,
    String? description,
    String? channelLink,
    bool isPublic = true,
    int maxMembers = 10000,
  }) {
    return Chat(
      id: id,
      name: name,
      type: 'channel',
      avatarUrl: avatarUrl,
      description: description,
      createdBy: createdBy,
      createdAt: DateTime.now(),
      userRole: 'owner',
      isPublic: isPublic,
      maxMembers: maxMembers,
      channelLink: channelLink,
      allowCrossPosting: true,
      canMembersPost: false,
      showSubscriberCount: true,
    );
  }

  // НОВОЕ: Фабрика для создания приватного чата с собеседником
  static Chat privateWithPartner({
    required String id,
    required User partner,
    required String createdBy,
  }) {
    return Chat(
      id: id,
      name: partner.displayName,
      type: 'private',
      avatarUrl: partner.avatarUrl,
      createdBy: createdBy,
      createdAt: DateTime.now(),
      userRole: 'member',
      isPublic: false,
      maxMembers: 2,
      privateChatPartner: partner,
      participantsCount: 2,
      isMember: true,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    type,
    createdBy,
    createdAt,
    isPublic,
    isMember,
    participantsCount,
    unreadCount,
    userRole,
    isActive,
    isArchived,
    isPinned,
    isMuted,
    isChannel,
    isFeatured,
    isVerified,
    allowCrossPosting,
    messageCount,
    crossPostsCount,
    pinnedMessagesCount,
    privateChatPartner, // Добавляем в props
  ];

  @override
  String toString() {
    final partnerName = isPrivate && privateChatPartner != null
        ? ' с ${privateChatPartner!.displayName}'
        : '';
    return 'Chat(id: $id, name: "$displayName", type: $type$partnerName, '
        'members: $participantsCount/$maxMembers, unread: $unreadCount, '
        'role: $userRole, channel: $isChannel, '
        'lastMessage: "$safeLastMessagePreview", '
        'crossPosts: $crossPostsCount, pinned: $pinnedMessagesCount)';
  }
}
