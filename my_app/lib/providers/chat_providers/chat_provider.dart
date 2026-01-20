import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:my_app/core/models/chat.dart';
import 'package:my_app/core/models/message.dart';
import '../../services/chat_service.dart';

class ChatProvider with ChangeNotifier {
  // Используем Singleton экземпляр ChatService
  final ChatService _chatService = ChatService();

  List<Chat> _chats = [];
  List<Chat> _filteredChats = [];
  Map<String, List<Message>> _messages = {};
  Map<String, StreamSubscription<List<Message>>> _messageSubscriptions = {};
  Chat? _selectedChat;
  bool _isLoading = false;
  String _searchQuery = '';
  String? _errorMessage;
  StreamSubscription<List<Chat>>? _chatsSubscription;

  // Getters
  List<Chat> get chats => _filteredChats;
  Chat? get selectedChat => _selectedChat;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;

  // Инициализация
  Future<void> initialize() async {
    try {
      // Подписываемся на обновления чатов
      _chatsSubscription = _chatService.chatsStream.listen((chats) {
        if (mounted) {
          _chats = chats;
          _filterChats();
          notifyListeners();
        }
      });

      // Подписываемся на новые сообщения
      _chatService.newMessagesStream.listen((message) {
        if (_messages.containsKey(message.chatId)) {
          _messages[message.chatId] = [..._messages[message.chatId]!, message];
          _updateChatLastMessage(message.chatId, message);
          notifyListeners();
        }
      });
    } catch (e) {
      _errorMessage = 'Ошибка инициализации чата: $e';
      notifyListeners();
    }
  }

  // Получить сообщения для чата
  List<Message> getMessages(String chatId) {
    return _messages[chatId] ?? [];
  }

  // Подписаться на сообщения чата
  void subscribeToMessages(String chatId) {
    if (!_messageSubscriptions.containsKey(chatId)) {
      _messageSubscriptions[chatId] = _chatService.watchMessages(chatId).listen((messages) {
        if (mounted) {
          _messages[chatId] = messages;
          notifyListeners();
        }
      });
    }
  }

  // Отписаться от сообщений чата
  void unsubscribeFromMessages(String chatId) {
    _messageSubscriptions[chatId]?.cancel();
    _messageSubscriptions.remove(chatId);
  }

