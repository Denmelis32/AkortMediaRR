// lib/core/models/model_parser.dart - ПОЛНОСТЬЮ ОБНОВЛЕННЫЙ
import 'dart:convert';
import './user_model.dart';
import './chat_models/chat.dart';
import './chat_models/message.dart';

class ModelParser {
  // ========== CHAT PARSING ==========
  static Chat parseChat(dynamic json, {required String currentUserId}) {
    try {
      if (json == null) return Chat.empty;

      Map<String, dynamic> data;

      // Обрабатываем разные форматы входящих данных
      if (json is Map<String, dynamic>) {
        data = json;
      } else if (json is Map) {
        data = Map<String, dynamic>.from(json);
      } else if (json is String) {
        data = jsonDecode(json) as Map<String, dynamic>;
      } else {
        print('❌ Unknown json format for chat: ${json.runtimeType}');
        return Chat.empty;
      }

      // Парсим даты
      final createdAt = _parseDateTime(data['created_at']);
      final updatedAt = _parseDateTime(data['updated_at']);
      final lastMessageAt = _parseDateTime(data['last_message_at']);
      final joinedAt = _parseDateTime(data['joined_at']);
      final lastReadAt = _parseDateTime(data['last_read_at']);

      // Парсим массив тегов
      List<String> tags = [];
      if (data['tags'] != null) {
        if (data['tags'] is List) {
          tags = List<String>.from(data['tags'] as List);
        } else if (data['tags'] is String) {
          try {
            final parsed = jsonDecode(data['tags'] as String) as List<dynamic>;
            tags = parsed.map((e) => e.toString()).toList();
          } catch (e) {
            tags = [data['tags'] as String];
          }
        }
      }

      // Парсим настройки
      Map<String, dynamic> settings = {};
      if (data['settings'] != null) {
        if (data['settings'] is Map<String, dynamic>) {
          settings = data['settings'] as Map<String, dynamic>;
        } else if (data['settings'] is Map) {
          settings = Map<String, dynamic>.from(data['settings'] as Map);
        } else if (data['settings'] is String) {
          try {
            settings =
                jsonDecode(data['settings'] as String) as Map<String, dynamic>;
          } catch (e) {
            settings = {};
          }
        }
      }

      // Определяем роль пользователя
      String userRole = 'member';
      if (data['user_role'] != null) {
        userRole = data['user_role'].toString();
      } else if (data['role'] != null) {
        userRole = data['role'].toString();
      } else if (data['created_by']?.toString() == currentUserId) {
        userRole = 'owner';
      }

      // Определяем количество участников
      int memberCount = 0;
      if (data['member_count'] != null) {
        memberCount = (data['member_count'] is int)
            ? data['member_count'] as int
            : int.tryParse(data['member_count'].toString()) ?? 0;
      } else if (data['participants_count'] != null) {
        memberCount = (data['participants_count'] is int)
            ? data['participants_count'] as int
            : int.tryParse(data['participants_count'].toString()) ?? 0;
      }

      // Определяем количество непрочитанных сообщений
      int unreadCount = 0;
      if (data['unread_count'] != null) {
        unreadCount = (data['unread_count'] is int)
            ? data['unread_count'] as int
            : int.tryParse(data['unread_count'].toString()) ?? 0;
      }

      // Определяем публичность
      bool isPublic = false;
      if (data['is_public'] != null) {
        isPublic =
            data['is_public'] == true ||
            data['is_public'] == 'true' ||
            data['is_public'] == 1;
      }

      // Определяем является ли пользователь участником
      bool isMember = false;
      if (data['is_member'] != null) {
        isMember =
            data['is_member'] == true ||
            data['is_member'] == 'true' ||
            data['is_member'] == 1;
      } else if (data['user_role'] != null &&
          data['user_role'].toString().isNotEmpty) {
        isMember = true; // Если есть роль, значит участник
      } else if (data['joined_at'] != null) {
        isMember = true; // Если есть дата вступления, значит участник
      } else if (currentUserId.isNotEmpty &&
          data['created_by']?.toString() == currentUserId) {
        isMember = true; // Если создатель, значит участник
      }
      // НОВОЕ: Проверяем поле is_current_user или current_user_is_member
      else if (data['is_current_user'] != null) {
        isMember =
            data['is_current_user'] == true ||
            data['is_current_user'] == 'true' ||
            data['is_current_user'] == 1;
      } else if (data['current_user_is_member'] != null) {
        isMember =
            data['current_user_is_member'] == true ||
            data['current_user_is_member'] == 'true' ||
            data['current_user_is_member'] == 1;
      }

      return Chat(
        id: data['id']?.toString() ?? data['chat_id']?.toString() ?? '',
        name: data['name']?.toString() ?? data['chat_name']?.toString() ?? '',
        type:
            data['type']?.toString() ??
            data['chat_type']?.toString() ??
            'group',
        avatarUrl: data['avatar_url']?.toString(),
        description: data['description']?.toString(),
        createdBy: data['created_by']?.toString() ?? '',
        createdAt: createdAt ?? DateTime.now(),
        updatedAt: updatedAt,
        lastMessageAt: lastMessageAt,
        userRole: userRole,
        joinedAt: joinedAt,
        lastReadAt: lastReadAt,
        isPublic: isPublic,
        maxMembers: (data['max_members'] is int)
            ? data['max_members'] as int
            : int.tryParse(data['max_members']?.toString() ?? '100') ?? 100,
        settings: settings.isNotEmpty ? settings : null,
        participantsCount: memberCount,
        unreadCount: unreadCount,
        category: data['category']?.toString(),
        tags: tags.isNotEmpty ? tags : null,
        isMember: isMember,
      );
    } catch (e) {
      print('❌ Error parsing chat: $e');
      print('❌ Chat data was: $json');
      return Chat.empty;
    }
  }

