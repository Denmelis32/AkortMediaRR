import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/chat_api.dart';
import '../core/models/chat.dart';
import '../core/models/message.dart';
import '../core/models/user_model.dart';
import '../../services/auth_service.dart'; // Добавьте этот импорт

class ChatService {
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;

  late ChatApi _chatApi;
  User? _currentUser;

  bool _isDisposed = false;
  bool _isInitializing = false;
  Completer<void>? _initCompleter;

  // Stream контроллеры
  StreamController<List<Chat>>? _chatsController;
  final Map<String, StreamController<List<Message>>> _messagesControllers = {};
  StreamController<Chat>? _chatUpdatesController;
  StreamController<Message>? _newMessagesController;

  ChatService._internal() {
    _init();
  }

  Future<void> _init() async {
    if (_isDisposed) {
      _reinitialize();
      return;
    }

    // Гарантируем однократную инициализацию
    if (_initCompleter != null) {
      return _initCompleter!.future;
    }

    _initCompleter = Completer<void>();
    _isInitializing = true;

    try {
      if (kDebugMode) {
        print('🔄 Initializing ChatService...');
      }

      _chatApi = ChatApi();
      await _loadCurrentUser();
      await _setupToken();

      // Создаем контроллеры только если они еще не созданы
      _chatsController ??= StreamController<List<Chat>>.broadcast();
      _chatUpdatesController ??= StreamController<Chat>.broadcast();
      _newMessagesController ??= StreamController<Message>.broadcast();

      if (kDebugMode) {
        print('✅ ChatService initialized successfully');
      }

      _initCompleter!.complete();
    } catch (e) {
      if (kDebugMode) {
        print('❌ ChatService initialization error: $e');
      }
      _initCompleter!.completeError(e);
      rethrow;
    } finally {
      _isInitializing = false;
    }
  }

  void _reinitialize() {
    _chatsController = StreamController<List<Chat>>.broadcast();
    _chatUpdatesController = StreamController<Chat>.broadcast();
    _newMessagesController = StreamController<Message>.broadcast();
    _messagesControllers.clear();
    _isDisposed = false;
    _initCompleter = null;
    _isInitializing = false;
  }

