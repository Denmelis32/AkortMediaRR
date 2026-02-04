// lib/repositories/chat_repository.dart - ПОЛНОСТЬЮ ОБНОВЛЕННЫЙ
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api/api_service_chat.dart';
import '../core/models/api_response.dart';
import '../core/models/chat_models/chat.dart';
import '../core/models/chat_models/message.dart';
import '../core/models/model_parser.dart';
import '../core/models/user_model.dart';

class ChatRepository {
  final String? userId;

  ChatRepository({required this.userId});

  // ========== ИНИЦИАЛИЗАЦИЯ ==========

  Future<void> dispose() async {
    await ChatApi.dispose();
  }

  static void setAuthToken(String token) {
    ChatApi.setAuthToken(token);
  }

  static String? getAuthToken() => ChatApi.getAuthToken();

  // ========== ПРИВАТНЫЕ ЧАТЫ (НОВЫЕ ФУНКЦИИ) ==========

  /// Создать приватный чат с другим пользователем
  Future<Chat?> createPrivateChat({required String otherUserId}) async {
    try {
      print('📱 ChatRepository: Creating private chat with user $otherUserId');

      final response = await ChatApi.createPrivateChatRaw(
        otherUserId: otherUserId,
      );

      if (response.success && response.data != null) {
        final chat = ModelParser.parseChat(
          response.data as Map<String, dynamic>,
          currentUserId: userId ?? '',
        );
        print('✅ Private chat created: ${chat.id}');
        return chat;
      } else {
        print('❌ Failed to create private chat: ${response.error}');
      }

      return null;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error creating private chat: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Получить информацию о собеседнике в приватном чате
  Future<User?> getConversationPartner({required String chatId}) async {
    try {
      print('📱 ChatRepository: Getting conversation partner for chat $chatId');

      final response = await ChatApi.getConversationPartnerRaw(chatId: chatId);

      if (response.success && response.data != null) {
        final user = ModelParser.parseUser(
          response.data as Map<String, dynamic>,
        );
        print('✅ Conversation partner: ${user.displayName}');
        return user;
      } else {
        print('❌ Failed to get conversation partner: ${response.error}');
      }

      return null;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting conversation partner: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Получить статус сообщения (кто прочитал, когда)
  Future<Map<String, dynamic>> getMessageStatus({
    required String messageId,
  }) async {
    try {
      print('📱 ChatRepository: Getting message status for $messageId');

      final response = await ChatApi.getMessageStatusRaw(messageId: messageId);

      if (response.success && response.data != null) {
        return response.data as Map<String, dynamic>;
      }

      return {};
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting message status: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  /// Обновить статус "печатает..."
  Future<bool> updateTypingStatus({
    required String chatId,
    required bool isTyping,
  }) async {
    try {
      print(
        '📱 ChatRepository: Updating typing status for chat $chatId to $isTyping',
      );

      final response = await ChatApi.updateTypingStatusRaw(
        chatId: chatId,
        isTyping: isTyping,
      );

      if (response.success) {
        print('✅ Typing status updated');
      } else {
        print('❌ Failed to update typing status: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error updating typing status: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить статусы "печатает..." для чата
  Future<Map<String, dynamic>> getTypingStatus({required String chatId}) async {
    try {
      print('📱 ChatRepository: Getting typing status for chat $chatId');

      final response = await ChatApi.getTypingStatusRaw(chatId: chatId);

      if (response.success && response.data != null) {
        return response.data as Map<String, dynamic>;
      }

      return {};
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting typing status: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  /// Отметить сообщения как прочитанные (новая улучшенная версия)
  Future<bool> markMessagesAsRead({
    required String chatId,
    List<String>? messageIds,
    bool markAll = false,
  }) async {
    try {
      print('📱 ChatRepository: Marking messages as read for chat $chatId');
      print('📱 Mark all: $markAll, Message IDs: $messageIds');

      final response = await ChatApi.markMessagesAsReadRaw(
        chatId: chatId,
        messageIds: messageIds,
        markAll: markAll,
      );

      if (response.success) {
        print('✅ Messages marked as read successfully');
      } else {
        print('❌ Failed to mark messages as read: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error marking messages as read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== ЧАТЫ ==========

  // lib/repositories/chat_repository.dart
  Future<List<Chat>> getChats({
    String type = 'all',
    String? category,
    String? search,
    int offset = 0,
    int limit = 50,
  }) async {
    try {
      print('📱 ChatRepository.getChats: Начало');
      print('📱 Параметры: type=$type, offset=$offset, limit=$limit');

      final response = await ChatApi.getChatsRaw(
        type: type,
        category: category,
        search: search,
        limit: limit,
        offset: offset,
      );

      print('📱 ChatRepository: API ответ получен');
      print('📱 Статус: ${response.statusCode}');
      print('📱 Успех: ${response.success}');
      print('📱 Данные тип: ${response.data?.runtimeType}');

      if (response.success && response.data != null) {
        List<dynamic> chatsList;

        // Проверяем разные форматы ответа
        if (response.data is List) {
          chatsList = response.data as List<dynamic>;
          print(
            '📱 ChatRepository: Данные в формате List, элементов: ${chatsList.length}',
          );
        } else if (response.data is Map<String, dynamic>) {
          final dataMap = response.data as Map<String, dynamic>;

          // Проверяем наличие ключа 'chats'
          if (dataMap.containsKey('chats')) {
            chatsList = dataMap['chats'] as List<dynamic>;
            print(
              '📱 ChatRepository: Данные в формате Map с ключом "chats", элементов: ${chatsList.length}',
            );
          } else if (dataMap.containsKey('data')) {
            final data = dataMap['data'];
            if (data is List) {
              chatsList = data;
              print(
                '📱 ChatRepository: Данные в формате Map с ключом "data", элементов: ${chatsList.length}',
              );
            } else {
              print(
                '❌ ChatRepository: Неожиданный формат данных в ключе "data"',
              );
              chatsList = [];
            }
          } else {
            print(
              '❌ ChatRepository: Неизвестный формат Map, ключи: ${dataMap.keys}',
            );
            chatsList = [];
          }
        } else {
          print('❌ ChatRepository: Неизвестный формат данных');
          chatsList = [];
        }

        // Парсим чаты
        print('📱 ChatRepository: Парсим ${chatsList.length} чатов');

        final chats = chatsList.map<Chat>((chatJson) {
          // ОТЛАДКА: проверяем исходный JSON для каждого чата
          if (chatsList.indexOf(chatJson) < 3) {
            // Первые 3 чата
            print(
              '🔍 ChatRepository: ИСХОДНЫЙ JSON чата ${chatsList.indexOf(chatJson)}:',
            );
            print('   name: ${chatJson['name']}');
            print('   type: ${chatJson['type']}');
            print('   last_message: ${chatJson['last_message']}');
            print(
              '   last_message type: ${chatJson['last_message']?.runtimeType}',
            );

            if (chatJson['last_message'] != null) {
              final lastMessage = chatJson['last_message'];
              print('   last_message content: ${lastMessage['content']}');
              print(
                '   last_message sender: ${lastMessage['sender_username']}',
              );
              print('   last_message created_at: ${lastMessage['created_at']}');
            }
          }

          final chat = Chat.fromJson(chatJson);

          if (chatsList.indexOf(chatJson) < 3) {
            print('🔍 ChatRepository: ПАРСИНГ РЕЗУЛЬТАТ:');
            print('   parsed name: ${chat.name}');
            print('   parsed lastMessagePreview: "${chat.lastMessagePreview}"');
            print('   parsed lastMessageSender: "${chat.lastMessageSender}"');
          }

          return chat;
        }).toList();

        print('✅ ChatRepository: Успешно распарсено ${chats.length} чатов');
        return chats;
      } else {
        print('❌ ChatRepository: API не вернул успешный ответ');
        print('❌ Ошибка: ${response.error}');
        return [];
      }
    } catch (e, stackTrace) {
      print('❌ ChatRepository.getChats ошибка: $e');
      print('📋 Stack trace: $stackTrace');
      return [];
    }
  }

  Future<List<Chat>> getPublicChats({
    String type = 'all',
    String? category,
    String? search,
    String sortBy = 'popular',
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📚 ChatRepository: Getting public chats with params:');
      print('📚 type: $type, category: $category, search: $search');

      final response = await ChatApi.getPublicChatsRaw(
        type: type,
        category: category,
        search: search,
        sortBy: sortBy,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final data = response.data as List<dynamic>;
        print('📚 ChatRepository: Received ${data.length} items from API');

        final chats = <Chat>[];
        for (var json in data) {
          try {
            final chat = ModelParser.parseChat(
              json,
              currentUserId: userId ?? '',
            );
            if (chat.isValid) {
              print(
                '✅ Parsed chat: ${chat.name} (ID: ${chat.id}, Type: ${chat.type})',
              );
              chats.add(chat);
            }
          } catch (e) {
            print('❌ Error parsing chat: $e');
          }
        }

        print(
          '✅ ChatRepository: Successfully parsed ${chats.length} public chats',
        );
        return chats;
      } else {
        print(
          '⚠️ ChatRepository: API error getting public chats: ${response.error}',
        );
      }

      return [];
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting public chats: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<Chat?> createChat({
    required String type,
    String? name,
    String? description,
    String? otherUserId,
    bool isPublic = false,
    int maxMembers = 100,
    String? category,
    List<String>? tags,
    List<String>? participants,
  }) async {
    try {
      print('📱 ChatRepository: Creating chat type: $type, name: $name');

      final response = await ChatApi.createChatRaw(
        type: type,
        name: name,
        description: description,
        otherUserId: otherUserId,
        isPublic: isPublic,
        maxMembers: maxMembers,
        category: category,
        tags: tags,
        participants: participants,
      );

      if (response.success && response.data != null) {
        final chat = ModelParser.parseChat(
          response.data as Map<String, dynamic>,
          currentUserId: userId ?? '',
        );
        print('✅ Chat created successfully: ${chat.id}');
        return chat;
      }
      print('⚠️ Failed to create chat: ${response.error}');
      return null;
    } catch (e, stackTrace) {
      print('❌ Error creating chat: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  Future<Chat?> getChatInfo(String chatId) async {
    try {
      print('📱 ChatRepository: Getting chat info for $chatId');

      final response = await ChatApi.getChatInfoRaw(chatId);

      if (response.success && response.data != null) {
        final chat = ModelParser.parseChat(
          response.data as Map<String, dynamic>,
          currentUserId: userId ?? '',
        );
        return chat;
      }
      print('⚠️ Failed to get chat info: ${response.error}');
      return null;
    } catch (e, stackTrace) {
      print('❌ Error getting chat info: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  // ========== СООБЩЕНИЯ ==========

  Future<List<Message>> getMessages({
    required String chatId,
    int limit = 50,
    int offset = 0,
    String? lastMessageTime,
  }) async {
    try {
      print('📱 ChatRepository: Getting messages for chat $chatId');

      final response = await ChatApi.getMessagesRaw(
        chatId: chatId,
        limit: limit,
        offset: offset,
        lastMessageTime: lastMessageTime,
      );

      if (response.success && response.data != null) {
        final messages = (response.data as List<dynamic>)
            .map((json) => ModelParser.parseMessage(json, userId ?? ''))
            .where((msg) => msg.isValid)
            .toList();

        print('✅ Got ${messages.length} messages');
        return messages;
      }
      print('⚠️ No messages received: ${response.error}');
      return [];
    } catch (e, stackTrace) {
      print('❌ Error getting messages: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<List<Message>> getMessagesByDate({
    required String chatId,
    required String date,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print(
        '📱 ChatRepository: Getting messages by date $date for chat $chatId',
      );

      final response = await ChatApi.getMessagesByDateRaw(
        chatId: chatId,
        date: date,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final messages = (response.data as List<dynamic>)
            .map((json) => ModelParser.parseMessage(json, userId ?? ''))
            .where((msg) => msg.isValid)
            .toList();

        print('✅ Got ${messages.length} messages by date');
        return messages;
      }
      return [];
    } catch (e, stackTrace) {
      print('❌ Error getting messages by date: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<List<Message>> getMessagesByType({
    required String chatId,
    required String type,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print(
        '📱 ChatRepository: Getting messages by type $type for chat $chatId',
      );

      final response = await ChatApi.getMessagesByTypeRaw(
        chatId: chatId,
        type: type,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final messages = (response.data as List<dynamic>)
            .map((json) => ModelParser.parseMessage(json, userId ?? ''))
            .where((msg) => msg.isValid)
            .toList();

        print('✅ Got ${messages.length} messages by type');
        return messages;
      }
      return [];
    } catch (e, stackTrace) {
      print('❌ Error getting messages by type: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<Message?> sendMessage({
    required String chatId,
    required String content,
    String messageType = 'text',
    String? fileUrl,
    String? fileName,
    int? fileSize,
    String? fileMimeType,
    String? thumbnailUrl,
    int? imageWidth,
    int? imageHeight,
    String? replyTo,
  }) async {
    try {
      print('📱 ChatRepository: Sending message to chat $chatId');

      final response = await ChatApi.sendMessageRaw(
        chatId: chatId,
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
      );

      if (response.success && response.data != null) {
        final message = ModelParser.parseMessage(
          response.data as Map<String, dynamic>,
          userId ?? '',
        );
        print('✅ Message sent: ${message.id}');
        return message;
      }
      print('⚠️ Failed to send message: ${response.error}');
      return null;
    } catch (e, stackTrace) {
      print('❌ Error sending message: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  Future<Message?> editMessage({
    required String messageId,
    required String content,
  }) async {
    try {
      print('📱 ChatRepository: Editing message $messageId');

      final response = await ChatApi.editMessageRaw(
        messageId: messageId,
        content: content,
      );

      if (response.success && response.data != null) {
        final message = ModelParser.parseMessage(
          response.data as Map<String, dynamic>,
          userId ?? '',
        );
        print('✅ Message edited: ${message.id}');
        return message;
      }
      print('⚠️ Failed to edit message: ${response.error}');
      return null;
    } catch (e, stackTrace) {
      print('❌ Error editing message: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  Future<bool> deleteMessage({required String messageId}) async {
    try {
      print('📱 ChatRepository: Deleting message $messageId');

      final response = await ChatApi.deleteMessageRaw(messageId: messageId);

      if (response.success) {
        print('✅ Message deleted successfully');
      } else {
        print('⚠️ Failed to delete message: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error deleting message: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== ФОТО И МЕДИА СООБЩЕНИЙ ==========

  Future<Map<String, dynamic>> generateMessagePhotoUploadUrl({
    required String chatId,
    required String fileName,
    String contentType = 'image/jpeg',
  }) async {
    try {
      print('📱 ChatRepository: Generating photo upload URL for chat $chatId');

      final response = await ChatApi.generateMessagePhotoUploadUrlRaw(
        chatId: chatId,
        fileName: fileName,
        contentType: contentType,
      );

      if (response.success && response.data != null) {
        print('✅ Upload URL generated');
        return response.data as Map<String, dynamic>;
      }
      print('⚠️ Failed to generate upload URL: ${response.error}');
      return {};
    } catch (e, stackTrace) {
      print('❌ Error generating upload URL: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  Future<Message?> sendPhotoMessage({
    required String chatId,
    required XFile imageFile,
    String? caption,
  }) async {
    try {
      print('📱 ChatRepository: Sending photo message to chat $chatId');

      final response = await ChatApi.sendPhotoMessageRaw(
        chatId: chatId,
        imageFile: imageFile,
        caption: caption,
      );

      if (response.success && response.data != null) {
        final message = ModelParser.parseMessage(
          response.data as Map<String, dynamic>,
          userId ?? '',
        );
        print('✅ Photo message sent: ${message.id}');
        return message;
      }
      print('⚠️ Failed to send photo message: ${response.error}');
      return null;
    } catch (e, stackTrace) {
      print('❌ Error sending photo message: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  // ========== АВАТАРКИ ЧАТОВ ==========

  Future<Map<String, dynamic>> generateChatAvatarUploadUrl({
    required String chatId,
    required String fileName,
    String contentType = 'image/jpeg',
  }) async {
    try {
      print(
        '📱 ChatRepository: Generating chat avatar upload URL for chat $chatId',
      );

      final response = await ChatApi.generateChatAvatarUploadUrlRaw(
        chatId: chatId,
        fileName: fileName,
        contentType: contentType,
      );

      if (response.success && response.data != null) {
        print('✅ Avatar upload URL generated');
        return response.data as Map<String, dynamic>;
      }
      print('⚠️ Failed to generate avatar upload URL: ${response.error}');
      return {};
    } catch (e, stackTrace) {
      print('❌ Error generating chat avatar upload URL: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  Future<Chat?> updateChatAvatar({
    required String chatId,
    required XFile imageFile,
  }) async {
    try {
      print('📱 ChatRepository: Updating chat avatar for $chatId');

      final response = await ChatApi.updateChatAvatarRaw(
        chatId: chatId,
        imageFile: imageFile,
      );

      if (response.success && response.data != null) {
        final chat = ModelParser.parseChat(
          response.data as Map<String, dynamic>,
          currentUserId: userId ?? '',
        );
        print('✅ Chat avatar updated');
        return chat;
      }
      print('⚠️ Failed to update chat avatar: ${response.error}');
      return null;
    } catch (e, stackTrace) {
      print('❌ Error updating chat avatar: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  Future<Chat?> updateChatAvatarViaUrl({
    required String chatId,
    required String avatarUrl,
  }) async {
    try {
      print('📱 ChatRepository: Updating chat avatar via URL for $chatId');

      final response = await ChatApi.updateChatAvatarViaUrlRaw(
        chatId: chatId,
        avatarUrl: avatarUrl,
      );

      if (response.success && response.data != null) {
        final chat = ModelParser.parseChat(
          response.data as Map<String, dynamic>,
          currentUserId: userId ?? '',
        );
        print('✅ Chat avatar updated via URL');
        return chat;
      }
      print('⚠️ Failed to update chat avatar via URL: ${response.error}');
      return null;
    } catch (e, stackTrace) {
      print('❌ Error updating chat avatar via URL: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  Future<Chat?> updateChannelAvatarViaUrl({
    required String channelId,
    required String avatarUrl,
  }) async {
    try {
      print(
        '📱 ChatRepository: Updating channel avatar via URL for $channelId',
      );

      final response = await ChatApi.updateChannelAvatarViaUrlRaw(
        channelId: channelId,
        avatarUrl: avatarUrl,
      );

      if (response.success && response.data != null) {
        final chat = ModelParser.parseChat(
          response.data as Map<String, dynamic>,
          currentUserId: userId ?? '',
        );
        print('✅ Channel avatar updated via URL');
        return chat;
      }
      print('⚠️ Failed to update channel avatar via URL: ${response.error}');
      return null;
    } catch (e, stackTrace) {
      print('❌ Error updating channel avatar via URL: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  Future<bool> removeChatAvatar({required String chatId}) async {
    try {
      print('📱 ChatRepository: Removing chat avatar for $chatId');

      final response = await ChatApi.removeChatAvatarRaw(chatId: chatId);

      if (response.success) {
        print('✅ Chat avatar removed successfully');
      } else {
        print('⚠️ Failed to remove chat avatar: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error removing chat avatar: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== РЕАКЦИИ ==========

  Future<bool> addReaction({
    required String messageId,
    required String reaction,
  }) async {
    try {
      print(
        '📱 ChatRepository: Adding reaction $reaction to message $messageId',
      );

      final response = await ChatApi.addReactionRaw(
        messageId: messageId,
        reaction: reaction,
      );

      if (response.success) {
        print('✅ Reaction added successfully');
      } else {
        print('⚠️ Failed to add reaction: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error adding reaction: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<bool> removeReaction({
    required String messageId,
    String? reaction,
  }) async {
    try {
      print('📱 ChatRepository: Removing reaction from message $messageId');

      final response = await ChatApi.removeReactionRaw(
        messageId: messageId,
        reaction: reaction,
      );

      if (response.success) {
        print('✅ Reaction removed successfully');
      } else {
        print('⚠️ Failed to remove reaction: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error removing reaction: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== УЧАСТНИКИ ==========

  Future<List<User>> getChatParticipants({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    print('🔍 ChatRepository.getChatParticipants: chatId = $chatId');
    try {
      print('📤 Getting participants for chat $chatId');

      final response = await ChatApi.getParticipantsRaw(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );

      if (!response.success) {
        print('⚠️ API request failed: ${response.error}');
        return [];
      }

      final dynamic rawData = response.data;

      if (rawData == null) {
        print('⚠️ No data received');
        return [];
      }

      print('📊 Raw data type: ${rawData.runtimeType}');

      final participants = <User>[];

      if (rawData is List) {
        print('✅ Data is List, processing ${rawData.length} items');

        // ЛОГИРУЕМ КАЖДЫЙ ЭЛЕМЕНТ
        for (int i = 0; i < rawData.length; i++) {
          print('👤 Element $i: ${rawData[i]}');
          print('👤 Element $i type: ${rawData[i]?.runtimeType}');
        }

        _processListData(rawData, participants);
      } else if (rawData is Map) {
        print('✅ Data is Map, processing fields');
        _processMapData(rawData, participants);
      } else {
        print('⚠️ Unexpected data type: ${rawData.runtimeType}');
      }

      print('✅ Found ${participants.length} participants for chat $chatId');
      return participants;
    } catch (e, stackTrace) {
      print('❌ Error getting chat participants: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  void _processListData(List<dynamic> dataList, List<User> participants) {
    for (final item in dataList) {
      try {
        if (item is Map<String, dynamic>) {
          print('👤 Обрабатываем: ${item.keys.toList()}');

          // ПРЯМОЕ СОЗДАНИЕ USER БЕЗ ModelParser
          final user = User(
            id: item['user_id']?.toString() ?? item['id']?.toString() ?? '',
            username: item['username']?.toString() ?? 'Пользователь',
            email: null,
            firstName: item['first_name']?.toString(),
            lastName: item['last_name']?.toString(),
            avatarUrl: item['avatar_url']?.toString(),
            role: item['role']?.toString() ?? 'user',
          );

          if (user.isValid) {
            participants.add(user);
            print('✅ Прямое создание: ${user.displayName} (${user.id})');
          }
        }
      } catch (e) {
        print('❌ Error: $e');
      }
    }
  }

  void _processMapData(Map<dynamic, dynamic> dataMap, List<User> participants) {
    try {
      final Map<String, dynamic> safeMap = _convertToSafeMap(dataMap);

      final possibleFields = [
        'participants',
        'data',
        'users',
        'members',
        'items',
      ];

      for (final field in possibleFields) {
        if (safeMap.containsKey(field)) {
          final fieldValue = safeMap[field];

          if (fieldValue is List) {
            print(
              '✅ Found "$field" field as List with ${fieldValue.length} items',
            );
            _processListData(fieldValue, participants);

            if (participants.isNotEmpty) {
              break;
            }
          } else if (fieldValue is String) {
            print('⚠️ Field "$field" is String: $fieldValue');
            try {
              final parsed = jsonDecode(fieldValue);
              if (parsed is List) {
                _processListData(parsed, participants);
              }
            } catch (e) {
              print('❌ Failed to parse "$field" as JSON: $e');
            }
          }
        }
      }

      if (participants.isEmpty) {
        print(
          'ℹ️ No participants found in standard fields, checking root object',
        );
        try {
          final user = ModelParser.parseUser(safeMap);
          if (user.isValid) {
            participants.add(user);
          }
        } catch (e) {
          print('❌ Root object is not a user: $e');
        }
      }
    } catch (e) {
      print('❌ Error processing map data: $e');
    }
  }

  Map<String, dynamic> _convertToSafeMap(Map<dynamic, dynamic> originalMap) {
    try {
      if (originalMap.isEmpty) {
        return {};
      }

      if (originalMap is Map<String, dynamic>) {
        return originalMap;
      }

      final result = <String, dynamic>{};

      for (final key in originalMap.keys) {
        final value = originalMap[key];
        if (key is String) {
          result[key] = value;
        } else {
          result[key.toString()] = value;
        }
      }

      return result;
    } catch (e) {
      print('❌ Error converting map: $e');
      return {};
    }
  }

  Future<bool> inviteUsers({
    required String chatId,
    required List<String> userIds,
  }) async {
    try {
      print('📱 ChatRepository: Inviting users to chat $chatId: $userIds');

      final response = await ChatApi.inviteUsersRaw(
        chatId: chatId,
        userIds: userIds,
      );

      if (response.success) {
        print('✅ Users invited successfully');
      } else {
        print('⚠️ Failed to invite users: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error inviting users: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<bool> removeUser({
    required String chatId,
    required String userId,
  }) async {
    try {
      print('📱 ChatRepository: Removing user $userId from chat $chatId');

      final response = await ChatApi.removeUserRaw(
        chatId: chatId,
        userId: userId,
      );

      if (response.success) {
        print('✅ User removed successfully');
      } else {
        print('⚠️ Failed to remove user: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error removing user: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<bool> changeUserRole({
    required String chatId,
    required String userId,
    required String role,
  }) async {
    try {
      print(
        '📱 ChatRepository: Changing role of user $userId to $role in chat $chatId',
      );

      final response = await ChatApi.changeUserRoleRaw(
        chatId: chatId,
        userId: userId,
        role: role,
      );

      if (response.success) {
        print('✅ User role changed successfully');
      } else {
        print('⚠️ Failed to change user role: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error changing user role: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== JOIN/LEAVE ==========

  Future<bool> joinChat(String chatId) async {
    try {
      print('📱 ChatRepository: Joining chat $chatId');

      final response = await ChatApi.joinChatRaw(chatId);

      if (response.success) {
        print('✅ Joined chat successfully');
      } else {
        print('⚠️ Failed to join chat: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error joining chat: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<bool> leaveChat(String chatId) async {
    try {
      print('📱 ChatRepository: Leaving chat $chatId');

      final response = await ChatApi.leaveChatRaw(chatId);

      if (response.success) {
        print('✅ Left chat successfully');
      } else {
        print('⚠️ Failed to leave chat: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error leaving chat: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== КРОСС-ПОСТИНГ ==========

  Future<Map<String, dynamic>> crossPostToFeed({
    required String chatId,
    required String messageId,
    String? title,
    String visibility = 'public',
    List<String> hashtags = const [],
  }) async {
    try {
      print('📱 ChatRepository: Cross-posting message $messageId to feed');

      final response = await ChatApi.crossPostToFeedRaw(
        chatId: chatId,
        messageId: messageId,
        title: title,
        visibility: visibility,
        hashtags: hashtags,
      );

      if (response.success && response.data != null) {
        print('✅ Cross-post created successfully');
        return response.data as Map<String, dynamic>;
      }
      print('⚠️ Failed to cross-post: ${response.error}');
      return {};
    } catch (e, stackTrace) {
      print('❌ Error cross-posting to feed: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  Future<List<dynamic>> getCrossPosts({
    String? chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📱 ChatRepository: Getting cross-posts for chat $chatId');

      final response = await ChatApi.getCrossPostsRaw(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final data = response.data as List<dynamic>;
        print('✅ Got ${data.length} cross-posts');
        return data;
      }
      return [];
    } catch (e, stackTrace) {
      print('❌ Error getting cross-posts: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<bool> deleteCrossPost({required String crossPostId}) async {
    try {
      print('📱 ChatRepository: Deleting cross-post $crossPostId');

      final response = await ChatApi.deleteCrossPostRaw(
        crossPostId: crossPostId,
      );

      if (response.success) {
        print('✅ Cross-post deleted successfully');
      } else {
        print('⚠️ Failed to delete cross-post: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error deleting cross-post: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== ОТМЕТКА КАК ПРОЧИТАННОЕ (СТАРЫЙ МЕТОД) ==========

  Future<bool> markAsRead({required String chatId, String? messageId}) async {
    try {
      print('📱 ChatRepository: Marking as read for chat $chatId');

      final List<String>? messageIds = messageId != null ? [messageId] : null;

      return await markMessagesAsRead(
        chatId: chatId,
        messageIds: messageIds,
        markAll: messageId == null,
      );
    } catch (e, stackTrace) {
      print('❌ Error marking as read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== UPDATE CHAT SETTINGS ==========

  Future<bool> updateChatSettings({
    required String chatId,
    required Map<String, dynamic> settings,
  }) async {
    try {
      print('📱 ChatRepository: Updating settings for chat $chatId');

      final response = await ChatApi.updateChatSettingsRaw(
        chatId: chatId,
        settings: settings,
      );

      if (response.success) {
        print('✅ Chat settings updated successfully');
      } else {
        print('⚠️ Failed to update chat settings: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error updating chat settings: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== PIN/UNPIN ==========

  Future<bool> pinMessage({
    required String chatId,
    required String messageId,
    String reason = '',
  }) async {
    try {
      print('📱 ChatRepository: Pinning message $messageId in chat $chatId');

      final response = await ChatApi.pinMessageRaw(
        chatId: chatId,
        messageId: messageId,
        reason: reason,
      );

      if (response.success) {
        print('✅ Message pinned successfully');
      } else {
        print('⚠️ Failed to pin message: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error pinning message: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<bool> unpinMessage({required String chatId, String? messageId}) async {
    try {
      print('📱 ChatRepository: Unpinning message in chat $chatId');

      final response = await ChatApi.unpinMessageRaw(
        chatId: chatId,
        messageId: messageId,
      );

      if (response.success) {
        print('✅ Message unpinned successfully');
      } else {
        print('⚠️ Failed to unpin message: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error unpinning message: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<List<Message>> getPinnedMessages({
    required String chatId,
    int limit = 10,
    int offset = 0,
  }) async {
    try {
      print('📱 ChatRepository: Getting pinned messages for chat $chatId');

      final allMessages = await getMessages(
        chatId: chatId,
        limit: 50,
        offset: 0,
      );
      final pinned = allMessages.where((msg) => msg.isPinned).toList();

      print('✅ Found ${pinned.length} pinned messages');
      return pinned;
    } catch (e, stackTrace) {
      print('❌ Error getting pinned messages: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  // ========== BAN/MODERATION ==========

  Future<bool> banUser({
    required String chatId,
    required String userId,
    String reason = '',
    int durationDays = 0,
  }) async {
    try {
      print('📱 ChatRepository: Banning user $userId from chat $chatId');

      final response = await ChatApi.banUserRaw(
        chatId: chatId,
        userId: userId,
        reason: reason,
        durationDays: durationDays,
      );

      if (response.success) {
        print('✅ User banned successfully');
      } else {
        print('⚠️ Failed to ban user: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error banning user: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<bool> unbanUser({
    required String chatId,
    required String userId,
  }) async {
    try {
      print('📱 ChatRepository: Unbanning user $userId from chat $chatId');

      final response = await ChatApi.unbanUserRaw(
        chatId: chatId,
        userId: userId,
      );

      if (response.success) {
        print('✅ User unbanned successfully');
      } else {
        print('⚠️ Failed to unban user: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error unbanning user: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<List<dynamic>> getBannedUsers({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📱 ChatRepository: Getting banned users for chat $chatId');

      final response = await ChatApi.getBannedUsersRaw(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final data = response.data as List<dynamic>;
        print('✅ Got ${data.length} banned users');
        return data;
      }
      return [];
    } catch (e, stackTrace) {
      print('❌ Error getting banned users: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<bool> muteUser({
    required String chatId,
    required String userId,
    String reason = '',
    int durationMinutes = 60,
  }) async {
    try {
      print('📱 ChatRepository: Muting user $userId in chat $chatId');

      final response = await ChatApi.muteUserRaw(
        chatId: chatId,
        userId: userId,
        reason: reason,
        durationMinutes: durationMinutes,
      );

      if (response.success) {
        print('✅ User muted successfully');
      } else {
        print('⚠️ Failed to mute user: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error muting user: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== ПОИСК ==========

  Future<List<Chat>> searchChats({
    required String query,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📱 ChatRepository: Searching chats for "$query"');

      final response = await ChatApi.getChatsRaw(
        search: query,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final chats = (response.data as List<dynamic>)
            .map(
              (json) =>
                  ModelParser.parseChat(json, currentUserId: userId ?? ''),
            )
            .where((chat) => chat.isValid)
            .toList();

        print('✅ Found ${chats.length} chats');
        return chats;
      }
      return [];
    } catch (e, stackTrace) {
      print('❌ Error searching chats: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<List<Message>> searchMessages({
    required String chatId,
    required String searchTerm,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print(
        '📱 ChatRepository: Searching messages in chat $chatId for "$searchTerm"',
      );

      final response = await ChatApi.searchMessagesRaw(
        chatId: chatId,
        searchTerm: searchTerm,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final messages = (response.data as List<dynamic>)
            .map((json) => ModelParser.parseMessage(json, userId ?? ''))
            .where((msg) => msg.isValid)
            .toList();

        print('✅ Found ${messages.length} messages');
        return messages;
      }
      return [];
    } catch (e, stackTrace) {
      print('❌ Error searching messages: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<List<dynamic>> globalSearch({
    required String query,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📱 ChatRepository: Global search for "$query"');

      final response = await ChatApi.globalSearchRaw(
        query: query,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final data = response.data as List<dynamic>;
        print('✅ Found ${data.length} items');
        return data;
      }
      return [];
    } catch (e, stackTrace) {
      print('❌ Error global searching: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  // lib/repositories/chat_repository.dart - ИСПРАВЛЕННЫЙ МЕТОД searchUsers
  Future<List<User>> searchUsers({
    required String query,
    bool excludeSelf = true,
    String? onlyInChat,
    bool onlyContacts = false,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('🔍 ChatRepository.searchUsers: Запрос: "$query"');

      final response = await ChatApi.searchUsersRaw(
        query: query,
        excludeSelf: excludeSelf,
        onlyInChat: onlyInChat,
        onlyContacts: onlyContacts,
        limit: limit,
        offset: offset,
      );

      if (!response.success) {
        print('❌ ChatRepository.searchUsers: API error: ${response.error}');
        return [];
      }

      final dynamic rawData = response.data;
      print(
        '📊 ChatRepository.searchUsers: Raw data type: ${rawData.runtimeType}',
      );
      print('📊 ChatRepository.searchUsers: Raw data: $rawData');

      if (rawData == null) {
        print('⚠️ ChatRepository.searchUsers: No data received');
        return [];
      }

      final List<User> users = [];

      try {
        // ВАЖНОЕ ИСПРАВЛЕНИЕ: API возвращает структуру в data поле
        if (rawData is Map<String, dynamic>) {
          print(
            '✅ ChatRepository.searchUsers: Data is Map, checking structure...',
          );

          // Смотрим структуру согласно curl тесту
          if (rawData.containsKey('data')) {
            final dataField = rawData['data'];
            print('📊 Found "data" field: ${dataField.runtimeType}');

            if (dataField is Map<String, dynamic>) {
              if (dataField.containsKey('users')) {
                final usersData = dataField['users'];
                print('📊 Found "users" in data: ${usersData.runtimeType}');

                if (usersData is List) {
                  print('✅ Parsing users list: ${usersData.length} items');
                  users.addAll(_parseUsersList(usersData));
                }
              } else {
                print('⚠️ No "users" field in data: ${dataField.keys}');
              }
            } else if (dataField is List) {
              print('✅ Data field is direct List: ${dataField.length} items');
              users.addAll(_parseUsersList(dataField));
            }
          } else if (rawData.containsKey('users')) {
            final usersData = rawData['users'];
            if (usersData is List) {
              print('✅ Found "users" in root: ${usersData.length} items');
              users.addAll(_parseUsersList(usersData));
            }
          } else {
            print('⚠️ No "data" or "users" field in response: ${rawData.keys}');

            // Проверяем, может быть response.data уже содержит список пользователей
            if (rawData is List) {
              print('✅ Root data is List: ${rawData.length} items');
              users.addAll(_parseUsersList(rawData as List<dynamic>));
            }
          }
        }
        // Данные уже список (старая версия API)
        else if (rawData is List) {
          print('✅ Data is direct List (old API): ${rawData.length} items');
          users.addAll(_parseUsersList(rawData));
        } else {
          print('❌ Unexpected data type: ${rawData.runtimeType}');
        }

        print('✅ ChatRepository.searchUsers: Found ${users.length} users');
        for (final user in users) {
          print(
            '👤 User: ${user.displayName} (@${user.username}) - ${user.id}',
          );
        }
        return users;
      } catch (e, stackTrace) {
        print('❌ ChatRepository.searchUsers: Error parsing response: $e');
        print('📋 Stack trace: $stackTrace');
        print('📋 Raw data was: $rawData');
        return [];
      }
    } catch (e, stackTrace) {
      print('❌ ChatRepository.searchUsers: Network error: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  List<User> _parseUsersList(List<dynamic> dataList) {
    final List<User> users = [];

    for (final item in dataList) {
      try {
        print('👤 Parsing item: $item');

        if (item is Map<String, dynamic>) {
          // Логирование структуры для отладки
          print('📋 Item keys: ${item.keys}');

          // Проверяем, есть ли поля пользователя
          if (item.containsKey('id') || item.containsKey('user_id')) {
            final user = ModelParser.parseUser(item);
            if (user.isValid) {
              users.add(user);
              print('✅ Parsed user: ${user.displayName} (${user.id})');
            } else {
              print('⚠️ Parsed but invalid user: $user');
            }
          } else {
            print('⚠️ Item missing user fields: $item');
          }
        } else {
          print('⚠️ Item is not a Map: ${item.runtimeType}');
        }
      } catch (e, stackTrace) {
        print('❌ Error parsing user item: $e');
        print('📋 Stack trace: $stackTrace');
        print('❌ Item data: $item');
      }
    }

    return users;
  }

  // ========== УВЕДОМЛЕНИЯ ==========

  Future<Map<String, dynamic>> getUnreadCount() async {
    try {
      print('📱 ChatRepository: Getting unread count');

      final response = await ChatApi.getUnreadCountRaw();

      if (response.success && response.data != null) {
        print('✅ Got unread count');
        return response.data as Map<String, dynamic>;
      }
      return {'total_unread': 0, 'chats': []};
    } catch (e, stackTrace) {
      print('❌ Error getting unread count: $e');
      print('❌ Stack trace: $stackTrace');
      return {'total_unread': 0, 'chats': []};
    }
  }

  Future<bool> updateNotificationSettings({
    required String chatId,
    bool? notifyMessages,
    bool? notifyMentions,
    bool? notifyReactions,
    String? muteUntil,
  }) async {
    try {
      print(
        '📱 ChatRepository: Updating notification settings for chat $chatId',
      );

      final response = await ChatApi.updateNotificationSettingsRaw(
        chatId: chatId,
        notifyMessages: notifyMessages,
        notifyMentions: notifyMentions,
        notifyReactions: notifyReactions,
        muteUntil: muteUntil,
      );

      if (response.success) {
        print('✅ Notification settings updated successfully');
      } else {
        print('⚠️ Failed to update notification settings: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error updating notification settings: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<bool> markAllRead() async {
    try {
      print('📱 ChatRepository: Marking all as read');

      final response = await ChatApi.markAllReadRaw();

      if (response.success) {
        print('✅ All messages marked as read');
      } else {
        print('⚠️ Failed to mark all as read: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error marking all as read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== СТАТИСТИКА ==========

  Future<Map<String, dynamic>> getChatStats(String chatId) async {
    try {
      print('📱 ChatRepository: Getting stats for chat $chatId');

      final response = await ChatApi.getChatStatsRaw(chatId: chatId);

      if (response.success && response.data != null) {
        print('✅ Got chat stats');
        return response.data as Map<String, dynamic>;
      }
      return {};
    } catch (e, stackTrace) {
      print('❌ Error getting chat stats: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  Future<Map<String, dynamic>> getUserStats() async {
    try {
      print('📱 ChatRepository: Getting user stats');

      final response = await ChatApi.getUserStatsRaw();

      if (response.success && response.data != null) {
        print('✅ Got user stats');
        return response.data as Map<String, dynamic>;
      }
      return {};
    } catch (e, stackTrace) {
      print('❌ Error getting user stats: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  // ========== КАНАЛЫ ==========

  Future<List<Chat>> getPublicChannels({
    String? category,
    String? search,
    String sortBy = 'popular',
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('📱 ChatRepository: Getting public channels');

      return await getPublicChats(
        type: 'channel',
        category: category,
        search: search,
        sortBy: sortBy,
        limit: limit,
        offset: offset,
      );
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting public channels: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<List<dynamic>> getPopularChats({
    String type = 'channel',
    String? category,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('📱 ChatRepository: Getting popular chats of type $type');

      final response = await ChatApi.getPopularChatsRaw(
        type: type,
        category: category,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final data = response.data as List<dynamic>;
        print('✅ Got ${data.length} popular chats');
        return data;
      }
      return [];
    } catch (e, stackTrace) {
      print('❌ Error getting popular chats: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<Chat?> createChannel({
    required String name,
    String? description,
    bool isPublic = true,
    int maxMembers = 10000,
    String? category,
    List<String>? tags,
    Map<String, dynamic>? settings,
  }) async {
    try {
      print('📱 ChatRepository: Creating channel "$name"');

      final response = await ChatApi.createChannelRaw(
        name: name,
        description: description,
        isPublic: isPublic,
        maxMembers: maxMembers,
        category: category,
        tags: tags,
        settings: settings,
      );

      if (response.success && response.data != null) {
        final channel = ModelParser.parseChat(
          response.data as Map<String, dynamic>,
          currentUserId: userId ?? '',
        );
        print('✅ Channel created: ${channel.id}');
        return channel;
      }
      print('⚠️ Failed to create channel: ${response.error}');
      return null;
    } catch (e, stackTrace) {
      print('❌ Error creating channel: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  Future<Map<String, dynamic>> getChannelByLink(String link) async {
    try {
      print('📱 ChatRepository: Getting channel by link "$link"');

      final response = await ChatApi.getChannelByLinkRaw(link);

      if (response.success && response.data != null) {
        print('✅ Channel found by link');
        return response.data as Map<String, dynamic>;
      }
      print('⚠️ Channel not found by link: ${response.error}');
      return {};
    } catch (e, stackTrace) {
      print('❌ Error getting channel by link: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  Future<bool> subscribeToChannel(String chatId) async {
    try {
      print('📱 ChatRepository: Subscribing to channel $chatId');

      final response = await ChatApi.subscribeToChannelRaw(chatId);

      if (response.success) {
        print('✅ Subscribed to channel successfully');
      } else {
        print('⚠️ Failed to subscribe to channel: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error subscribing to channel: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<bool> unsubscribeFromChannel(String chatId) async {
    try {
      print('📱 ChatRepository: Unsubscribing from channel $chatId');

      final response = await ChatApi.unsubscribeFromChannelRaw(chatId);

      if (response.success) {
        print('✅ Unsubscribed from channel successfully');
      } else {
        print('⚠️ Failed to unsubscribe from channel: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error unsubscribing from channel: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== МЕДИА И ФАЙЛЫ ==========

  Future<Map<String, dynamic>> uploadFile({
    required String chatId,
    required String fileName,
    required String fileUrl,
    String fileType = 'other',
    int fileSize = 0,
    String? mimeType,
    String? thumbnailUrl,
    int? duration,
    int? width,
    int? height,
    String? description,
  }) async {
    try {
      print('📱 ChatRepository: Uploading file "$fileName" to chat $chatId');

      final response = await ChatApi.uploadFileRaw(
        chatId: chatId,
        fileName: fileName,
        fileType: fileType,
        fileUrl: fileUrl,
        fileSize: fileSize,
        mimeType: mimeType,
        thumbnailUrl: thumbnailUrl,
        duration: duration,
        width: width,
        height: height,
        description: description,
      );

      if (response.success && response.data != null) {
        print('✅ File uploaded successfully');
        return response.data as Map<String, dynamic>;
      }
      print('⚠️ Failed to upload file: ${response.error}');
      return {};
    } catch (e, stackTrace) {
      print('❌ Error uploading file: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  Future<List<dynamic>> getMedia({
    required String chatId,
    String fileType = 'all',
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print(
        '📱 ChatRepository: Getting media for chat $chatId, type: $fileType',
      );

      final response = await ChatApi.getMediaRaw(
        chatId: chatId,
        fileType: fileType,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final data = response.data as List<dynamic>;
        print('✅ Got ${data.length} media items');
        return data;
      }
      return [];
    } catch (e, stackTrace) {
      print('❌ Error getting media: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<bool> deleteFile({
    required String chatId,
    required String fileId,
  }) async {
    try {
      print('📱 ChatRepository: Deleting file $fileId from chat $chatId');

      final response = await ChatApi.deleteFileRaw(
        chatId: chatId,
        fileId: fileId,
      );

      if (response.success) {
        print('✅ File deleted successfully');
      } else {
        print('⚠️ Failed to delete file: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error deleting file: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<Map<String, dynamic>> getFileInfo(String fileId) async {
    try {
      print('📱 ChatRepository: Getting file info for $fileId');

      final response = await ChatApi.getFileInfoRaw(fileId);

      if (response.success && response.data != null) {
        print('✅ Got file info');
        return response.data as Map<String, dynamic>;
      }
      return {};
    } catch (e, stackTrace) {
      print('❌ Error getting file info: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  // ========== ЗАКЛАДКИ ==========

  Future<Map<String, dynamic>> addBookmark({
    required String messageId,
    String title = '',
    String notes = '',
  }) async {
    try {
      print('📱 ChatRepository: Adding bookmark to message $messageId');

      final response = await ChatApi.addBookmarkRaw(
        messageId: messageId,
        title: title,
        notes: notes,
      );

      if (response.success && response.data != null) {
        print('✅ Bookmark added successfully');
        return response.data as Map<String, dynamic>;
      }
      print('⚠️ Failed to add bookmark: ${response.error}');
      return {};
    } catch (e, stackTrace) {
      print('❌ Error adding bookmark: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  Future<bool> removeBookmark(String bookmarkId) async {
    try {
      print('📱 ChatRepository: Removing bookmark $bookmarkId');

      final response = await ChatApi.removeBookmarkRaw(bookmarkId);

      if (response.success) {
        print('✅ Bookmark removed successfully');
      } else {
        print('⚠️ Failed to remove bookmark: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ Error removing bookmark: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  Future<List<dynamic>> getBookmarks({int limit = 50, int offset = 0}) async {
    try {
      print('📱 ChatRepository: Getting bookmarks');

      final response = await ChatApi.getBookmarksRaw(
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final data = response.data as List<dynamic>;
        print('✅ Got ${data.length} bookmarks');
        return data;
      }
      return [];
    } catch (e, stackTrace) {
      print('❌ Error getting bookmarks: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  // ========== АКТИВНОСТЬ ==========

  Future<List<dynamic>> getActivityFeed({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📱 ChatRepository: Getting activity feed');

      final response = await ChatApi.getActivityFeedRaw(
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        final data = response.data as List<dynamic>;
        print('✅ Got ${data.length} activity feed items');
        return data;
      }
      return [];
    } catch (e, stackTrace) {
      print('❌ Error getting activity feed: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  Future<Map<String, dynamic>> getChatUpdates(String chatId) async {
    try {
      print('📱 ChatRepository: Getting chat updates for $chatId');

      final response = await ChatApi.getChatUpdatesRaw(chatId: chatId);

      if (response.success && response.data != null) {
        print('✅ Got chat updates');
        return response.data as Map<String, dynamic>;
      }
      return {};
    } catch (e, stackTrace) {
      print('❌ Error getting chat updates: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  // ========== ОНЛАЙН СТАТУС ==========

  Future<Map<String, dynamic>> getOnlineStatus({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📱 ChatRepository: Getting online status for chat $chatId');

      final response = await ChatApi.getOnlineStatusRaw(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        print('✅ Got online status');
        return response.data as Map<String, dynamic>;
      }
      return {};
    } catch (e, stackTrace) {
      print('❌ Error getting online status: $e');
      print('❌ Stack trace: $stackTrace');
      return {};
    }
  }

  // ========== Прочитаные сообщения ==========

  // ========== НОВЫЕ ФУНКЦИИ ДЛЯ ПРОЧИТАННЫХ/НЕПРОЧИТАННЫХ СООБЩЕНИЙ ==========

  /// Получить последнее сообщение в чате
  Future<Message?> getLastMessage({required String chatId}) async {
    try {
      print('📱 ChatRepository: Getting last message for chat $chatId');

      final response = await ChatApi.getLastMessageRaw(chatId: chatId);

      if (response.success && response.data != null) {
        final message = ModelParser.parseMessage(
          response.data as Map<String, dynamic>,
          userId ?? '',
        );
        print('✅ Last message: ${message.id}');
        return message;
      } else {
        print('❌ Failed to get last message: ${response.error}');
      }

      return null;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting last message: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Получить статистику непрочитанных сообщений по чатам
  Future<Map<String, dynamic>> getUnreadStats() async {
    try {
      print('📱 ChatRepository: Getting unread stats');

      final response = await ChatApi.getUnreadStatsRaw();

      if (response.success && response.data != null) {
        print('✅ Got unread stats');
        return response.data as Map<String, dynamic>;
      }

      return {
        'total_unread': 0,
        'private_unread': 0,
        'group_unread': 0,
        'channel_unread': 0,
        'chats_with_unread': 0,
      };
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting unread stats: $e');
      print('❌ Stack trace: $stackTrace');
      return {
        'total_unread': 0,
        'private_unread': 0,
        'group_unread': 0,
        'channel_unread': 0,
        'chats_with_unread': 0,
      };
    }
  }

  /// Проверить, есть ли непрочитанные сообщения в чате
  Future<bool> hasUnreadMessages({required String chatId}) async {
    try {
      print('📱 ChatRepository: Checking unread messages for chat $chatId');

      final response = await ChatApi.hasUnreadMessagesRaw(chatId: chatId);

      if (response.success) {
        final hasUnread = response.data ?? false;
        print('✅ Chat $chatId has unread messages: $hasUnread');
        return hasUnread;
      } else {
        print('❌ Failed to check unread messages: ${response.error}');
      }

      return false;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error checking unread messages: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить все непрочитанные сообщения в чате
  Future<List<Message>> getUnreadMessages({
    required String chatId,
    int limit = 50,
  }) async {
    try {
      print('📱 ChatRepository: Getting unread messages for chat $chatId');

      final response = await ChatApi.getUnreadMessagesRaw(
        chatId: chatId,
        limit: limit,
      );

      if (response.success && response.data != null) {
        final messages = (response.data as List<dynamic>)
            .map((json) => ModelParser.parseMessage(json, userId ?? ''))
            .where((msg) => msg.isValid)
            .toList();

        print('✅ Got ${messages.length} unread messages');
        return messages;
      }

      return [];
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting unread messages: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  /// Отметить одно сообщение как прочитанное
  Future<bool> markMessageAsRead({
    required String chatId,
    required String messageId,
  }) async {
    try {
      print(
        '📱 ChatRepository: Marking message $messageId as read in chat $chatId',
      );

      final response = await ChatApi.markMessageAsReadRaw(
        chatId: chatId,
        messageId: messageId,
      );

      if (response.success) {
        print('✅ Message marked as read successfully');
      } else {
        print('❌ Failed to mark message as read: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error marking message as read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить время последнего прочтения в чате
  Future<DateTime?> getLastReadTime({required String chatId}) async {
    try {
      print('📱 ChatRepository: Getting last read time for chat $chatId');

      final response = await ChatApi.getLastReadTimeRaw(chatId: chatId);

      if (response.success) {
        final lastReadTime = response.data;
        print('✅ Last read time: $lastReadTime');
        return lastReadTime;
      } else {
        print('❌ Failed to get last read time: ${response.error}');
      }

      return null;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting last read time: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Получить сводку статусов всех сообщений в чате
  Future<Map<String, dynamic>> getChatMessageStatusSummary({
    required String chatId,
  }) async {
    try {
      print(
        '📱 ChatRepository: Getting message status summary for chat $chatId',
      );

      final response = await ChatApi.getChatMessageStatusSummaryRaw(
        chatId: chatId,
      );

      if (response.success && response.data != null) {
        print('✅ Got message status summary');
        return response.data as Map<String, dynamic>;
      }

      return {
        'total_messages': 0,
        'read_messages': 0,
        'unread_messages': 0,
        'my_messages': 0,
        'other_messages': 0,
        'read_percentage': 0,
        'last_message_time': null,
        'last_read_message_time': null,
      };
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting message status summary: $e');
      print('❌ Stack trace: $stackTrace');
      return {
        'total_messages': 0,
        'read_messages': 0,
        'unread_messages': 0,
        'my_messages': 0,
        'other_messages': 0,
        'read_percentage': 0,
        'last_message_time': null,
        'last_read_message_time': null,
      };
    }
  }

  /// Отметить все чаты как прочитанные
  Future<bool> markAllChatsAsRead() async {
    try {
      print('📱 ChatRepository: Marking all chats as read');

      final response = await ChatApi.markAllChatsAsReadRaw();

      if (response.success) {
        print('✅ All chats marked as read successfully');
      } else {
        print('❌ Failed to mark all chats as read: ${response.error}');
      }

      return response.success;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error marking all chats as read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить детальную информацию о непрочитанных сообщениях
  Future<List<Map<String, dynamic>>> getDetailedUnreadInfo() async {
    try {
      print('📱 ChatRepository: Getting detailed unread info');

      final response = await ChatApi.getDetailedUnreadInfoRaw();

      if (response.success && response.data != null) {
        final unreadChats = response.data as List<Map<String, dynamic>>;
        print(
          '✅ Got detailed info for ${unreadChats.length} chats with unread',
        );
        return unreadChats;
      }

      return [];
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting detailed unread info: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  /// Проверить статус сообщения (прочитано/не прочитано)
  Future<String?> getMessageReadStatus({
    required String chatId,
    required String messageId,
  }) async {
    try {
      print(
        '📱 ChatRepository: Getting read status for message $messageId in chat $chatId',
      );

      final response = await ChatApi.getMessageStatusRaw(messageId: messageId);

      if (response.success && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final details = data['details'] as List<dynamic>?;

        if (details != null) {
          for (final detail in details) {
            if (detail is Map<String, dynamic>) {
              final user = detail['user'] as Map<String, dynamic>?;
              if (user != null && user['id'] == userId) {
                final status = detail['status'] as String?;
                print('✅ Message status for user: $status');
                return status;
              }
            }
          }
        }
      }

      return null;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting message read status: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Получить количество непрочитанных сообщений в конкретном чате
  Future<int> getChatUnreadCount({required String chatId}) async {
    try {
      print('📱 ChatRepository: Getting unread count for chat $chatId');

      final chatInfo = await getChatInfo(chatId);
      if (chatInfo != null) {
        print('✅ Chat unread count: ${chatInfo.unreadCount}');
        return chatInfo.unreadCount;
      }

      return 0;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting chat unread count: $e');
      print('❌ Stack trace: $stackTrace');
      return 0;
    }
  }

  /// Отметить все непрочитанные сообщения в чате как прочитанные (удобный метод)
  Future<bool> markAllUnreadMessagesAsRead({required String chatId}) async {
    try {
      print(
        '📱 ChatRepository: Marking all unread messages as read in chat $chatId',
      );

      return await markMessagesAsRead(chatId: chatId, markAll: true);
    } catch (e, stackTrace) {
      print('❌ ChatRepository error marking all unread messages as read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить время последнего сообщения в чате
  Future<DateTime?> getLastMessageTime({required String chatId}) async {
    try {
      print('📱 ChatRepository: Getting last message time for chat $chatId');

      final lastMessage = await getLastMessage(chatId: chatId);
      if (lastMessage != null && lastMessage.createdAt != null) {
        print('✅ Last message time: ${lastMessage.createdAt}');
        return lastMessage.createdAt;
      }

      final chatInfo = await getChatInfo(chatId);
      if (chatInfo != null && chatInfo.lastMessageAt != null) {
        print('✅ Last message time from chat info: ${chatInfo.lastMessageAt}');
        return chatInfo.lastMessageAt;
      }

      return null;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting last message time: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Проверить, является ли сообщение прочитанным для текущего пользователя
  Future<bool> isMessageRead({
    required String chatId,
    required String messageId,
  }) async {
    try {
      print(
        '📱 ChatRepository: Checking if message $messageId is read in chat $chatId',
      );

      final status = await getMessageReadStatus(
        chatId: chatId,
        messageId: messageId,
      );

      return status == 'read';
    } catch (e, stackTrace) {
      print('❌ ChatRepository error checking if message is read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить количество новых сообщений с момента последнего прочтения
  Future<int> getNewMessagesCount({required String chatId}) async {
    try {
      print('📱 ChatRepository: Getting new messages count for chat $chatId');

      final lastReadTime = await getLastReadTime(chatId: chatId);
      if (lastReadTime == null) {
        // Если нет времени прочтения, считаем все сообщения
        final messages = await getMessages(chatId: chatId, limit: 100);
        return messages.length;
      }

      // Получаем сообщения после последнего прочтения
      final messages = await getMessages(
        chatId: chatId,
        limit: 100,
        lastMessageTime: lastReadTime.toIso8601String(),
      );

      print('✅ New messages count: ${messages.length}');
      return messages.length;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting new messages count: $e');
      print('❌ Stack trace: $stackTrace');
      return 0;
    }
  }

  /// Установить или обновить время последнего прочтения вручную
  Future<bool> updateLastReadTime({
    required String chatId,
    DateTime? readTime,
  }) async {
    try {
      print('📱 ChatRepository: Updating last read time for chat $chatId');

      // Отмечаем все сообщения как прочитанные, что обновит last_read_at
      return await markAllUnreadMessagesAsRead(chatId: chatId);
    } catch (e, stackTrace) {
      print('❌ ChatRepository error updating last read time: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить статистику сообщений (прочитанные vs непрочитанные)
  Future<Map<String, int>> getMessageStats({required String chatId}) async {
    try {
      print('📱 ChatRepository: Getting message stats for chat $chatId');

      final summary = await getChatMessageStatusSummary(chatId: chatId);

      return {
        'total': summary['total_messages'] ?? 0,
        'read': summary['read_messages'] ?? 0,
        'unread': summary['unread_messages'] ?? 0,
        'mine': summary['my_messages'] ?? 0,
        'others': summary['other_messages'] ?? 0,
      };
    } catch (e, stackTrace) {
      print('❌ ChatRepository error getting message stats: $e');
      print('❌ Stack trace: $stackTrace');
      return {'total': 0, 'read': 0, 'unread': 0, 'mine': 0, 'others': 0};
    }
  }

  /// Проверить, нужно ли пользователю увидеть уведомление о непрочитанных
  Future<bool> shouldShowUnreadNotification({required String chatId}) async {
    try {
      print(
        '📱 ChatRepository: Checking if should show unread notification for chat $chatId',
      );

      final unreadCount = await getChatUnreadCount(chatId: chatId);
      final hasUnread = await hasUnreadMessages(chatId: chatId);

      return unreadCount > 0 || hasUnread;
    } catch (e, stackTrace) {
      print('❌ ChatRepository error checking unread notification: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Синхронизировать статусы прочитанных сообщений
  Future<bool> syncReadStatuses({
    required String chatId,
    List<String>? readMessageIds,
  }) async {
    try {
      print('📱 ChatRepository: Syncing read statuses for chat $chatId');

      if (readMessageIds != null && readMessageIds.isNotEmpty) {
        // Пометить конкретные сообщения как прочитанные
        return await markMessagesAsRead(
          chatId: chatId,
          messageIds: readMessageIds,
        );
      } else {
        // Пометить все сообщения как прочитанные
        return await markAllUnreadMessagesAsRead(chatId: chatId);
      }
    } catch (e, stackTrace) {
      print('❌ ChatRepository error syncing read statuses: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== ДОПОЛНИТЕЛЬНЫЕ МЕТОДЫ ==========

  Future<List<Message>> getMessagesByDateAndType({
    required String chatId,
    String? date,
    String? type,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📱 ChatRepository: Getting messages for chat $chatId');

      if (date != null) {
        return await getMessagesByDate(
          chatId: chatId,
          date: date,
          limit: limit,
          offset: offset,
        );
      } else if (type != null) {
        return await getMessagesByType(
          chatId: chatId,
          type: type,
          limit: limit,
          offset: offset,
        );
      } else {
        return await getMessages(chatId: chatId, limit: limit, offset: offset);
      }
    } catch (e, stackTrace) {
      print('❌ Error getting messages by date and type: $e');
      print('❌ Stack trace: $stackTrace');
      return [];
    }
  }

  // ========== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ==========

  bool isChannel(Chat chat) {
    return chat.type == 'channel';
  }

  bool isGroup(Chat chat) {
    return chat.type == 'group';
  }

  bool isPrivate(Chat chat) {
    return chat.type == 'private';
  }

  bool canSendMessages(Chat chat, [String? userRole]) {
    if (chat.type == 'private') return true;

    if (chat.type == 'channel') {
      final role = userRole ?? chat.userRole;
      return role == 'owner' || role == 'admin' || role == 'moderator';
    }

    return true;
  }

  Future<String?> getPrivateChatPartnerName(Chat chat) async {
    if (!isPrivate(chat)) return null;

    try {
      final partner = await getConversationPartner(chatId: chat.id);
      return partner?.displayName;
    } catch (e) {
      print('❌ Error getting private chat partner name: $e');
    }

    return null;
  }

  Future<String?> getPrivateChatPartnerAvatar(Chat chat) async {
    if (!isPrivate(chat)) return null;

    try {
      final partner = await getConversationPartner(chatId: chat.id);
      return partner?.avatarUrl;
    } catch (e) {
      print('❌ Error getting private chat partner avatar: $e');
    }

    return null;
  }

  Future<Chat?> createPrivateChatWithUser(User user) async {
    return await createPrivateChat(otherUserId: user.id);
  }

  // ========== ДОПОЛНИТЕЛЬНЫЕ МЕТОДЫ ==========

  Future<bool> canCreateChannel() async {
    try {
      if (userId == null) return false;
      return true;
    } catch (e) {
      print('❌ Error checking channel creation permission: $e');
      return false;
    }
  }

  Future<bool> isChannelMember(String chatId) async {
    try {
      final chat = await getChatInfo(chatId);
      return chat != null && chat.isMember;
    } catch (e) {
      print('❌ Error checking channel membership: $e');
      return false;
    }
  }

  Future<bool> isChannelAdmin(String chatId) async {
    try {
      final chat = await getChatInfo(chatId);
      return chat != null && (chat.isOwner || chat.isAdmin);
    } catch (e) {
      print('❌ Error checking channel admin status: $e');
      return false;
    }
  }

  Future<int> getChannelSubscribersCount(String chatId) async {
    try {
      final chat = await getChatInfo(chatId);
      return chat?.participantsCount ?? 0;
    } catch (e) {
      print('❌ Error getting channel subscribers count: $e');
      return 0;
    }
  }

  Future<String> getChatDisplayAvatar(Chat chat) async {
    if (chat.avatarUrl != null && chat.avatarUrl!.isNotEmpty) {
      return chat.avatarUrl!;
    }

    if (isPrivate(chat)) {
      final partnerAvatar = await getPrivateChatPartnerAvatar(chat);
      if (partnerAvatar != null && partnerAvatar.isNotEmpty) {
        return partnerAvatar;
      }
    }

    return '';
  }

  Future<String> getChatDisplayName(Chat chat) async {
    if (chat.name != null && chat.name!.isNotEmpty) {
      return chat.name!;
    }

    if (isPrivate(chat)) {
      final partnerName = await getPrivateChatPartnerName(chat);
      if (partnerName != null && partnerName.isNotEmpty) {
        return partnerName;
      }
    }

    switch (chat.type) {
      case 'private':
        return 'Приватный чат';
      case 'group':
        return 'Группа';
      case 'channel':
        return 'Канал';
      default:
        return 'Чат';
    }
  }
}
