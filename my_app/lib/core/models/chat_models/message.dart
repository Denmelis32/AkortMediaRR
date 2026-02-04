// lib/core/models/chat_models/message.dart - ПОЛНОСТЬЮ ОБНОВЛЕННАЯ
import 'package:equatable/equatable.dart';
import '../user_model.dart';

class Message extends Equatable {
  final String id;
  final String chatId;
  final User sender;
  final String content;
  final String messageType;
  final String? fileUrl;
  final String? fileName;
  final int? fileSize;
  final String? fileMimeType;
  final String? thumbnailUrl;
  final int? imageWidth;
  final int? imageHeight;
  final String? replyTo;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final String status;
  final DateTime? readAt;
  final bool isMine;
  final bool edited;
  final bool deleted;

  bool get isDeleted => deleted;

  // НОВОЕ ДЛЯ СТАТУСОВ ПРОЧТЕНИЯ:
  final bool isReadByCurrentUser; // ✅ Текущий пользователь прочитал
  final List<String> readByUserIds; // ✅ Кто прочитал (ID пользователей)
  final DateTime? lastReadAt; // ✅ Когда прочитано последним
  final Map<String, DateTime?> readByUsersWithTime; // ✅ Кто и когда прочитал

  // Реакции
  final Map<String, dynamic> reactionsData;
  final List<String>? reactions;
  final int? reactionsCount;

  // Пин/кросс-постинг
  final bool isPinned;
  final DateTime? pinnedAt;
  final String? pinnedBy;
  final String? pinReason;

  final bool isCrossPosted;
  final String? crossPostId;
  final String? feedPostId;
  final DateTime? crossPostedAt;
  final Map<String, dynamic>? crossPostMetadata;

  // Дополнительные поля
  final String? forwardFromChatId;
  final String? forwardFromMessageId;
  final Map<String, dynamic>? metadata;
  final bool isEncrypted;
  final String? encryptionKeyId;

  const Message({
    required this.id,
    required this.chatId,
    required this.sender,
    required this.content,
    this.messageType = 'text',
    this.fileUrl,
    this.fileName,
    this.fileSize,
    this.fileMimeType,
    this.thumbnailUrl,
    this.imageWidth,
    this.imageHeight,
    this.replyTo,
    required this.createdAt,
    this.updatedAt,
    this.deletedAt,
    this.status = 'sent',
    this.readAt,
    required this.isMine,
    this.edited = false,
    this.deleted = false,

    // НОВОЕ: Инициализация полей статусов прочтения
    this.isReadByCurrentUser = false,
    this.readByUserIds = const [],
    this.lastReadAt,
    this.readByUsersWithTime = const {},

    this.reactionsData = const {},
    this.reactions,
    this.reactionsCount = 0,

    this.isPinned = false,
    this.pinnedAt,
    this.pinnedBy,
    this.pinReason,

    this.isCrossPosted = false,
    this.crossPostId,
    this.feedPostId,
    this.crossPostedAt,
    this.crossPostMetadata,

    this.forwardFromChatId,
    this.forwardFromMessageId,
    this.metadata = const {},
    this.isEncrypted = false,
    this.encryptionKeyId,
  });

