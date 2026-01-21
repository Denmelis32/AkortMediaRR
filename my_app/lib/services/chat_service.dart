// lib/services/chat_service.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/api/chat_api.dart';
import '../core/models/chat.dart';
import '../core/models/message.dart';
import '../core/models/user_model.dart';
import 'auth_service.dart';

class ChatService {
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;

  late StreamController<List<Chat>> _chatsController;
  final Map<String, List<Message>> _cachedMessages = {}; // Кеш сообщений
  final Map<String, StreamController<List<Message>>> _messagesControllers = {};
  late StreamController<Message> _newMessagesController;
  late StreamController<Chat> _chatUpdatesController;

  User? _currentUser;
  bool _isInitialized = false;

  ChatService._internal() {
    _chatsController = StreamController<List<Chat>>.broadcast();
    _newMessagesController = StreamController<Message>.broadcast();
    _chatUpdatesController = StreamController<Chat>.broadcast();
  }

  Future<void> _ensureInitialized() async {
    if (_isInitialized) return;

    try {
      print('🔧 Initializing ChatService...');

      // Загружаем текущего пользователя
      _currentUser = await AuthService.getUser();

      // Устанавливаем токен если есть
      final token = await AuthService.getToken();
      if (token != null && token.isNotEmpty) {
        ChatApi.setAuthToken(token);
      }

      _isInitialized = true;
      print('✅ ChatService initialized successfully');
    } catch (e) {
      print('❌ Error initializing ChatService: $e');
    }
  }

  // ========== STREAMS ==========

  Stream<List<Chat>> get chatsStream => _chatsController.stream;

  Stream<Message> get newMessagesStream => _newMessagesController.stream;

  Stream<Chat> get chatUpdatesStream => _chatUpdatesController.stream;

  Stream<List<Message>> watchMessages(String chatId) {
    if (!_messagesControllers.containsKey(chatId)) {
      _messagesControllers[chatId] = StreamController<List<Message>>.broadcast();
      // Если есть кешированные сообщения, отправляем их сразу
      if (_cachedMessages.containsKey(chatId)) {
        final messages = _cachedMessages[chatId]!;
        // FIX: Проверяем что messages не null и это List
        if (messages is List<Message>) {
          _messagesControllers[chatId]!.add(messages);
        }
      }
    }
    return _messagesControllers[chatId]!.stream;
  }

  // Получить текущие сообщения чата
  List<Message> getCachedMessages(String chatId) {
    return _cachedMessages[chatId] ?? [];
  }

  // ========== CHAT METHODS ==========

  Future<List<Chat>> getChats({bool refresh = true}) async {
    await _ensureInitialized();

    try {
      print('📋 Getting chats...');

      final response = await ChatApi.getChats();

      if (response.success && response.data != null) {
        final chats = response.data!;

        // Сортируем: сначала с непрочитанными, потом по времени
        chats.sort((a, b) {
          if (a.unreadCount > 0 && b.unreadCount == 0) return -1;
          if (a.unreadCount == 0 && b.unreadCount > 0) return 1;
          return (b.lastMessageAt ?? b.createdAt).compareTo(
              a.lastMessageAt ?? a.createdAt);
        });

        _chatsController.add(chats);
        print('✅ Chats loaded: ${chats.length}');

        return chats;
      } else {
        print('❌ Failed to get chats: ${response.error}');
        return [];
      }
    } catch (e) {
      print('❌ Get chats error: $e');
      return [];
    }
  }

  Future<Chat?> createChat({
    required String type,
    String name = '',
    String? description,
    String? otherUserId,
    bool isPublic = false,
    int maxMembers = 100,
  }) async {
    await _ensureInitialized();

    try {
      print('➕ Creating $type chat...');

      final response = await ChatApi.createChat(
        type: type,
        name: name.isEmpty ? 'Новый чат' : name,
        description: description,
        otherUserId: otherUserId,
        isPublic: isPublic,
        maxMembers: maxMembers,
      );

      if (response.success && response.data != null) {
        final newChat = response.data!;

        print(
            '✅ Chat created successfully: ${newChat.name} (ID: ${newChat.id})');

        // Добавляем в список чатов
        final currentChats = await getChats(refresh: false);
        final updatedChats = [...currentChats, newChat];
        _chatsController.add(updatedChats);

        // Отправляем обновление
        _chatUpdatesController.add(newChat);

        return newChat;
      } else {
        print('❌ Failed to create chat: ${response.error}');
        return null;
      }
    } catch (e) {
      print('❌ Create chat error: $e');
      return null;
    }
  }