  // ========== MESSAGE PARSING ==========
  static Message parseMessage(dynamic json, String currentUserId) {
    try {
      if (json == null) {
        return Message(
          id: 'error',
          chatId: '',
          sender: User.empty,
          content: 'Invalid message data',
          createdAt: DateTime.now(),
          isMine: false,
        );
      }

      Map<String, dynamic> data;

      // Обрабатываем разные форматы входящих данных
      if (json is Map<String, dynamic>) {
        data = json;
      } else if (json is Map) {
        data = Map<String, dynamic>.from(json);
      } else if (json is String) {
        data = jsonDecode(json) as Map<String, dynamic>;
      } else {
        return Message(
          id: 'error',
          chatId: '',
          sender: User.empty,
          content: 'Unknown message format',
          createdAt: DateTime.now(),
          isMine: false,
        );
      }

      // Парсим отправителя
      User sender;
      if (data['sender'] is Map<String, dynamic>) {
        sender = parseUser(data['sender'] as Map<String, dynamic>);
      } else if (data['sender'] is Map) {
        sender = parseUser(Map<String, dynamic>.from(data['sender'] as Map));
      } else {
        // Если sender есть в data как ID, создаем базового пользователя
        final senderId =
            data['sender_id']?.toString() ?? data['sender']?.toString() ?? '';
        sender = User(
          id: senderId,
          username: data['sender_username']?.toString() ?? 'Unknown',
          email: '',
          avatarUrl: data['sender_avatar_url']?.toString(),
          firstName: data['sender_first_name']?.toString(),
          lastName: data['sender_last_name']?.toString(),
          createdAt: DateTime.now(),
        );
      }

      // Парсим даты
      final createdAt = _parseDateTime(data['created_at']) ?? DateTime.now();
      final updatedAt = _parseDateTime(data['updated_at']);
      final deletedAt = _parseDateTime(data['deleted_at']);
      final readAt = _parseDateTime(data['read_at']);

      // Определяем статус сообщения
      String status = 'sent';
      if (data['status'] != null) {
        status = data['status'].toString();
      } else if (data['deleted'] == true || deletedAt != null) {
        status = 'deleted';
      }

      // Определяем редактировалось ли сообщение
      bool edited = false;
      if (data['edited'] != null) {
        edited =
            data['edited'] == true ||
            data['edited'] == 'true' ||
            data['edited'] == 1;
      } else if (updatedAt != null) {
        edited = true;
      }

      // Определяем удалено ли сообщение
      bool deleted = false;
      if (data['deleted'] != null) {
        deleted =
            data['deleted'] == true ||
            data['deleted'] == 'true' ||
            data['deleted'] == 1;
      } else if (deletedAt != null) {
        deleted = true;
      }

      // Определяем принадлежность сообщения текущему пользователю
      bool isMine = false;
      if (data['is_mine'] != null) {
        isMine =
            data['is_mine'] == true ||
            data['is_mine'] == 'true' ||
            data['is_mine'] == 1;
      } else if (sender.id == currentUserId) {
        isMine = true;
      }

      return Message(
        id: data['id']?.toString() ?? '',
        chatId: data['chat_id']?.toString() ?? '',
        sender: sender,
        content: data['content']?.toString() ?? '',
        messageType: data['message_type']?.toString() ?? 'text',
        fileUrl: data['file_url']?.toString(),
        fileName: data['file_name']?.toString(),
        fileSize: (data['file_size'] is int)
            ? data['file_size'] as int?
            : int.tryParse(data['file_size']?.toString() ?? ''),
        fileMimeType: data['file_mime_type']?.toString(),
        thumbnailUrl: data['thumbnail_url']?.toString(),
        imageWidth: (data['image_width'] is int)
            ? data['image_width'] as int?
            : int.tryParse(data['image_width']?.toString() ?? ''),
        imageHeight: (data['image_height'] is int)
            ? data['image_height'] as int?
            : int.tryParse(data['image_height']?.toString() ?? ''),
        replyTo: data['reply_to']?.toString(),
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
        status: status,
        readAt: readAt,
        isMine: isMine,
        edited: edited,
        deleted: deleted,
      );
    } catch (e) {
      print('❌ Error parsing message: $e');
      print('❌ Message data was: $json');
      return Message(
        id: 'error',
        chatId: '',
        sender: User.empty,
        content: 'Failed to parse message',
        createdAt: DateTime.now(),
        isMine: false,
      );
    }
  }