  // ФАБРИЧНЫЙ МЕТОД С ОБНОВЛЕННЫМ ПАРСИНГОМ СТАТУСОВ
  factory Message.fromJson(
    Map<String, dynamic> json, {
    String? currentUserId,
    bool? isMine,
  }) {
    try {
      print('🔄 Parsing message from API:');
      print('📋 JSON keys: ${json.keys.toList()}');

      // Парсим ID сообщения
      final id = json['id']?.toString() ?? json['message_id']?.toString() ?? '';
      if (id.isEmpty) {
        throw Exception('Message ID is empty');
      }

      // Парсим ID чата
      final chatId = json['chat_id']?.toString() ?? '';

      // Парсим отправителя
      User sender;
      if (json['sender'] != null && json['sender'] is Map) {
        sender = User.fromJson(json['sender'] as Map<String, dynamic>);
      } else if (json['sender_id'] != null) {
        sender = User(
          id: json['sender_id'].toString(),
          username: 'user_${json['sender_id']}',
          firstName: '',
          lastName: '',
        );
      } else {
        sender = User.empty;
      }

      // Определяем, мое ли это сообщение
      final bool calculatedIsMine =
          isMine ?? (currentUserId != null && sender.id == currentUserId);

      // Парсим контент
      final content = json['content']?.toString() ?? '';

      // Парсим тип сообщения
      final rawMessageType =
          json['message_type']?.toString()?.toLowerCase() ?? 'text';
      String messageType = rawMessageType;

      // Парсим данные о файле
      String? fileUrl = json['file_url']?.toString();
      String? fileName = json['file_name']?.toString();
      final fileSize = json['file_size'] as int?;
      final fileMimeType = json['file_mime_type']?.toString();
      final thumbnailUrl = json['thumbnail_url']?.toString();

      // Парсим размеры изображения
      final imageWidth = json['image_width'] as int?;
      final imageHeight = json['image_height'] as int?;

      // Парсим reply_to
      final replyTo = json['reply_to']?.toString();

      // Парсим даты
      DateTime createdAt;
      try {
        createdAt = DateTime.parse(
          json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
        );
      } catch (e) {
        print('⚠️ Error parsing created_at: $e, using current time');
        createdAt = DateTime.now();
      }

      final updatedAt = json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null;
      final deletedAt = json['deleted_at'] != null
          ? DateTime.tryParse(json['deleted_at'].toString())
          : null;

      // НОВОЕ: Парсим статусы прочтения
      final readAt = json['read_at'] != null
          ? DateTime.tryParse(json['read_at'].toString())
          : null;

      // НОВОЕ: Парсим who прочитал сообщение
      List<String> readByUserIds = [];
      if (json['read_by'] != null && json['read_by'] is List) {
        readByUserIds = List<String>.from(json['read_by']);
      } else if (json['read_by_user_ids'] != null &&
          json['read_by_user_ids'] is List) {
        readByUserIds = List<String>.from(json['read_by_user_ids']);
      }

      // НОВОЕ: Парсим детальную информацию о прочтении
      Map<String, DateTime?> readByUsersWithTime = {};
      if (json['read_by_users_with_time'] != null &&
          json['read_by_users_with_time'] is Map) {
        final readData =
            json['read_by_users_with_time'] as Map<String, dynamic>;
        for (final entry in readData.entries) {
          if (entry.value != null) {
            readByUsersWithTime[entry.key] = DateTime.tryParse(
              entry.value.toString(),
            );
          }
        }
      }

      // НОВОЕ: Определяем прочитал ли текущий пользователь
      bool isReadByCurrentUser = false;
      if (currentUserId != null) {
        isReadByCurrentUser =
            readByUserIds.contains(currentUserId) ||
            readByUsersWithTime.containsKey(currentUserId) ||
            (readAt != null && calculatedIsMine);
      }

      // НОВОЕ: Определяем когда последний раз прочитано
      DateTime? lastReadAt;
      if (readByUsersWithTime.isNotEmpty) {
        final latestTime = readByUsersWithTime.values
            .where((time) => time != null)
            .fold<DateTime?>(null, (latest, current) {
              if (latest == null) return current;
              return current!.isAfter(latest) ? current : latest;
            });
        lastReadAt = latestTime;
      }

      // Парсим статус
      final status = json['status']?.toString() ?? 'sent';

      // Парсим edited и deleted
      final edited = json['edited'] as bool? ?? false;
      final deleted = json['deleted'] as bool? ?? false;

      // Парсим реакции
      Map<String, dynamic> reactionsData = {};
      if (json['reactions_data'] != null && json['reactions_data'] is Map) {
        reactionsData = Map<String, dynamic>.from(
          json['reactions_data'] as Map,
        );
      }

      final reactions = (json['reactions'] as List<dynamic>?)?.cast<String>();
      final reactionsCount = json['reactions_count'] as int? ?? 0;

      // Парсим пин
      final isPinned = json['is_pinned'] as bool? ?? false;
      final pinnedAt = json['pinned_at'] != null
          ? DateTime.tryParse(json['pinned_at'].toString())
          : null;
      final pinnedBy = json['pinned_by']?.toString();
      final pinReason = json['pin_reason']?.toString();

      // Парсим кросс-пост
      final isCrossPosted = json['is_cross_posted'] as bool? ?? false;
      final crossPostId = json['cross_post_id']?.toString();
      final feedPostId = json['feed_post_id']?.toString();
      final crossPostedAt = json['cross_posted_at'] != null
          ? DateTime.tryParse(json['cross_posted_at'].toString())
          : null;
      Map<String, dynamic>? crossPostMetadata;
      if (json['cross_post_metadata'] != null &&
          json['cross_post_metadata'] is Map) {
        crossPostMetadata = Map<String, dynamic>.from(
          json['cross_post_metadata'] as Map,
        );
      }

      // Парсим другие поля
      final forwardFromChatId = json['forward_from_chat_id']?.toString();
      final forwardFromMessageId = json['forward_from_message_id']?.toString();

      Map<String, dynamic> metadata = {};
      if (json['metadata'] != null && json['metadata'] is Map) {
        metadata = Map<String, dynamic>.from(json['metadata'] as Map);
      }

      final isEncrypted = json['is_encrypted'] as bool? ?? false;
      final encryptionKeyId = json['encryption_key_id']?.toString();

      print('✅ Successfully parsed message: $id');
      print('📊 Read by ${readByUserIds.length} users');
      print('👤 Current user read: $isReadByCurrentUser');

      return Message(
        id: id,
        chatId: chatId,
        sender: sender,
        content: content,
        messageType: messageType,
        fileUrl: fileUrl,
        fileName: fileName,
        fileSize: fileSize,
        fileMimeType: fileMimeType,
        thumbnailUrl: thumbnailUrl,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
        replyTo: replyTo,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
        status: status,
        readAt: readAt,
        isMine: calculatedIsMine,
        edited: edited,
        deleted: deleted,

        // НОВОЕ: Передаем статусы прочтения
        isReadByCurrentUser: isReadByCurrentUser,
        readByUserIds: readByUserIds,
        lastReadAt: lastReadAt,
        readByUsersWithTime: readByUsersWithTime,

        reactionsData: reactionsData,
        reactions: reactions,
        reactionsCount: reactionsCount,

        isPinned: isPinned,
        pinnedAt: pinnedAt,
        pinnedBy: pinnedBy,
        pinReason: pinReason,

        isCrossPosted: isCrossPosted,
        crossPostId: crossPostId,
        feedPostId: feedPostId,
        crossPostedAt: crossPostedAt,
        crossPostMetadata: crossPostMetadata,

        forwardFromChatId: forwardFromChatId,
        forwardFromMessageId: forwardFromMessageId,
        metadata: metadata,
        isEncrypted: isEncrypted,
        encryptionKeyId: encryptionKeyId,
      );
    } catch (e, stackTrace) {
      print('❌ Error parsing message from JSON: $e');
      print('📋 JSON: $json');
      print('📋 Stack trace: $stackTrace');

      return Message(
        id:
            json['id']?.toString() ??
            'error_${DateTime.now().millisecondsSinceEpoch}',
        chatId: json['chat_id']?.toString() ?? '',
        sender: User.empty,
        content: 'Ошибка загрузки сообщения: $e',
        messageType: 'system',
        createdAt: DateTime.now(),
        isMine: false,
        isReadByCurrentUser: false,
        readByUserIds: [],
      );
    }
  }