  Future<Chat?> getChatInfo(String chatId) async {
    await _ensureInitialized();

    try {
      final response = await ChatApi.getChatInfo(chatId);

      if (response.success && response.data != null) {
        return response.data!;
      }
      return null;
    } catch (e) {
      print('❌ Get chat info error: $e');
      return null;
    }
  }

  // ========== MESSAGE METHODS ==========

  Future<List<Message>> getMessages({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    await _ensureInitialized();

    try {
      print('📋 Getting messages for chat: $chatId');

      final currentUserId = _currentUser?.id ?? '0';
      print('👤 Current user ID for isMine check: $currentUserId');

      final response = await ChatApi.getMessages(
        chatId: chatId,
        limit: limit,
        offset: offset,
        currentUserId: currentUserId,
      );

      if (response.success && response.data != null) {
        List<Message> messages = response.data!;
        print('✅ Got ${messages.length} messages for chat $chatId');

        // FIX: Проверяем что messages - валидный список
        if (messages is! List<Message>) {
          print('⚠️ Messages is not a List<Message>, type: ${messages
              .runtimeType}');
          messages = [];
        }

        // FIX: Фильтруем null значения
        messages = messages.where((message) => message != null).toList();

        // Сохраняем в кеш
        _cachedMessages[chatId] = messages;

        // Отправляем в stream с проверкой
        if (_messagesControllers.containsKey(chatId) && messages.isNotEmpty) {
          final controller = _messagesControllers[chatId]!;
          if (!controller.isClosed) {
            controller.add(messages);
          }
        }

        // Дебаг информация о сообщениях
        if (messages.isNotEmpty) {
          print('📋 First message sample:');
          print('   ID: ${messages.first.id}');
          print('   Content: ${messages.first.content}');
          print('   Sender ID: ${messages.first.sender.id}');
          print('   Is Mine: ${messages.first.isMine}');
          print('   Sender: ${messages.first.sender.username}');
        }

        return messages;
      }

      print('⚠️ No messages returned for chat $chatId');
      return [];
    } catch (e) {
      print('❌ Get messages error: $e');
      print('❌ Stack trace: ${e.toString()}');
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
    String? replyTo,
  }) async {
    await _ensureInitialized();

    try {
      print('📤 Sending message to chat $chatId...');

      final currentUserId = _currentUser?.id ?? '0';

      // 1. Создаем временное сообщение
      final tempMessage = Message.temp(
        chatId: chatId,
        sender: _currentUser ?? User.empty,
        content: content,
      );

      // 2. Добавляем временное сообщение
      _addTempMessage(chatId, tempMessage);

      // 3. Отправляем на сервер
      final response = await ChatApi.sendMessage(
        chatId: chatId,
        content: content,
        messageType: messageType,
        fileUrl: fileUrl,
        fileName: fileName,
        fileSize: fileSize,
        replyTo: replyTo,
        currentUserId: currentUserId,
      );

      if (response.success && response.data != null) {
        final realMessage = response.data!;

        // 4. Заменяем временное сообщение на реальное
        _replaceTempMessage(chatId, tempMessage.id, realMessage);

        // 5. Обновляем чат
        await _updateChatLastMessage(chatId, realMessage);

        print('✅ Message sent successfully: ${realMessage.id}');
        return realMessage;
      } else {
        // 6. Удаляем временное сообщение при ошибке
        _removeTempMessage(chatId, tempMessage.id);
        print('❌ Failed to send message: ${response.error}');
        return null;
      }
    } catch (e) {
      print('❌ Send message error: $e');
      _removeTempMessage(chatId, 'temp_');
      return null;
    }
  }

  void _addTempMessage(String chatId, Message tempMessage) {
    // Добавляем в кеш
    final currentMessages = _cachedMessages[chatId] ?? [];
    final updatedMessages = [...currentMessages, tempMessage];
    _cachedMessages[chatId] = updatedMessages;

    // Отправляем обновление в stream
    if (_messagesControllers.containsKey(chatId)) {
      final controller = _messagesControllers[chatId]!;
      if (!controller.isClosed) {
        controller.add(updatedMessages);
      }
    }

    if (!_newMessagesController.isClosed) {
      _newMessagesController.add(tempMessage);
    }
  }

  void _replaceTempMessage(String chatId, String tempId, Message realMessage) {
    // Обновляем в кеш
    final currentMessages = _cachedMessages[chatId] ?? [];
    final updatedMessages = currentMessages.map((msg) {
      return msg.id == tempId ? realMessage : msg;
    }).toList();
    _cachedMessages[chatId] = updatedMessages;

    // Отправляем обновление в stream
    if (_messagesControllers.containsKey(chatId)) {
      final controller = _messagesControllers[chatId]!;
      if (!controller.isClosed) {
        controller.add(updatedMessages);
      }
    }

    if (!_newMessagesController.isClosed) {
      _newMessagesController.add(realMessage);
    }
  }

  void _removeTempMessage(String chatId, String tempId) {
    // Удаляем из кеш
    final currentMessages = _cachedMessages[chatId] ?? [];
    final updatedMessages = currentMessages
        .where((msg) => !msg.id.startsWith(tempId))
        .toList();
    _cachedMessages[chatId] = updatedMessages;

    // Отправляем обновление в stream
    if (_messagesControllers.containsKey(chatId)) {
      final controller = _messagesControllers[chatId]!;
      if (!controller.isClosed) {
        controller.add(updatedMessages);
      }
    }
  }

  Future<void> _updateChatLastMessage(String chatId, Message message) async {
    try {
      final currentChats = await getChats(refresh: false);
      final updatedChats = currentChats.map((chat) {
        if (chat.id == chatId) {
          return chat.copyWith(
            lastMessageAt: message.createdAt,
            unreadCount: 0,
          );
        }
        return chat;
      }).toList();

      if (!_chatsController.isClosed) {
        _chatsController.add(updatedChats);
      }

      // Также отправляем обновление конкретного чата
      try {
        final updatedChat = updatedChats.firstWhere((chat) =>
        chat.id == chatId);
        if (!_chatUpdatesController.isClosed) {
          _chatUpdatesController.add(updatedChat);
        }
      } catch (e) {
        print('⚠️ Chat $chatId not found in updated chats list');
      }
    } catch (e) {
      print('❌ Update chat last message error: $e');
    }
  }

  Future<bool> joinChat(String chatId) async {
    await _ensureInitialized();

    try {
      final response = await ChatApi.joinChat(chatId);
      return response.success;
    } catch (e) {
      print('❌ Join chat error: $e');
      return false;
    }
  }

  Future<bool> leaveChat(String chatId) async {
    await _ensureInitialized();

    try {
      final response = await ChatApi.leaveChat(chatId);

      if (response.success) {
        // Удаляем из локального списка
        final currentChats = await getChats(refresh: false);
        final updatedChats = currentChats
            .where((chat) => chat.id != chatId)
            .toList();
        if (!_chatsController.isClosed) {
          _chatsController.add(updatedChats);
        }

        // Удаляем из кеша
        _cachedMessages.remove(chatId);

        // Закрываем stream сообщений
        if (_messagesControllers.containsKey(chatId)) {
          _messagesControllers[chatId]!.close();
          _messagesControllers.remove(chatId);
        }

        return true;
      }
      return false;
    } catch (e) {
      print('❌ Leave chat error: $e');
      return false;
    }
  }

  Future<bool> markAsRead({
    required String chatId,
    required List<String> messageIds,
  }) async {
    await _ensureInitialized();

    try {
      final response = await ChatApi.markAsRead(
        chatId: chatId,
        messageIds: messageIds,
      );

      if (response.success) {
        // Обновляем unread count в чате
        final currentChats = await getChats(refresh: false);
        final updatedChats = currentChats.map((chat) {
          if (chat.id == chatId) {
            return chat.copyWith(unreadCount: 0);
          }
          return chat;
        }).toList();

        if (!_chatsController.isClosed) {
          _chatsController.add(updatedChats);
        }
        return true;
      }
      return false;
    } catch (e) {
      print('❌ Mark as read error: $e');
      return false;
    }
  }

  Future<List<Chat>> getPublicChannels({
    String? category,
    String? search,
    int limit = 20,
  }) async {
    await _ensureInitialized();

    try {
      final response = await ChatApi.getPublicChannels(
        category: category,
        search: search,
        limit: limit,
      );

      if (response.success && response.data != null) {
        return response.data!;
      }
      return [];
    } catch (e) {
      print('❌ Get public channels error: $e');
      return [];
    }
  }

  void dispose() {
    if (!_chatsController.isClosed) {
      _chatsController.close();
    }
    if (!_newMessagesController.isClosed) {
      _newMessagesController.close();
    }
    if (!_chatUpdatesController.isClosed) {
      _chatUpdatesController.close();
    }

    for (var controller in _messagesControllers.values) {
      if (!controller.isClosed) {
        controller.close();
      }
    }
    _messagesControllers.clear();

    _cachedMessages.clear();

    print('🗑️ ChatService disposed');
  }
}