  // ========== USER PARSING ==========
  // В lib/core/models/model_parser.dart исправьте parseUser:

  static User parseUser(dynamic json) {
    try {
      if (json == null) {
        return User.empty;
      }

      // Если это уже User
      if (json is User) {
        return json;
      }

      Map<String, dynamic> data;

      // Конвертируем в Map<String, dynamic>
      if (json is Map<String, dynamic>) {
        data = json;
      } else if (json is Map) {
        data = Map<String, dynamic>.from(json);
      } else if (json is String) {
        try {
          // Пробуем парсить JSON строку
          data = jsonDecode(json) as Map<String, dynamic>;
        } catch (e) {
          // Если не JSON, создаем пользователя с ID
          return User(id: json, username: json, email: null);
        }
      } else {
        return User.empty;
      }

      // Используем User.fromJson для парсинга
      return User.fromJson(data);
    } catch (e) {
      print('❌ Error parsing user: $e');
      print('❌ User data was: $json');

      // Вместо возврата User.empty, попробуем создать базового пользователя
      try {
        if (json is Map<String, dynamic>) {
          return User(
            id: json['id']?.toString() ?? json['user_id']?.toString() ?? '',
            username: json['username']?.toString() ?? 'Пользователь',
            email: null,
            firstName: json['first_name']?.toString(),
            lastName: json['last_name']?.toString(),
            avatarUrl: json['avatar_url']?.toString(),
          );
        }
      } catch (e2) {
        print('❌ Even fallback parsing failed: $e2');
      }

      return User.empty;
    }
  }

  // ========== HELPER METHODS ==========
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;

    try {
      if (value is DateTime) {
        return value;
      } else if (value is String) {
        // Пробуем разные форматы
        if (value.contains('T')) {
          return DateTime.parse(value);
        } else if (value.contains(' ')) {
          return DateTime.parse(value.replaceAll(' ', 'T'));
        } else if (RegExp(r'^\d+$').hasMatch(value)) {
          // Это timestamp
          final timestamp = int.tryParse(value);
          if (timestamp != null) {
            if (timestamp > 1000000000000) {
              // Микросекунды
              return DateTime.fromMillisecondsSinceEpoch(timestamp ~/ 1000);
            } else {
              // Секунды
              return DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
            }
          }
        }
      } else if (value is int) {
        if (value > 1000000000000) {
          // Микросекунды
          return DateTime.fromMillisecondsSinceEpoch(value ~/ 1000);
        } else {
          // Секунды
          return DateTime.fromMillisecondsSinceEpoch(value * 1000);
        }
      } else if (value is double) {
        final intValue = value.toInt();
        if (intValue > 1000000000000) {
          // Микросекунды
          return DateTime.fromMillisecondsSinceEpoch(intValue ~/ 1000);
        } else {
          // Секунды
          return DateTime.fromMillisecondsSinceEpoch(intValue * 1000);
        }
      }
    } catch (e) {
      print('❌ Failed to parse date: $value, error: $e');
    }

    return null;
  }

  // Парсинг массива чатов
  static List<Chat> parseChats(
    List<dynamic> jsonList, {
    required String currentUserId,
  }) {
    return jsonList
        .map((json) => parseChat(json, currentUserId: currentUserId))
        .toList();
  }

  // Парсинг массива сообщений
  static List<Message> parseMessages(
    List<dynamic> jsonList,
    String currentUserId,
  ) {
    return jsonList.map((json) => parseMessage(json, currentUserId)).toList();
  }

  // Парсинг массива пользователей
  static List<User> parseUsers(List<dynamic> jsonList) {
    return jsonList.map((json) => parseUser(json)).toList();
  }
}