  // Метод для парсинга списка сообщений со статусами
  static List<Message> listFromJson(
    List<dynamic> jsonList, {
    String? currentUserId,
  }) {
    try {
      print('🔄 Parsing list of ${jsonList.length} messages');
      return jsonList
          .map((json) {
            if (json is Map<String, dynamic>) {
              return Message.fromJson(json, currentUserId: currentUserId);
            }
            return Message.empty;
          })
          .where((message) => message.id.isNotEmpty)
          .toList();
    } catch (e) {
      print('❌ Error parsing message list: $e');
      return [];
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'chat_id': chatId,
    'sender': sender.toJson(),
    'content': content,
    'message_type': messageType,
    if (fileUrl != null) 'file_url': fileUrl,
    if (fileName != null) 'file_name': fileName,
    if (fileSize != null) 'file_size': fileSize,
    if (fileMimeType != null) 'file_mime_type': fileMimeType,
    if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
    if (imageWidth != null) 'image_width': imageWidth,
    if (imageHeight != null) 'image_height': imageHeight,
    if (replyTo != null) 'reply_to': replyTo,
    'created_at': createdAt.toIso8601String(),
    if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    if (deletedAt != null) 'deleted_at': deletedAt!.toIso8601String(),
    'status': status,
    if (readAt != null) 'read_at': readAt!.toIso8601String(),
    'is_mine': isMine,
    'edited': edited,
    'deleted': deleted,

    // НОВОЕ: Сериализация статусов прочтения
    'is_read_by_current_user': isReadByCurrentUser,
    'read_by_user_ids': readByUserIds,
    if (lastReadAt != null) 'last_read_at': lastReadAt!.toIso8601String(),
    'read_by_users_with_time': readByUsersWithTime.map(
      (k, v) => MapEntry(k, v?.toIso8601String()),
    ),

    'reactions_data': reactionsData,
    if (reactions != null) 'reactions': reactions,
    'reactions_count': reactionsCount,

    'is_pinned': isPinned,
    if (pinnedAt != null) 'pinned_at': pinnedAt!.toIso8601String(),
    if (pinnedBy != null) 'pinned_by': pinnedBy,
    if (pinReason != null) 'pin_reason': pinReason,

    'is_cross_posted': isCrossPosted,
    if (crossPostId != null) 'cross_post_id': crossPostId,
    if (feedPostId != null) 'feed_post_id': feedPostId,
    if (crossPostedAt != null)
      'cross_posted_at': crossPostedAt!.toIso8601String(),
    if (crossPostMetadata != null) 'cross_post_metadata': crossPostMetadata,

    if (forwardFromChatId != null) 'forward_from_chat_id': forwardFromChatId,
    if (forwardFromMessageId != null)
      'forward_from_message_id': forwardFromMessageId,
    'metadata': metadata,
    'is_encrypted': isEncrypted,
    if (encryptionKeyId != null) 'encryption_key_id': encryptionKeyId,
  };

  // ========== ГЕТТЕРЫ ==========

  // Типы сообщений
  bool get isText => messageType == 'text';

  bool get isImage => messageType == 'image';

  bool get isVideo => messageType == 'video';

  bool get isAudio => messageType == 'audio';

  bool get isFile => messageType == 'file';

  bool get isSystem => messageType == 'system';

  bool get isLocation => messageType == 'location';

  bool get isContact => messageType == 'contact';

  bool get isPoll => messageType == 'poll';

  // НОВЫЕ ГЕТТЕРЫ ДЛЯ СТАТУСОВ ПРОЧТЕНИЯ:

  // Основной статус прочтения
  bool get isRead => isReadByCurrentUser;

  // Показывает было ли сообщение прочитано кем-либо
  bool get hasBeenRead =>
      readByUserIds.isNotEmpty || readByUsersWithTime.isNotEmpty;

  // Количество прочитавших
  int get readCount => readByUserIds.length;

  // Показывает процент прочтения (если групповой чат)
  double get readPercentage => readCount > 0
      ? (readCount / 2) * 100
      : 0; // TODO: Использовать реальное количество участников

  // Прочитали ли все участники (только для групповых чатов)
  bool get isReadByAll => false; // TODO: Реализовать логику

  // Время с момента прочтения
  Duration? get timeSinceRead {
    if (lastReadAt == null) return null;
    return DateTime.now().difference(lastReadAt!);
  }

  // Форматированное время прочтения
  String get formattedReadTime {
    if (lastReadAt == null) return 'не прочитано';

    final now = DateTime.now();
    final difference = now.difference(lastReadAt!);

    if (difference.inSeconds < 60) return 'только что';
    if (difference.inMinutes < 60) return '${difference.inMinutes} мин назад';
    if (difference.inHours < 24) return '${difference.inHours} ч назад';
    if (difference.inDays < 7) return '${difference.inDays} дн назад';

    return '${lastReadAt!.day}.${lastReadAt!.month}.${lastReadAt!.year}';
  }

  // Геттер для фото сообщения
  bool get isPhoto {
    if (messageType == 'image') return true;

    if (messageType == 'file') {
      final url = imageUrl;
      if (url != null && url.isNotEmpty) {
        return true;
      }

      if (fileUrl != null && fileUrl!.isNotEmpty) {
        final uri = Uri.tryParse(fileUrl!);
        if (uri != null) {
          final path = uri.path.toLowerCase();
          return path.endsWith('.jpg') ||
              path.endsWith('.jpeg') ||
              path.endsWith('.png') ||
              path.endsWith('.gif') ||
              path.endsWith('.webp') ||
              path.endsWith('.bmp');
        }
      }

      if (content.contains('http')) {
        final urlRegex = RegExp(r'https?://[^\s]+');
        final match = urlRegex.firstMatch(content);
        if (match != null) {
          final url = match.group(0)!;
          final uri = Uri.tryParse(url);
          if (uri != null) {
            final host = uri.host.toLowerCase();
            return host.contains('yandex.net') || host.contains('avatars');
          }
        }
      }
    }

    return false;
  }

  bool get hasAttachment => fileUrl != null && fileUrl!.isNotEmpty;

  bool get hasMedia => isImage || isVideo || isAudio || isFile;

  bool get isDelivered => status == 'delivered';

  bool get isSending => status == 'sending';

  bool get hasError => status == 'error';

  bool get isValid => id.isNotEmpty && id != '0' && chatId.isNotEmpty;

  bool get canEdit => isMine && !isSystem && !isDeleted && isText;

  bool get canDelete => isMine && !isSystem;

  bool get canReact => !isSystem && !isDeleted;

  bool get canPin => !isSystem && !isDeleted;

  bool get canCrossPost =>
      isMine && !isSystem && !isDeleted && (isText || isPhoto);

  bool get hasReactions => reactionsCount != null && reactionsCount! > 0;

  bool get canBeForwarded => !isSystem && !isDeleted;

  // Геттер для URL изображения
  String? get imageUrl {
    if (fileUrl != null && fileUrl!.isNotEmpty) {
      return fileUrl;
    }

    if (content.contains('http')) {
      final urlRegex = RegExp(r'https?://[^\s]+');
      final match = urlRegex.firstMatch(content);
      if (match != null) {
        final url = match.group(0)!;
        final uri = Uri.tryParse(url);
        if (uri != null) {
          final path = uri.path.toLowerCase();
          final host = uri.host.toLowerCase();
          if (path.endsWith('.jpg') ||
              path.endsWith('.jpeg') ||
              path.endsWith('.png') ||
              path.endsWith('.gif') ||
              path.endsWith('.webp') ||
              path.endsWith('.bmp') ||
              host.contains('yandex.net') ||
              host.contains('avatars')) {
            return url;
          }
        }
      }
    }

    if (metadata != null && metadata!.containsKey('image_url')) {
      final url = metadata!['image_url']?.toString();
      if (url != null && url.isNotEmpty) {
        return url;
      }
    }

    return null;
  }

  // Геттер для популярных реакций
  List<String> get popularReactions {
    if (reactionsData.isEmpty) return [];

    final List<MapEntry<String, dynamic>> sortedReactions =
        reactionsData.entries
            .where((entry) => entry.value is int && (entry.value as int) > 0)
            .toList()
          ..sort((a, b) => (b.value as int).compareTo(a.value as int));

    return sortedReactions.take(3).map((e) => e.key).toList();
  }

  // Геттер для количества уникальных реакций
  int get uniqueReactionsCount => reactionsData.length;

  // Проверка имеет ли сообщение определенную реакцию пользователя
  bool hasReaction(String userId, String reaction) {
    if (reactionsData.containsKey(reaction)) {
      final data = reactionsData[reaction];
      if (data is List) {
        return data.contains(userId);
      } else if (data is Map) {
        return data.containsKey(userId);
      }
    }
    return false;
  }

  // ========== МЕТОДЫ ДЛЯ СТАТУСОВ ПРОЧТЕНИЯ ==========

  // Отметить сообщение как прочитанное текущим пользователем
  Message markAsRead({String? userId, DateTime? readTime}) {
    final now = readTime ?? DateTime.now();
    final currentUserId =
        userId ?? sender.id; // В реальном приложении брать из провайдера

    // Создаем новые списки
    final newReadByUserIds = List<String>.from(readByUserIds);
    if (!newReadByUserIds.contains(currentUserId)) {
      newReadByUserIds.add(currentUserId);
    }

    final newReadByUsersWithTime = Map<String, DateTime?>.from(
      readByUsersWithTime,
    );
    newReadByUsersWithTime[currentUserId] = now;

    // Определяем последнее время прочтения
    final newLastReadAt = newReadByUsersWithTime.values
        .where((time) => time != null)
        .fold<DateTime?>(null, (latest, current) {
          if (latest == null) return current;
          return current!.isAfter(latest) ? current : latest;
        });

    return copyWith(
      isReadByCurrentUser: true,
      readByUserIds: newReadByUserIds,
      lastReadAt: newLastReadAt,
      readByUsersWithTime: newReadByUsersWithTime,
      readAt: now,
      status: 'read',
    );
  }

  // Отметить сообщение как непрочитанное
  Message markAsUnread({String? userId}) {
    final currentUserId = userId ?? sender.id;

    final newReadByUserIds = List<String>.from(readByUserIds)
      ..removeWhere((id) => id == currentUserId);

    final newReadByUsersWithTime = Map<String, DateTime?>.from(
      readByUsersWithTime,
    )..removeWhere((key, _) => key == currentUserId);

    final newLastReadAt = newReadByUsersWithTime.values.isNotEmpty
        ? newReadByUsersWithTime.values
              .where((time) => time != null)
              .reduce(
                (latest, current) =>
                    current!.isAfter(latest!) ? current : latest,
              )
        : null;

    return copyWith(
      isReadByCurrentUser: false,
      readByUserIds: newReadByUserIds,
      lastReadAt: newLastReadAt,
      readByUsersWithTime: newReadByUsersWithTime,
      readAt: null,
      status: 'delivered',
    );
  }

  // Проверить прочитал ли конкретный пользователь
  bool hasReadByUser(String userId) {
    return readByUserIds.contains(userId) ||
        readByUsersWithTime.containsKey(userId);
  }

  // Получить время прочтения для конкретного пользователя
  DateTime? getReadTimeForUser(String userId) {
    return readByUsersWithTime[userId];
  }

  // Создать сообщение с обновленными реакциями
  Message withReaction(String userId, String reaction) {
    final updatedReactionsData = Map<String, dynamic>.from(reactionsData);

    if (updatedReactionsData.containsKey(reaction)) {
      final existingData = updatedReactionsData[reaction];
      if (existingData is List) {
        if (!existingData.contains(userId)) {
          updatedReactionsData[reaction] = [...existingData, userId];
        }
      } else if (existingData is Map) {
        if (!existingData.containsKey(userId)) {
          updatedReactionsData[reaction] = {
            ...existingData,
            userId: DateTime.now().toIso8601String(),
          };
        }
      } else if (existingData is int) {
        updatedReactionsData[reaction] = existingData + 1;
      }
    } else {
      updatedReactionsData[reaction] = [userId];
    }

    return copyWith(
      reactionsData: updatedReactionsData,
      reactionsCount: (reactionsCount ?? 0) + 1,
    );
  }

  // Создать сообщение с удаленной реакцией
  Message withoutReaction(String userId, String reaction) {
    final updatedReactionsData = Map<String, dynamic>.from(reactionsData);

    if (updatedReactionsData.containsKey(reaction)) {
      final existingData = updatedReactionsData[reaction];
      if (existingData is List) {
        updatedReactionsData[reaction] = (existingData as List)
            .where((id) => id != userId)
            .toList();
        if (updatedReactionsData[reaction].isEmpty) {
          updatedReactionsData.remove(reaction);
        }
      } else if (existingData is Map) {
        (existingData as Map).remove(userId);
        if (existingData.isEmpty) {
          updatedReactionsData.remove(reaction);
        }
      } else if (existingData is int) {
        final newCount = existingData - 1;
        if (newCount > 0) {
          updatedReactionsData[reaction] = newCount;
        } else {
          updatedReactionsData.remove(reaction);
        }
      }
    }

    final newCount = max(0, (reactionsCount ?? 1) - 1);
    return copyWith(
      reactionsData: updatedReactionsData,
      reactionsCount: newCount,
    );
  }

  // Создать сообщение с пином
  Message asPinned({String? pinnedBy, String? reason}) {
    return copyWith(
      isPinned: true,
      pinnedAt: DateTime.now(),
      pinnedBy: pinnedBy,
      pinReason: reason,
    );
  }

  // Создать сообщение без пина
  Message asUnpinned() {
    return copyWith(
      isPinned: false,
      pinnedAt: null,
      pinnedBy: null,
      pinReason: null,
    );
  }

  // Копия с изменениями
  Message copyWith({
    String? id,
    String? chatId,
    User? sender,
    String? content,
    String? messageType,
    String? fileUrl,
    String? fileName,
    int? fileSize,
    String? fileMimeType,
    String? thumbnailUrl,
    int? imageWidth,
    int? imageHeight,
    String? replyTo,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    String? status,
    DateTime? readAt,
    bool? isMine,
    bool? edited,
    bool? deleted,

    // НОВОЕ: Копирование полей статусов
    bool? isReadByCurrentUser,
    List<String>? readByUserIds,
    DateTime? lastReadAt,
    Map<String, DateTime?>? readByUsersWithTime,

    Map<String, dynamic>? reactionsData,
    List<String>? reactions,
    int? reactionsCount,

    bool? isPinned,
    DateTime? pinnedAt,
    String? pinnedBy,
    String? pinReason,

    bool? isCrossPosted,
    String? crossPostId,
    String? feedPostId,
    DateTime? crossPostedAt,
    Map<String, dynamic>? crossPostMetadata,

    String? forwardFromChatId,
    String? forwardFromMessageId,
    Map<String, dynamic>? metadata,
    bool? isEncrypted,
    String? encryptionKeyId,
  }) {
    return Message(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      sender: sender ?? this.sender,
      content: content ?? this.content,
      messageType: messageType ?? this.messageType,
      fileUrl: fileUrl ?? this.fileUrl,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      fileMimeType: fileMimeType ?? this.fileMimeType,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      imageWidth: imageWidth ?? this.imageWidth,
      imageHeight: imageHeight ?? this.imageHeight,
      replyTo: replyTo ?? this.replyTo,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      status: status ?? this.status,
      readAt: readAt ?? this.readAt,
      isMine: isMine ?? this.isMine,
      edited: edited ?? this.edited,
      deleted: deleted ?? this.deleted,

      // НОВОЕ: Копирование статусов
      isReadByCurrentUser: isReadByCurrentUser ?? this.isReadByCurrentUser,
      readByUserIds: readByUserIds ?? this.readByUserIds,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      readByUsersWithTime: readByUsersWithTime ?? this.readByUsersWithTime,

      reactionsData: reactionsData ?? this.reactionsData,
      reactions: reactions ?? this.reactions,
      reactionsCount: reactionsCount ?? this.reactionsCount,

      isPinned: isPinned ?? this.isPinned,
      pinnedAt: pinnedAt ?? this.pinnedAt,
      pinnedBy: pinnedBy ?? this.pinnedBy,
      pinReason: pinReason ?? this.pinReason,

      isCrossPosted: isCrossPosted ?? this.isCrossPosted,
      crossPostId: crossPostId ?? this.crossPostId,
      feedPostId: feedPostId ?? this.feedPostId,
      crossPostedAt: crossPostedAt ?? this.crossPostedAt,
      crossPostMetadata: crossPostMetadata ?? this.crossPostMetadata,

      forwardFromChatId: forwardFromChatId ?? this.forwardFromChatId,
      forwardFromMessageId: forwardFromMessageId ?? this.forwardFromMessageId,
      metadata: metadata ?? this.metadata,
      isEncrypted: isEncrypted ?? this.isEncrypted,
      encryptionKeyId: encryptionKeyId ?? this.encryptionKeyId,
    );
  }

  // Фабрики для специальных сообщений
  factory Message.system({
    required String chatId,
    required String content,
    User? sender,
  }) {
    return Message(
      id: 'system_${DateTime.now().millisecondsSinceEpoch}',
      chatId: chatId,
      sender: sender ?? User.empty,
      content: content,
      messageType: 'system',
      createdAt: DateTime.now(),
      isMine: false,
      isReadByCurrentUser: true,
      // Системные сообщения всегда считаются прочитанными
      readByUserIds: [],
    );
  }

  factory Message.temp({
    required String chatId,
    required User sender,
    required String content,
    String? replyTo,
    String? fileUrl,
    String? messageType = 'text',
  }) {
    return Message(
      id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
      chatId: chatId,
      sender: sender,
      content: content,
      messageType: messageType!,
      fileUrl: fileUrl,
      createdAt: DateTime.now(),
      status: 'sending',
      isMine: true,
      isReadByCurrentUser: true,
      // Свои сообщения считаются прочитанными
      readByUserIds: [sender.id],
      replyTo: replyTo,
    );
  }

  factory Message.error({
    required String chatId,
    required User sender,
    required String content,
    String? error,
    String? originalMessageId,
  }) {
    return Message(
      id: originalMessageId ?? 'error_${DateTime.now().millisecondsSinceEpoch}',
      chatId: chatId,
      sender: sender,
      content: error != null ? '$content (Ошибка: $error)' : content,
      messageType: 'text',
      createdAt: DateTime.now(),
      status: 'error',
      isMine: true,
      isReadByCurrentUser: true,
      readByUserIds: [sender.id],
    );
  }

  // Пустое сообщение
  static final empty = Message(
    id: '',
    chatId: '',
    sender: User.empty,
    content: '',
    createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    isMine: false,
    isReadByCurrentUser: false,
    readByUserIds: [],
  );

  @override
  List<Object?> get props => [
    id,
    chatId,
    sender.id,
    content,
    messageType,
    createdAt,
    status,
    isMine,
    edited,
    deleted,
    isPinned,
    isCrossPosted,
    reactionsCount,
    reactionsData,
    // НОВОЕ: Добавляем статусы прочтения в props
    isReadByCurrentUser,
    readByUserIds,
    lastReadAt,
  ];

  @override
  String toString() {
    final contentPreview = content.length > 30
        ? '${content.substring(0, 30)}...'
        : content;
    final readStatus = isReadByCurrentUser ? 'прочитано' : 'не прочитано';
    return 'Message(id: $id, chat: $chatId, sender: ${sender.username}, '
        'type: $messageType, content: "$contentPreview", '
        'status: $readStatus, readBy: ${readByUserIds.length} users, '
        'reactions: $reactionsCount)';
  }
}

// Хелпер функция для максимума
int max(int a, int b) => a > b ? a : b;