  // Загрузить чаты
  Future<void> loadChats() async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await _chatService.getChats();
      // Обновление происходит через stream
    } catch (e) {
      _errorMessage = 'Ошибка загрузки чатов: $e';
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // Создать новый чат
  Future<Chat?> createChat({
    required String type,
    String? name,
    String? description,
    String? otherUserId,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      print('📤 Creating chat via ChatApi...');
      print('📤 Type: $type, Name: $name');

      final chat = await _chatService.createChat(
        type: type,
        name: name ?? 'Новый чат',
        description: description,
        otherUserId: otherUserId,
      );

      if (chat != null) {
        print('✅ Chat created successfully via ChatService');
        print('✅ Chat ID from service: ${chat.id}');
        print('✅ Chat type: ${chat.type}');
        print('✅ Chat name: ${chat.name}');

        _selectedChat = chat;

        // Подписываемся на сообщения нового чата
        subscribeToMessages(chat.id);

        // Немедленно загружаем чаты для обновления списка
        await loadChats();

        notifyListeners();

        return chat;
      } else {
        _errorMessage = 'Не удалось создать чат: сервер вернул null';
        print('❌ Chat creation failed: $_errorMessage');
        notifyListeners();
        return null;
      }
    } catch (e) {
      _errorMessage = 'Ошибка создания чата: $e';
      print('❌ Chat creation error: $_errorMessage');
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // Выбрать чат
  void selectChat(Chat chat) {
    print('🎯 Selecting chat: ${chat.name} (ID: ${chat.id})');
    _selectedChat = chat;

    // Подписываемся на сообщения выбранного чата
    subscribeToMessages(chat.id);

    // Загружаем сообщения если их нет
    if (!_messages.containsKey(chat.id)) {
      _loadChatMessages(chat.id);
    }

    // Отмечаем все сообщения как прочитанные
    final unreadMessages = getMessages(chat.id)
        .where((m) => !m.isMine && !m.isRead)
        .map((m) => m.id)
        .toList();

    if (unreadMessages.isNotEmpty) {
      markAsRead(chat.id, unreadMessages);
    }

    notifyListeners();
  }

  // Загрузить сообщения чата
  Future<void> _loadChatMessages(String chatId) async {
    try {
      print('📤 Loading messages for chat: $chatId');
      final messages = await _chatService.getMessages(chatId: chatId);
      _messages[chatId] = messages;
      print('✅ Messages loaded: ${messages.length}');
      notifyListeners();
    } catch (e) {
      print('❌ Ошибка загрузки сообщений чата $chatId: $e');
    }
  }

  // Отправить сообщение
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
      print('📤 Sending message to chat: $chatId');
      print('📤 Content: $content');

      final message = await _chatService.sendMessage(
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

      if (message != null) {
        print('✅ Message sent successfully: ${message.id}');
        // Обновление происходит через stream
        return message;
      } else {
        _errorMessage = 'Не удалось отправить сообщение';
        print('❌ Send message failed: $_errorMessage');
        notifyListeners();
      }

      return null;
    } catch (e) {
      _errorMessage = 'Ошибка отправки сообщения: $e';
      print('❌ Send message error: $_errorMessage');
      notifyListeners();
      return null;
    }
  }

  // Обновить последнее сообщение в чате
  void _updateChatLastMessage(String chatId, Message message) {
    final index = _chats.indexWhere((c) => c.id == chatId);
    if (index != -1) {
      final updatedChat = _chats[index].copyWith(
        lastMessageAt: message.createdAt,
        unreadCount: message.isMine ? 0 : _chats[index].unreadCount + 1,
      );
      _chats[index] = updatedChat;
      _filterChats();
    }
  }

  // Поиск чатов
  void searchChats(String query) {
    _searchQuery = query.trim();
    _filterChats();
    notifyListeners();
  }

  // Фильтрация чатов
  void _filterChats() {
    if (_searchQuery.isEmpty) {
      _filteredChats = List.from(_chats);
    } else {
      _filteredChats = _chats.where((chat) {
        final name = chat.name.toLowerCase();
        final description = chat.description?.toLowerCase() ?? '';
        final query = _searchQuery.toLowerCase();

        return name.contains(query) || description.contains(query);
      }).toList();
    }

    // Сортировка: сначала с непрочитанными, потом по времени
    _filteredChats.sort((a, b) {
      if (a.hasUnread && !b.hasUnread) return -1;
      if (!a.hasUnread && b.hasUnread) return 1;
      return (b.lastMessageAt ?? b.createdAt).compareTo(a.lastMessageAt ?? a.createdAt);
    });
  }

  // Отметить сообщения как прочитанные
  Future<void> markAsRead(String chatId, List<String> messageIds) async {
    try {
      print('📤 Marking messages as read in chat: $chatId');
      await _chatService.markAsRead(
        chatId: chatId,
        messageIds: messageIds,
      );

      // Обновляем unread count в локальном чате
      final index = _chats.indexWhere((c) => c.id == chatId);
      if (index != -1 && _chats[index].unreadCount > 0) {
        final updatedChat = _chats[index].copyWith(unreadCount: 0);
        _chats[index] = updatedChat;
        _filterChats();
        notifyListeners();
      }
    } catch (e) {
      print('❌ Ошибка отметки как прочитано: $e');
    }
  }

  // Получить информацию о чате с сервера
  Future<Chat?> getChatInfo(String chatId) async {
    try {
      print('📤 Getting chat info for: $chatId');
      return await _chatService.getChatInfo(chatId);
    } catch (e) {
      print('❌ Ошибка получения информации о чате: $e');
      return null;
    }
  }

  // Обновить чат
  Future<bool> updateChat(Chat chat) async {
    try {
      print('📤 Updating chat: ${chat.id}');
      final success = await _chatService.updateChat(chat);
      if (success) {
        // Обновляем в локальном списке
        final index = _chats.indexWhere((c) => c.id == chat.id);
        if (index != -1) {
          _chats[index] = chat;
          _filterChats();
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Ошибка обновления чата: $e';
      notifyListeners();
      return false;
    }
  }

  // Удалить чат
  Future<bool> deleteChat(String chatId) async {
    try {
      print('📤 Deleting chat: $chatId');
      final success = await _chatService.deleteChat(chatId);
      if (success) {
        // Удаляем из локального списка
        _chats.removeWhere((chat) => chat.id == chatId);
        _filterChats();

        // Отписываемся от сообщений
        unsubscribeFromMessages(chatId);

        // Удаляем сообщения
        _messages.remove(chatId);

        // Если удаленный чат был выбран, сбрасываем выбор
        if (_selectedChat?.id == chatId) {
          _selectedChat = null;
        }

        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Ошибка удаления чата: $e';
      notifyListeners();
      return false;
    }
  }

  // Обновить сообщение (например, при редактировании)
  Future<bool> updateMessage(Message message) async {
    try {
      final success = await _chatService.updateMessage(message);
      if (success && _messages.containsKey(message.chatId)) {
        final messages = _messages[message.chatId]!;
        final index = messages.indexWhere((m) => m.id == message.id);
        if (index != -1) {
          messages[index] = message;
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (e) {
      print('❌ Ошибка обновления сообщения: $e');
      return false;
    }
  }

  // Установить загрузку
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Очистить ошибку
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Очистить поиск
  void clearSearch() {
    _searchQuery = '';
    _filterChats();
    notifyListeners();
  }

  // Очистить данные
  void clearData() {
    // Отписываемся от всех stream'ов
    _chatsSubscription?.cancel();
    _chatsSubscription = null;

    for (var subscription in _messageSubscriptions.values) {
      subscription.cancel();
    }
    _messageSubscriptions.clear();

    // Очищаем данные
    _chats.clear();
    _filteredChats.clear();
    _messages.clear();
    _selectedChat = null;
    _searchQuery = '';
    _errorMessage = null;

    notifyListeners();
  }

  // Проверка, что provider все еще активен
  bool get mounted => true;

  @override
  void dispose() {
    _chatsSubscription?.cancel();

    for (var subscription in _messageSubscriptions.values) {
      subscription.cancel();
    }
    _messageSubscriptions.clear();

    // Не вызываем _chatService.dispose() - он Singleton
    super.dispose();
  }
}