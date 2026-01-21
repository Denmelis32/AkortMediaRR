// lib/providers/chat_providers/chat_provider.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../services/chat_service.dart';
import '../../core/models/chat.dart';
import '../../core/models/message.dart';

class ChatProvider with ChangeNotifier {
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
      final chat = await _chatService.createChat(
        type: type,
        name: name ?? 'Новый чат',
        description: description,
        otherUserId: otherUserId,
      );

      if (chat != null) {
        _selectedChat = chat;
        subscribeToMessages(chat.id);
        await loadChats();
        notifyListeners();
        return chat;
      } else {
        _errorMessage = 'Не удалось создать чат';
        notifyListeners();
        return null;
      }
    } catch (e) {
      _errorMessage = 'Ошибка создания чата: $e';
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // Выбрать чат
  void selectChat(Chat chat) {
    _selectedChat = chat;
    subscribeToMessages(chat.id);

    // Загружаем сообщения если их нет
    if (!_messages.containsKey(chat.id)) {
      _loadChatMessages(chat.id);
    }

    notifyListeners();
  }

  // Загрузить сообщения чата
  Future<void> _loadChatMessages(String chatId) async {
    try {
      final messages = await _chatService.getMessages(chatId: chatId);
      _messages[chatId] = messages;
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
    String? replyTo,
  }) async {
    try {
      final message = await _chatService.sendMessage(
        chatId: chatId,
        content: content,
        messageType: messageType,
        fileUrl: fileUrl,
        fileName: fileName,
        fileSize: fileSize,
        replyTo: replyTo,
      );

      return message;
    } catch (e) {
      _errorMessage = 'Ошибка отправки сообщения: $e';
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

  // Получить информацию о чате
  Future<Chat?> getChatInfo(String chatId) async {
    try {
      return await _chatService.getChatInfo(chatId);
    } catch (e) {
      print('❌ Ошибка получения информации о чате: $e');
      return null;
    }
  }

  // Присоединиться к чату
  Future<bool> joinChat(String chatId) async {
    try {
      return await _chatService.joinChat(chatId);
    } catch (e) {
      _errorMessage = 'Ошибка присоединения к чату: $e';
      notifyListeners();
      return false;
    }
  }

  // Выйти из чата
  Future<bool> leaveChat(String chatId) async {
    try {
      final success = await _chatService.leaveChat(chatId);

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
      }

      return success;
    } catch (e) {
      _errorMessage = 'Ошибка выхода из чата: $e';
      notifyListeners();
      return false;
    }
  }

  // Получить публичные каналы
  Future<List<Chat>> getPublicChannels({
    String? category,
    String? search,
    int limit = 20,
  }) async {
    try {
      return await _chatService.getPublicChannels(
        category: category,
        search: search,
        limit: limit,
      );
    } catch (e) {
      print('❌ Ошибка получения публичных каналов: $e');
      return [];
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

  // Проверка, что provider все еще активен
  bool get mounted => true;

  @override
  void dispose() {
    _chatsSubscription?.cancel();

    for (var subscription in _messageSubscriptions.values) {
      subscription.cancel();
    }
    _messageSubscriptions.clear();

    _chatService.dispose();
    super.dispose();
  }
}