  Future<void> _loadCurrentUser() async {
    try {
      // Используем AuthService для получения пользователя
      _currentUser = await AuthService.getUser();

      if (_currentUser != null) {
        if (kDebugMode) {
          print('👤 Current user loaded from AuthService: ${_currentUser!.email}');
          print('👤 Current user ID: ${_currentUser!.id}, Type: ${_currentUser!.id.runtimeType}');
        }
      } else {
        if (kDebugMode) {
          print('👤 No user found via AuthService');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error loading current user: $e');
      }
      _currentUser = null;
    }
  }

  Future<void> _setupToken() async {
    try {
      // Используем AuthService для получения токена
      final token = await AuthService.getToken();

      if (token != null && token.isNotEmpty) {
        ChatApi.setAuthToken(token);
        if (kDebugMode) {
          print('🔑 Token set in ChatApi (Dio) from AuthService');
        }
      } else {
        if (kDebugMode) {
          print('⚠️ No token found in AuthService');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error setting token: $e');
      }
    }
  }

  // ========== STREAMS ==========

  Stream<List<Chat>> get chatsStream {
    if (_chatsController == null || _chatsController!.isClosed) {
      _chatsController = StreamController<List<Chat>>.broadcast();
    }
    return _chatsController!.stream;
  }

  Stream<List<Message>> watchMessages(String chatId) {
    if (!_messagesControllers.containsKey(chatId) ||
        _messagesControllers[chatId]!.isClosed) {
      _messagesControllers[chatId] = StreamController<List<Message>>.broadcast();
      // Загружаем начальные сообщения
      _loadInitialMessages(chatId);
    }
    return _messagesControllers[chatId]!.stream;
  }

  Stream<Chat> get chatUpdatesStream {
    if (_chatUpdatesController == null || _chatUpdatesController!.isClosed) {
      _chatUpdatesController = StreamController<Chat>.broadcast();
    }
    return _chatUpdatesController!.stream;
  }

  Stream<Message> get newMessagesStream {
    if (_newMessagesController == null || _newMessagesController!.isClosed) {
      _newMessagesController = StreamController<Message>.broadcast();
    }
    return _newMessagesController!.stream;
  }

  // ========== CHAT METHODS ==========

  Future<List<Chat>> getChats({bool refresh = true}) async {
    try {
      // Ждем инициализации если она еще в процессе
      if (_isInitializing && _initCompleter != null) {
        await _initCompleter!.future;
      }

      if (kDebugMode) {
        print('📋 Getting chats...');
      }

      final response = await ChatApi.getChats();

      if (response.success && response.data != null) {
        final chats = response.data!;

        // Сортируем: сначала с непрочитанными, потом по времени
        chats.sort((a, b) {
          if (a.hasUnread && !b.hasUnread) return -1;
          if (!a.hasUnread && b.hasUnread) return 1;
          return b.lastMessageAt?.compareTo(a.lastMessageAt ?? DateTime(0)) ?? 0;
        });

        // Отправляем в stream
        _safeAddToChatsController(chats);

        if (kDebugMode) {
          print('✅ Chats loaded: ${chats.length}');
        }

        return chats;
      } else {
        if (kDebugMode) {
          print('❌ Failed to get chats: ${response.error}');
        }
        return [];
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Get chats error: $e');
      }
      return [];
    }
  }

  Future<Chat?> createChat({
    required String type,
    String name = '',
    String? description,
    String? otherUserId,
    String? avatarUrl,
    bool isPublic = false,
    int maxMembers = 100,
  }) async {
    try {
      // Ждем инициализации если она еще в процессе
      if (_isInitializing && _initCompleter != null) {
        await _initCompleter!.future;
      }

      if (kDebugMode) {
        print('➕ Creating $type chat...');
      }

      final response = await ChatApi.createChat(
        type: type,
        name: name.isEmpty ? 'Новый чат' : name,
        description: description,
        otherUserId: otherUserId,
        avatarUrl: avatarUrl,
        isPublic: isPublic,
        maxMembers: maxMembers,
      );

      if (response.success && response.data != null) {
        final newChat = response.data!;

        // Добавляем в список чатов
        final currentChats = await getChats(refresh: false);
        final updatedChats = [...currentChats, newChat];
        _safeAddToChatsController(updatedChats);

        // Отправляем обновление
        _safeAddToChatUpdatesController(newChat);

        if (kDebugMode) {
          print('✅ Chat created: ${newChat.name} (ID: ${newChat.id})');
        }

        return newChat;
      } else {
        if (kDebugMode) {
          print('❌ Failed to create chat: ${response.error}');
        }
        return null;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Create chat error: $e');
      }
      return null;
    }
  }

  Future<Chat?> getChatInfo(String chatId) async {
    try {
      if (_isInitializing && _initCompleter != null) {
        await _initCompleter!.future;
      }

      final response = await ChatApi.getChatInfo(chatId);

      if (response.success && response.data != null) {
        return response.data!;
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Get chat info error: $e');
      }
      return null;
    }
  }

  Future<bool> updateChat(Chat chat) async {
    try {
      if (_isInitializing && _initCompleter != null) {
        await _initCompleter!.future;
      }

      final response = await ChatApi.updateChat(
        chatId: chat.id,
        name: chat.name,
        description: chat.description,
        avatarUrl: chat.avatarUrl,
        isPublic: chat.isPublic,
        maxMembers: chat.maxMembers,
        settings: chat.settings,
      );

      if (response.success && response.data != null) {
        final updatedChat = response.data!;

        // Обновляем в списке
        final currentChats = await getChats(refresh: false);
        final updatedChats = currentChats.map((c) => c.id == updatedChat.id ? updatedChat : c).toList();
        _safeAddToChatsController(updatedChats);

        // Отправляем обновление
        _safeAddToChatUpdatesController(updatedChat);

        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Update chat error: $e');
      }
      return false;
    }
  }

  // ========== MESSAGE METHODS ==========

  Future<void> _loadInitialMessages(String chatId) async {
    try {
      if (_isInitializing && _initCompleter != null) {
        await _initCompleter!.future;
      }

      final messages = await getMessages(chatId: chatId);
      _safeAddToMessagesController(chatId, messages);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Load initial messages error: $e');
      }
    }
  }

  Future<List<Message>> getMessages({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      if (_isInitializing && _initCompleter != null) {
        await _initCompleter!.future;
      }

      if (_currentUser == null) {
        await _loadCurrentUser();
      }

      final response = await ChatApi.getMessages(
        chatId: chatId,
        limit: limit,
        offset: offset,
        currentUserId: _currentUser?.id ?? '0',
      );

      if (response.success && response.data != null) {
        return response.data!;
      }
      return [];
    } catch (e) {
      if (kDebugMode) {
        print('❌ Get messages error: $e');
      }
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
      if (_isInitializing && _initCompleter != null) {
        await _initCompleter!.future;
      }

      if (_currentUser == null) {
        await _loadCurrentUser();
      }

      if (kDebugMode) {
        print('📤 Sending message to chat $chatId...');
      }

      // Создаем временное сообщение для мгновенного отображения
      final tempMessage = Message(
        id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
        chatId: chatId,
        sender: _currentUser ?? User.empty,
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
        createdAt: DateTime.now(),
        status: 'sending',
        isMine: true,
      );

      // Немедленно добавляем временное сообщение
      final currentMessages = await getMessages(chatId: chatId);
      final updatedMessages = [...currentMessages, tempMessage];
      _safeAddToMessagesController(chatId, updatedMessages);
      _safeAddToNewMessagesController(tempMessage);

      // Отправляем на сервер
      final response = await ChatApi.sendMessage(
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
        currentUserId: _currentUser?.id ?? '0',
      );

      if (response.success && response.data != null) {
        final realMessage = response.data!;

        // Заменяем временное сообщение на реальное
        final messagesWithoutTemp = currentMessages.where((m) => !m.id.startsWith('temp_')).toList();
        final finalMessages = [...messagesWithoutTemp, realMessage];
        _safeAddToMessagesController(chatId, finalMessages);

        // Обновляем последнее сообщение в чате
        await _updateChatLastMessage(chatId, realMessage);

        if (kDebugMode) {
          print('✅ Message sent: ${realMessage.id}');
        }

        return realMessage;
      } else {
        // Удаляем временное сообщение при ошибке
        final messagesWithoutTemp = currentMessages.where((m) => !m.id.startsWith('temp_')).toList();
        _safeAddToMessagesController(chatId, messagesWithoutTemp);

        if (kDebugMode) {
          print('❌ Failed to send message: ${response.error}');
        }
        return null;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Send message error: $e');
      }
      return null;
    }
  }

  Future<void> _updateChatLastMessage(String chatId, Message message) async {
    try {
      if (_isInitializing && _initCompleter != null) {
        await _initCompleter!.future;
      }

      final currentChats = await getChats(refresh: false);
      final updatedChats = currentChats.map((chat) {
        if (chat.id == chatId) {
          return chat.copyWith(
            lastMessageAt: message.createdAt,
            unreadCount: chat.userRole == 'owner' ? 0 : chat.unreadCount + 1,
          );
        }
        return chat;
      }).toList();

      _safeAddToChatsController(updatedChats);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Update chat last message error: $e');
      }
    }
  }

  Future<bool> markAsRead({
    required String chatId,
    required List<String> messageIds,
  }) async {
    try {
      if (_isInitializing && _initCompleter != null) {
        await _initCompleter!.future;
      }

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

        _safeAddToChatsController(updatedChats);

        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Mark as read error: $e');
      }
      return false;
    }
  }

  Future<bool> deleteChat(String chatId) async {
    try {
      if (_isInitializing && _initCompleter != null) {
        await _initCompleter!.future;
      }

      final response = await ChatApi.deleteChat(chatId);

      if (response.success) {
        // Удаляем из списка
        final currentChats = await getChats(refresh: false);
        final updatedChats = currentChats.where((chat) => chat.id != chatId).toList();
        _safeAddToChatsController(updatedChats);

        // Закрываем stream сообщений
        if (_messagesControllers.containsKey(chatId)) {
          _messagesControllers[chatId]?.close();
          _messagesControllers.remove(chatId);
        }

        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Delete chat error: $e');
      }
      return false;
    }
  }

  Future<bool> updateMessage(Message message) async {
    try {
      if (_isInitializing && _initCompleter != null) {
        await _initCompleter!.future;
      }

      // Обновляем в локальном списке
      if (_messagesControllers.containsKey(message.chatId)) {
        final currentMessages = await getMessages(chatId: message.chatId);
        final updatedMessages = currentMessages.map((m) => m.id == message.id ? message : m).toList();
        _safeAddToMessagesController(message.chatId, updatedMessages);
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Update message error: $e');
      }
      return false;
    }
  }

  // ========== БЕЗОПАСНЫЕ МЕТОДЫ ДЛЯ РАБОТЫ С STREAM CONTROLLERS ==========

  void _safeAddToChatsController(List<Chat> chats) {
    if (_chatsController != null && !_chatsController!.isClosed && !_isDisposed) {
      _chatsController!.add(chats);
    } else if (kDebugMode) {
      print('⚠️ Chats controller is closed or disposed');
    }
  }

  void _safeAddToMessagesController(String chatId, List<Message> messages) {
    if (_messagesControllers.containsKey(chatId) &&
        !_messagesControllers[chatId]!.isClosed && !_isDisposed) {
      _messagesControllers[chatId]!.add(messages);
    } else if (kDebugMode) {
      print('⚠️ Messages controller for chat $chatId is closed or disposed');
    }
  }

  void _safeAddToNewMessagesController(Message message) {
    if (_newMessagesController != null &&
        !_newMessagesController!.isClosed && !_isDisposed) {
      _newMessagesController!.add(message);
    } else if (kDebugMode) {
      print('⚠️ New messages controller is closed or disposed');
    }
  }

  void _safeAddToChatUpdatesController(Chat chat) {
    if (_chatUpdatesController != null &&
        !_chatUpdatesController!.isClosed && !_isDisposed) {
      _chatUpdatesController!.add(chat);
    } else if (kDebugMode) {
      print('⚠️ Chat updates controller is closed or disposed');
    }
  }

  void addTestMessage(String chatId, Message message) {
    if (_messagesControllers.containsKey(chatId) &&
        !_messagesControllers[chatId]!.isClosed) {
      _messagesControllers[chatId]!.add([message]);
      _safeAddToNewMessagesController(message);
    }
  }

  void dispose() {
    if (_isDisposed) return;

    _chatsController?.close();
    _chatUpdatesController?.close();
    _newMessagesController?.close();

    for (var controller in _messagesControllers.values) {
      controller.close();
    }
    _messagesControllers.clear();

    _isDisposed = true;

    if (kDebugMode) {
      print('🗑️ ChatService disposed');
    }
  }
}