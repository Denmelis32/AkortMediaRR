// lib/providers/chat_providers/chat_provider.dart - ПОЛНОСТЬЮ ОБНОВЛЕННЫЙ ФАЙЛ
import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/api/api_service_chat.dart';
import '../../core/models/model_parser.dart';
import '../../repositories/chat_repository.dart';
import '../../services/chat_service.dart';
import '../../core/models/chat_models/chat.dart';
import '../../core/models/chat_models/message.dart';
import '../../core/models/user_model.dart';
import '../auth_provider.dart';

enum ChatLoadingState {
  idle,
  loading,
  loadingMore,
  refreshing,
  error,
}

enum MessageLoadingState {
  idle,
  loading,
  loadingMore,
  sending,
  editing,
  deleting,
  error,
}

enum ParticipantsLoadingState {
  idle,
  loading,
  loadingMore,
  error,
}

enum SearchLoadingState {
  idle,
  loading,
  error,
}

enum ModeratorActionState {
  idle,
  banning,
  unbanning,
  muting,
  changingRole,
  error,
}

enum FileActionState {
  idle,
  uploading,
  deleting,
  error,
}

class ChatProvider with ChangeNotifier {
  // Сервисы и репозитории
  late ChatService _chatService;
  late ChatRepository _chatRepository;
  late AuthProvider _authProvider;

  // Состояния
  ChatLoadingState _chatState = ChatLoadingState.idle;
  MessageLoadingState _messageState = MessageLoadingState.idle;
  ParticipantsLoadingState _participantsState = ParticipantsLoadingState.idle;
  SearchLoadingState _searchState = SearchLoadingState.idle;
  ModeratorActionState _moderatorState = ModeratorActionState.idle;
  FileActionState _fileState = FileActionState.idle;

  // Stream событий чата
  Stream<Map<String, dynamic>> get chatEventsStream =>
      _chatService.chatEventsStream;

  // Коллекции данных
  List<Chat> _chats = [];
  List<Chat> _filteredChats = [];
  Map<String, List<Message>> _messages = {};
  Map<String, List<User>> _participants = {};
  List<Chat> _publicChannels = [];
  List<dynamic> _searchResults = [];
  List<dynamic> _bannedUsers = [];
  List<dynamic> _mediaFiles = [];
  List<dynamic> _bookmarks = [];
  List<dynamic> _activityFeed = [];
  List<dynamic> _crossPosts = [];

  // Тайпинг статусы
  final Map<String, Map<String, dynamic>> _typingStatus = {};
  Timer? _typingTimer;

  bool _disposed = false;

  // Пагинация и флаги
  Map<String, bool> _hasMoreMessages = {};
  Map<String, bool> _messagesLoadingMore = {};
  Map<String, bool> _participantsLoadingMore = {};
  Map<String, bool> _hasMoreParticipants = {};
  Map<String, bool> _mediaLoadingMore = {};
  Map<String, bool> _hasMoreMedia = {};

  int _chatPage = 0;
  final int _chatPageSize = 20;
  bool _hasMoreChats = true;
  bool _chatsLoadingMore = false;

  Map<String, int> _participantsPage = {};
  Map<String, int> _mediaPage = {};
  Map<String, int> _crossPostsPage = {};
  final int _participantsPageSize = 50;
  final int _mediaPageSize = 30;
  final int _crossPostsPageSize = 20;

  // Текущий контекст
  Chat? _selectedChat;
  String _searchQuery = '';
  String? _errorMessage;
  User? _currentUser;

  // Подписки
  StreamSubscription<List<Chat>>? _chatsSubscription;
  StreamSubscription<Message>? _newMessagesSubscription;
  StreamSubscription<Chat>? _chatUpdatesSubscription;
  StreamSubscription<Map<String, dynamic>>? _chatEventsSubscription;

  // ========== ГЕТТЕРЫ ==========

  List<Chat> get chats => List.unmodifiable(_filteredChats);

  List<Chat> get allChats => List.unmodifiable(_chats);

  List<Chat> get publicChannels => List.unmodifiable(_publicChannels);

  List<dynamic> get searchResults => List.unmodifiable(_searchResults);

  List<dynamic> get bannedUsers => List.unmodifiable(_bannedUsers);

  List<dynamic> get mediaFiles => List.unmodifiable(_mediaFiles);

  List<dynamic> get bookmarks => List.unmodifiable(_bookmarks);

  List<dynamic> get activityFeed => List.unmodifiable(_activityFeed);

  List<dynamic> get crossPosts => List.unmodifiable(_crossPosts);

  Chat? get selectedChat => _selectedChat;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;

  User? get currentUser => _currentUser;

  ChatLoadingState get chatState => _chatState;

  MessageLoadingState get messageState => _messageState;

  ParticipantsLoadingState get participantsState => _participantsState;

  SearchLoadingState get searchState => _searchState;

  ModeratorActionState get moderatorState => _moderatorState;

  FileActionState get fileState => _fileState;

  bool get hasMoreChats => _hasMoreChats;

  bool get chatsLoadingMore => _chatsLoadingMore;

  // Статусы печатания для выбранного чата
  Map<String, dynamic> get typingStatusForSelectedChat {
    if (_selectedChat == null) return {};
    return _typingStatus[_selectedChat!.id] ?? {};
  }

  // Проверяет, печатает ли конкретный пользователь в выбранном чате
  bool isUserTyping(String userId) {
    if (_selectedChat == null) return false;
    final chatStatus = _typingStatus[_selectedChat!.id];
    if (chatStatus == null || !chatStatus.containsKey(userId)) return false;

    final status = chatStatus[userId] as Map<String, dynamic>;
    final isTyping = status['isTyping'] as bool? ?? false;
    final timestamp = status['timestamp'] as int? ?? 0;

    // Проверяем, не устарел ли статус (больше 5 секунд)
    final now = DateTime
        .now()
        .millisecondsSinceEpoch;
    return isTyping && (now - timestamp) < 5000;
  }

  List<Message>? get selectedChatMessages {
    if (_selectedChat == null) return null;
    return _messages[_selectedChat!.id];
  }

  List<User>? get selectedChatParticipants {
    if (_selectedChat == null) return null;
    return _participants[_selectedChat!.id];
  }

  bool get hasMoreMessagesForSelectedChat {
    if (_selectedChat == null) return false;
    return _hasMoreMessages[_selectedChat!.id] ?? false;
  }

  bool get isLoadingMoreMessagesForSelectedChat {
    if (_selectedChat == null) return false;
    return _messagesLoadingMore[_selectedChat!.id] ?? false;
  }

  bool get hasMoreParticipantsForSelectedChat {
    if (_selectedChat == null) return false;
    return _hasMoreParticipants[_selectedChat!.id] ?? false;
  }

  bool get isLoadingMoreParticipantsForSelectedChat {
    if (_selectedChat == null) return false;
    return _participantsLoadingMore[_selectedChat!.id] ?? false;
  }

  bool get hasMoreMediaForSelectedChat {
    if (_selectedChat == null) return false;
    return _hasMoreMedia[_selectedChat!.id] ?? false;
  }

  bool get isLoadingMoreMediaForSelectedChat {
    if (_selectedChat == null) return false;
    return _mediaLoadingMore[_selectedChat!.id] ?? false;
  }

  // ========== КОНСТРУКТОР И ИНИЦИАЛИЗАЦИЯ ==========

  ChatProvider({required AuthProvider authProvider}) {
    _authProvider = authProvider;
  }

  Future<void> initialize() async {
    try {
      print('🔄 ChatProvider: Начало инициализации...');
      _setChatState(ChatLoadingState.loading);

      // Получаем текущего пользователя
      _currentUser = _authProvider.user;

      if (_currentUser == null) {
        throw Exception('Пользователь не авторизован');
      }

      // Создаем репозиторий и сервис
      _chatRepository = ChatRepository(userId: _currentUser!.id);
      _chatService = ChatService(
        repository: _chatRepository,
        authProvider: _authProvider,
      );

      // Инициализируем сервис
      await _chatService.initialize();

      // Настраиваем подписки
      _setupSubscriptions();

      // Загружаем начальные данные
      await _loadInitialChats();

      // Загружаем начальные статистики
      await _loadInitialData();

      _setChatState(ChatLoadingState.idle);
      print('✅ ChatProvider: Инициализация успешно завершена');
    } catch (e, stackTrace) {
      print('❌ ChatProvider: Ошибка инициализации: $e');
      print('❌ Stack trace: $stackTrace');
      _setError('Ошибка инициализации чатов: ${e.toString()}');
      _setChatState(ChatLoadingState.error);
    }
  }

  Future<void> _loadInitialData() async {
    try {
      // Загружаем статистику пользователя
      final userStats = await _chatService.getUserStats();
      print('📊 User stats: $userStats');

      // Загружаем статистику непрочитанных
      final unreadStats = await _chatService.getUnreadStats();
      print('📊 Unread stats: $unreadStats');

      // Загружаем закладки
      await loadBookmarks();

      // Загружаем ленту активности
      await loadActivityFeed();
    } catch (e) {
      print('⚠️ Error loading initial data: $e');
    }
  }

  void _setupSubscriptions() {
    print('🔌 ChatProvider: Настройка подписок...');

    // Подписка на обновления списка чатов
    _chatsSubscription = _chatService.chatsStream.listen((chats) {
      print(
          '📨 ChatProvider: Получено обновление списка чатов (${chats.length})');
      _chats = chats;
      _filterChats();
      notifyListeners();
    });

    // Подписка на новые сообщения
    _newMessagesSubscription = _chatService.newMessagesStream.listen((message) {
      print('📨 ChatProvider: Новое сообщение: ${message.id} в чате ${message
          .chatId}');
      _handleNewMessage(message);
    });

    // Подписка на обновления чатов
    _chatUpdatesSubscription = _chatService.chatUpdatesStream.listen((chat) {
      print('🔄 ChatProvider: Обновление чата: ${chat.name} (${chat.id})');
      _updateChatInList(chat);
    });

    // Подписка на события чата
    _chatEventsSubscription = _chatService.chatEventsStream.listen((event) {
      print('🔌 ChatProvider: Событие чата: ${event['type']}');
      _handleChatEvent(event);
    });
  }

  // ========== ФИЛЬТРАЦИЯ И ПОИСК ==========

  void _filterChats() {
    if (_searchQuery.isEmpty) {
      _filteredChats = List.from(_chats);
    } else {
      final query = _searchQuery.toLowerCase();
      _filteredChats = _chats.where((chat) {
        final chatName = chat.name?.toLowerCase() ?? '';
        final description = chat.description?.toLowerCase() ?? '';
        final category = chat.category?.toLowerCase() ?? '';
        final tags = (chat.tags ?? []).map((tag) => tag.toLowerCase()).toList();

        return chatName.contains(query) ||
            description.contains(query) ||
            category.contains(query) ||
            tags.any((tag) => tag.contains(query));
      }).toList();
    }

    // Сортировка: непрочитанные сверху, затем по дате последнего сообщения
    _filteredChats.sort((a, b) {
      if (a.hasUnread && !b.hasUnread) return -1;
      if (!a.hasUnread && b.hasUnread) return 1;

      final aTime = a.lastMessageAt ?? a.createdAt;
      final bTime = b.lastMessageAt ?? b.createdAt;
      return bTime.compareTo(aTime);
    });

    print('🔍 ChatProvider: Отфильтровано ${_filteredChats
        .length} чатов (запрос: "$_searchQuery")');
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _filterChats();
  }

  void clearSearch() {
    _searchQuery = '';
    _filterChats();
  }

  // ========== ПАГИНАЦИЯ ЧАТОВ ==========

  Future<void> loadMoreChats() async {
    if (!_hasMoreChats || _chatsLoadingMore) return;

    try {
      print(
          '📤 ChatProvider: Загрузка дополнительных чатов (страница: ${_chatPage +
              1})...');
      _chatsLoadingMore = true;
      notifyListeners();

      _chatPage++;
      final moreChats = await _chatService.getChats(
        refresh: false,
        page: _chatPage,
      );

      final existingIds = Set<String>.from(_chats.map((chat) => chat.id));
      final newChats = moreChats
          .where((chat) => !existingIds.contains(chat.id))
          .toList();

      _chats.addAll(newChats);
      _hasMoreChats = newChats.length >= _chatPageSize;
      _filterChats();

      print(
          '✅ ChatProvider: Загружено ${newChats.length} дополнительных чатов');
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки дополнительных чатов: $e');
      _chatPage = _chatPage > 0 ? _chatPage - 1 : 0;
      _setError('Ошибка загрузки чатов: ${e.toString()}');
    } finally {
      _chatsLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> refreshChats() async {
    try {
      print('🔄 ChatProvider: Обновление списка чатов...');
      _setChatState(ChatLoadingState.refreshing);

      _chatPage = 0;
      _chatsLoadingMore = false;
      _hasMoreChats = true;

      // Загружаем чаты с сервера
      final chats = await _chatService.getChats(refresh: true, page: 0);

      // Обогащаем приватные чаты
      await _enrichPrivateChatsWithPartners(chats);

      _chats = chats;
      _hasMoreChats = chats.length >= _chatPageSize;
      _filterChats();

      _setChatState(ChatLoadingState.idle);
      print('✅ ChatProvider: Список чатов успешно обновлен');

      // Выводим отладочную информацию
      for (final chat in chats.take(5)) {
        print('📊 Чат: ${chat.displayName}, Последнее сообщение: ${chat
            .lastMessagePreview ?? "нет"}');
      }
    } catch (e) {
      print('❌ ChatProvider: Ошибка обновления чатов: $e');
      _setError('Ошибка обновления чатов: ${e.toString()}');
      _setChatState(ChatLoadingState.error);
    }
  }

  void _refreshChats() {
    Future.microtask(() async {
      await refreshChats();
    });
  }

  // ========== ВЫБОР ЧАТА ==========

  Future<void> selectChat(Chat chat) async {
    try {
      if (_selectedChat?.id == chat.id) {
        print('ℹ️ ChatProvider: Чат уже выбран: ${chat.name}');
        return;
      }

      print('🎯 ChatProvider: Выбор чата: ${chat.name} (${chat.id})');

      // Обновляем предыдущий выбранный чат
      if (_selectedChat != null) {
        await _saveSelectedChatState();
      }

      // Устанавливаем новый выбранный чат
      _selectedChat = chat;

      // Загружаем данные чата
      await _loadSelectedChatData();

      print('✅ ChatProvider: Чат успешно выбран');
      notifyListeners();
    } catch (e) {
      print('❌ ChatProvider: Ошибка выбора чата: $e');
      _setError('Ошибка выбора чата: ${e.toString()}');
    }
  }

  Future<void> _loadSelectedChatData() async {
    if (_selectedChat == null) return;

    final chatId = _selectedChat!.id;

    try {
      // Загружаем сообщения, если их нет или нужно обновить
      await loadMessages(chatId: chatId, refresh: true);

      // Загружаем участников
      if (!_participants.containsKey(chatId) ||
          _participants[chatId]!.isEmpty) {
        await loadParticipants(chatId: chatId);
      }

      // Загружаем медиа файлы
      await loadMedia(chatId: chatId);

      // Загружаем забаненных пользователей (если это не приватный чат)
      if (!_selectedChat!.isPrivate) {
        await loadBannedUsers(chatId: chatId);
      }

      // Загружаем закрепленные сообщения
      await loadPinnedMessages(chatId: chatId);

      // Помечаем как прочитанное
      await markAsRead(chatId: chatId);
    } catch (e) {
      print('❌ Error loading selected chat data: $e');
    }
  }

  Future<void> selectChatById(String chatId) async {
    try {
      print('🎯 ChatProvider: Выбор чата по ID: $chatId');

      final chat = await getChatInfo(chatId);
      if (chat != null) {
        await selectChat(chat);
      } else {
        print('❌ ChatProvider: Чат с ID $chatId не найден');
        _setError('Чат не найден');
      }
    } catch (e) {
      print('❌ ChatProvider: Ошибка выбора чата по ID: $e');
      _setError('Ошибка выбора чата: ${e.toString()}');
    }
  }

  void clearSelectedChat() {
    print('🗑️ ChatProvider: Очистка выбранного чата');
    _selectedChat = null;
    notifyListeners();
  }

  Future<void> _saveSelectedChatState() async {
    if (_selectedChat != null) {
      print('💾 ChatProvider: Сохранение состояния чата ${_selectedChat!.id}');
    }
  }

  // lib/providers/chat_providers/chat_provider.dart
  Future<void> _loadInitialChats() async {
    try {
      print('📤 ChatProvider: Загрузка начальных чатов...');

      // Загружаем чаты с первой страницы
      final chats = await _chatService.getChats(
        refresh: true,
        page: 0,
        type: 'all',
      );

      // ОТЛАДКА ПАРСИНГА ЧАТОВ
      print('✅ ChatProvider: Загружено ${chats.length} чатов');

      if (chats.isNotEmpty) {
        print('🔍 ДЕТАЛЬНАЯ ОТЛАДКА ПЕРВЫХ 3 ЧАТОВ:');
        for (int i = 0; i < min(3, chats.length); i++) {
          final chat = chats[i];
          print('--- ЧАТ ${i + 1}: ${chat.name} (${chat.id}) ---');
          print('   Тип: ${chat.type}');
          print('   lastMessagePreview: "${chat.lastMessagePreview}"');
          print('   lastMessageSender: "${chat.lastMessageSender}"');
          print('   lastMessageAt: ${chat.lastMessageAt}');
          print('   unreadCount: ${chat.unreadCount}');
          print('   participantsCount: ${chat.participantsCount}');
          print(
              '   privateChatPartner: ${chat.privateChatPartner?.displayName}');
          print('--- КОНЕЦ ЧАТА ${i + 1} ---');
        }
      }

      // Обогащаем приватные чаты информацией о собеседниках
      await _enrichPrivateChatsWithPartners(chats);

      // Сохраняем чаты
      _chats = chats;
      _hasMoreChats = chats.length >= _chatPageSize;

      // Применяем фильтрацию
      _filterChats();

      print('✅ ChatProvider: Загружено ${chats.length} чатов');
    } catch (e, stackTrace) {
      print('❌ ChatProvider: Ошибка загрузки начальных чатов: $e');
      print('❌ Stack trace: $stackTrace');
      _setError('Ошибка загрузки чатов: ${e.toString()}');
    }
  }

  // ========== ПРИВАТНЫЕ ЧАТЫ (НОВЫЕ ФУНКЦИИ) ==========

  /// Создать приватный чат с другим пользователем
  Future<Chat?> createPrivateChat({
    required String otherUserId,
  }) async {
    try {
      print('📱 ChatProvider: Creating private chat with user $otherUserId');

      final chat = await _chatService.createPrivateChat(
        otherUserId: otherUserId,
      );

      if (chat != null) {
        await refreshChats();
        await selectChat(chat);
        print('✅ ChatProvider: Private chat created: ${chat.id}');
      } else {
        _setError('Не удалось создать приватный чат');
      }

      return chat;
    } catch (e) {
      print('❌ ChatProvider: Error creating private chat: $e');
      _setError('Ошибка создания приватного чата: ${e.toString()}');
      return null;
    }
  }

  /// Получить информацию о собеседнике в приватном чате
  Future<User?> getConversationPartner({
    required String chatId,
  }) async {
    try {
      print('📱 ChatProvider: Getting conversation partner for chat $chatId');
      return await _chatService.getConversationPartner(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error getting conversation partner: $e');
      return null;
    }
  }

  /// Получить статус сообщения (кто прочитал, когда)
  Future<Map<String, dynamic>> getMessageStatus({
    required String messageId,
  }) async {
    try {
      print('📱 ChatProvider: Getting message status for $messageId');
      return await _chatService.getMessageStatus(messageId: messageId);
    } catch (e) {
      print('❌ ChatProvider: Error getting message status: $e');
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
          '📱 ChatProvider: Updating typing status for chat $chatId to $isTyping');

      final success = await _chatService.updateTypingStatus(
        chatId: chatId,
        isTyping: isTyping,
      );

      if (success) {
        // Обновляем локальный статус
        final userId = _currentUser?.id;
        if (userId != null) {
          if (!_typingStatus.containsKey(chatId)) {
            _typingStatus[chatId] = {};
          }

          if (isTyping) {
            _typingStatus[chatId]![userId] = {
              'isTyping': true,
              'timestamp': DateTime
                  .now()
                  .millisecondsSinceEpoch,
            };
          } else {
            _typingStatus[chatId]!.remove(userId);
          }

          notifyListeners();
        }

        print('✅ ChatProvider: Typing status updated');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Error updating typing status: $e');
      return false;
    }
  }

  /// Получить статусы "печатает..." для чата
  Future<Map<String, dynamic>> getTypingStatus({
    required String chatId,
  }) async {
    try {
      print('📱 ChatProvider: Getting typing status for chat $chatId');
      return await _chatService.getTypingStatus(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error getting typing status: $e');
      return {};
    }
  }

  /// Получить локальные статусы печатания
  Map<String, dynamic> getLocalTypingStatus(String chatId) {
    return _typingStatus[chatId] ?? {};
  }

  /// Отметить сообщения как прочитанные (новая улучшенная версия)
  Future<bool> markMessagesAsRead({
    required String chatId,
    List<String>? messageIds,
    bool markAll = false,
  }) async {
    try {
      print('📱 ChatProvider: Marking messages as read for chat $chatId');

      final success = await _chatService.markMessagesAsRead(
        chatId: chatId,
        messageIds: messageIds,
        markAll: markAll,
      );

      if (success) {
        // Обновляем локальное состояние
        if (markAll || (messageIds != null && messageIds.isNotEmpty)) {
          final index = _chats.indexWhere((c) => c.id == chatId);
          if (index != -1) {
            final oldChat = _chats[index];
            final updatedChat = oldChat.copyWith(unreadCount: 0);
            _chats[index] = updatedChat;

            if (_selectedChat?.id == chatId) {
              _selectedChat = updatedChat;
            }

            _filterChats();
            notifyListeners();
          }
        }

        print('✅ ChatProvider: Messages marked as read');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Error marking messages as read: $e');
      return false;
    }
  }

  /// Запустить таймер печатания (для автоматической отправки статуса)
  void startTypingTimer(String chatId) {
    // Отменяем предыдущий таймер
    if (_typingTimer != null) {
      _typingTimer!.cancel();
    }

    // Отправляем статус печатания
    updateTypingStatus(chatId: chatId, isTyping: true);

    // Устанавливаем таймер для автоматической остановки через 3 секунды
    _typingTimer = Timer(Duration(seconds: 3), () {
      updateTypingStatus(chatId: chatId, isTyping: false);
    });
  }

  // ========== НОВЫЕ ФУНКЦИИ ДЛЯ ПРОЧИТАННЫХ/НЕПРОЧИТАННЫХ СООБЩЕНИЙ ==========

  /// Получить последнее сообщение в чате
  Future<Message?> getLastMessage({
    required String chatId,
  }) async {
    try {
      print('📱 ChatProvider: Getting last message for chat $chatId');
      return await _chatService.getLastMessage(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error getting last message: $e');
      return null;
    }
  }

  /// Получить статистику непрочитанных сообщений по чатам
  Future<Map<String, dynamic>> getUnreadStats() async {
    try {
      print('📱 ChatProvider: Getting unread stats');
      return await _chatService.getUnreadStats();
    } catch (e) {
      print('❌ ChatProvider: Error getting unread stats: $e');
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
  Future<bool> hasUnreadMessages({
    required String chatId,
  }) async {
    try {
      print('📱 ChatProvider: Checking unread messages for chat $chatId');
      return await _chatService.hasUnreadMessages(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error checking unread messages: $e');
      return false;
    }
  }

  /// Получить все непрочитанные сообщения в чате
  Future<List<Message>> getUnreadMessages({
    required String chatId,
    int limit = 50,
  }) async {
    try {
      print('📱 ChatProvider: Getting unread messages for chat $chatId');
      return await _chatService.getUnreadMessages(chatId: chatId, limit: limit);
    } catch (e) {
      print('❌ ChatProvider: Error getting unread messages: $e');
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
          '📱 ChatProvider: Marking message $messageId as read in chat $chatId');
      return await _chatService.markMessageAsRead(
        chatId: chatId,
        messageId: messageId,
      );
    } catch (e) {
      print('❌ ChatProvider: Error marking message as read: $e');
      return false;
    }
  }

  /// Получить время последнего прочтения в чате
  Future<DateTime?> getLastReadTime({
    required String chatId,
  }) async {
    try {
      print('📱 ChatProvider: Getting last read time for chat $chatId');
      return await _chatService.getLastReadTime(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error getting last read time: $e');
      return null;
    }
  }

  /// Получить сводку статусов всех сообщений в чате
  Future<Map<String, dynamic>> getChatMessageStatusSummary({
    required String chatId,
  }) async {
    try {
      print('📱 ChatProvider: Getting message status summary for chat $chatId');
      return await _chatService.getChatMessageStatusSummary(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error getting message status summary: $e');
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
      print('📱 ChatProvider: Marking all chats as read');
      return await _chatService.markAllChatsAsRead();
    } catch (e) {
      print('❌ ChatProvider: Error marking all chats as read: $e');
      return false;
    }
  }

  /// Получить детальную информацию о непрочитанных сообщениях
  Future<List<Map<String, dynamic>>> getDetailedUnreadInfo() async {
    try {
      print('📱 ChatProvider: Getting detailed unread info');
      return await _chatService.getDetailedUnreadInfo();
    } catch (e) {
      print('❌ ChatProvider: Error getting detailed unread info: $e');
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
          '📱 ChatProvider: Getting read status for message $messageId in chat $chatId');
      return await _chatService.getMessageReadStatus(
        chatId: chatId,
        messageId: messageId,
      );
    } catch (e) {
      print('❌ ChatProvider: Error getting message read status: $e');
      return null;
    }
  }

  /// Получить количество непрочитанных сообщений в конкретном чате
  Future<int> getChatUnreadCount({
    required String chatId,
  }) async {
    try {
      print('📱 ChatProvider: Getting unread count for chat $chatId');
      return await _chatService.getChatUnreadCount(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error getting chat unread count: $e');
      return 0;
    }
  }

  /// Отметить все непрочитанные сообщения в чате как прочитанные (удобный метод)
  Future<bool> markAllUnreadMessagesAsRead({
    required String chatId,
  }) async {
    try {
      print(
          '📱 ChatProvider: Marking all unread messages as read in chat $chatId');
      return await _chatService.markAllUnreadMessagesAsRead(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error marking all unread messages as read: $e');
      return false;
    }
  }

  /// Получить время последнего сообщения в чате
  Future<DateTime?> getLastMessageTime({
    required String chatId,
  }) async {
    try {
      print('📱 ChatProvider: Getting last message time for chat $chatId');
      return await _chatService.getLastMessageTime(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error getting last message time: $e');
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
          '📱 ChatProvider: Checking if message $messageId is read in chat $chatId');
      return await _chatService.isMessageRead(
        chatId: chatId,
        messageId: messageId,
      );
    } catch (e) {
      print('❌ ChatProvider: Error checking if message is read: $e');
      return false;
    }
  }

  /// Получить количество новых сообщений с момента последнего прочтения
  Future<int> getNewMessagesCount({
    required String chatId,
  }) async {
    try {
      print('📱 ChatProvider: Getting new messages count for chat $chatId');
      return await _chatService.getNewMessagesCount(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error getting new messages count: $e');
      return 0;
    }
  }

  /// Установить или обновить время последнего прочтения вручную
  Future<bool> updateLastReadTime({
    required String chatId,
    DateTime? readTime,
  }) async {
    try {
      print('📱 ChatProvider: Updating last read time for chat $chatId');
      return await _chatService.updateLastReadTime(
        chatId: chatId,
        readTime: readTime,
      );
    } catch (e) {
      print('❌ ChatProvider: Error updating last read time: $e');
      return false;
    }
  }

  /// Получить статистику сообщений (прочитанные vs непрочитанные)
  Future<Map<String, int>> getMessageStats({
    required String chatId,
  }) async {
    try {
      print('📱 ChatProvider: Getting message stats for chat $chatId');
      return await _chatService.getMessageStats(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error getting message stats: $e');
      return {
        'total': 0,
        'read': 0,
        'unread': 0,
        'mine': 0,
        'others': 0,
      };
    }
  }

  /// Проверить, нужно ли пользователю увидеть уведомление о непрочитанных
  Future<bool> shouldShowUnreadNotification({
    required String chatId,
  }) async {
    try {
      print(
          '📱 ChatProvider: Checking if should show unread notification for chat $chatId');
      return await _chatService.shouldShowUnreadNotification(chatId: chatId);
    } catch (e) {
      print('❌ ChatProvider: Error checking unread notification: $e');
      return false;
    }
  }

  /// Синхронизировать статусы прочитанных сообщений
  Future<bool> syncReadStatuses({
    required String chatId,
    List<String>? readMessageIds,
  }) async {
    try {
      print('📱 ChatProvider: Syncing read statuses for chat $chatId');
      return await _chatService.syncReadStatuses(
        chatId: chatId,
        readMessageIds: readMessageIds,
      );
    } catch (e) {
      print('❌ ChatProvider: Error syncing read statuses: $e');
      return false;
    }
  }

  // ========== ОБНОВЛЕНИЕ ПРИВАТНЫХ ЧАТОВ С СОБЕСЕДНИКАМИ ==========

  Future<void> _enrichPrivateChatsWithPartners(List<Chat> chats) async {
    try {
      for (int i = 0; i < chats.length; i++) {
        final chat = chats[i];
        if (chat.type == 'private' && chat.privateChatPartner == null) {
          try {
            final partner = await getConversationPartner(chatId: chat.id);
            if (partner != null) {
              // Обновляем чат с информацией о собеседнике
              final updatedChat = chat.copyWith(
                privateChatPartner: partner,
                // Обновляем имя и аватарку из данных собеседника
                name: partner.displayName,
                avatarUrl: partner.avatarUrl,
              );
              chats[i] = updatedChat;
            }
          } catch (e) {
            print('⚠️ Ошибка загрузки собеседника для чата ${chat.id}: $e');
          }
        }
      }
    } catch (e) {
      print('⚠️ Ошибка обогащения приватных чатов: $e');
    }
  }

  // ========== СООБЩЕНИЯ ==========

  Future<void> loadMessages({
    required String chatId,
    bool loadMore = false,
    bool refresh = false,
  }) async {
    if (loadMore) {
      await _loadMoreMessages(chatId);
    } else {
      await _loadInitialMessages(chatId, refresh: refresh);
    }
  }

  Future<void> _loadInitialMessages(String chatId,
      {bool refresh = false}) async {
    try {
      print('📤 ChatProvider: Загрузка начальных сообщений для чата $chatId');
      _setMessageState(MessageLoadingState.loading, chatId);

      _messagesLoadingMore[chatId] = false;
      _hasMoreMessages[chatId] = true;

      final messages = await _chatService.getMessages(
        chatId: chatId,
        loadMore: false,
        refresh: refresh,
      );

      _messages[chatId] = messages;
      _hasMoreMessages[chatId] = messages.isNotEmpty;
      _messagesLoadingMore[chatId] = false;

      _sortMessages(chatId);
      _setMessageState(MessageLoadingState.idle, chatId);

      print('✅ ChatProvider: Загружено ${messages
          .length} сообщений для чата $chatId');
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки сообщений: $e');
      _setError('Ошибка загрузки сообщений: ${e.toString()}');
      _setMessageState(MessageLoadingState.error, chatId);
    }
  }

  Future<void> _loadMoreMessages(String chatId) async {
    if (_messagesLoadingMore[chatId] ?? false) return;

    try {
      print(
          '📤 ChatProvider: Загрузка дополнительных сообщений для чата $chatId');
      _messagesLoadingMore[chatId] = true;
      _setMessageState(MessageLoadingState.loadingMore, chatId);

      final moreMessages = await _chatService.getMessages(
        chatId: chatId,
        loadMore: true,
        refresh: false,
      );

      if (moreMessages.isNotEmpty) {
        final currentMessages = _messages[chatId] ?? [];
        final newMessages = [...currentMessages, ...moreMessages];
        _messages[chatId] = newMessages;
        _sortMessages(chatId);
      }

      _hasMoreMessages[chatId] = moreMessages.isNotEmpty;
      _messagesLoadingMore[chatId] = false;

      _setMessageState(MessageLoadingState.idle, chatId);
      print('✅ ChatProvider: Загружено ${moreMessages
          .length} дополнительных сообщений для чата $chatId');
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки дополнительных сообщений: $e');
      _messagesLoadingMore[chatId] = false;
      _setError('Ошибка загрузки сообщений: ${e.toString()}');
      _setMessageState(MessageLoadingState.error, chatId);
    }
  }

  void _sortMessages(String chatId) {
    final messages = _messages[chatId];
    if (messages != null && messages.isNotEmpty) {
      messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }
  }

  void _handleNewMessage(Message message) {
    final chatId = message.chatId;

    try {
      print('📨 ChatProvider: Обработка нового сообщения ${message.id}');

      // Инициализируем список сообщений для чата, если его нет
      if (!_messages.containsKey(chatId)) {
        _messages[chatId] = [];
      }

      // Проверяем, нет ли уже такого сообщения
      final existingIndex = _messages[chatId]!.indexWhere((m) =>
      m.id == message.id);
      if (existingIndex == -1) {
        _messages[chatId]!.add(message);
        _sortMessages(chatId);
        _updateChatLastMessage(chatId, message);

        print('✅ ChatProvider: Новое сообщение добавлено в кэш');
        notifyListeners();
      } else {
        // Обновляем существующее сообщение
        _messages[chatId]![existingIndex] = message;
        print('ℹ️ ChatProvider: Сообщение обновлено в кэше');
        notifyListeners();
      }
    } catch (e) {
      print('❌ ChatProvider: Ошибка обработки нового сообщения: $e');
    }
  }

  void _updateChatLastMessage(String chatId, Message message) {
    try {
      final index = _chats.indexWhere((c) => c.id == chatId);
      if (index != -1) {
        final oldChat = _chats[index];
        final isMine = message.sender.id == _currentUser?.id;

        final newChat = oldChat.copyWith(
          lastMessageAt: message.createdAt,
          lastMessagePreview: _truncateMessagePreview(message.content),
          lastMessageSender: isMine ? 'Вы' : message.sender.displayName,
          unreadCount: isMine ? 0 : (oldChat.unreadCount) + 1,
        );

        _chats[index] = newChat;

        if (_selectedChat?.id == chatId) {
          _selectedChat = newChat;
        }

        // Важно: вызвать фильтрацию и уведомление
        _filterChats();
        notifyListeners();

        print('✅ ChatProvider: Обновлено последнее сообщение для чата $chatId');
      }
    } catch (e) {
      print('❌ ChatProvider: Ошибка обновления последнего сообщения: $e');
    }
  }

  String _truncateMessagePreview(String content) {
    if (content
        .trim()
        .isEmpty || content.trim().toLowerCase() == 'null') {
      return ''; // Возвращаем пустую строку вместо "null"
    }
    final trimmed = content.trim();
    if (trimmed.length <= 50) return trimmed;
    return '${trimmed.substring(0, 47)}...';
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
    try {
      if (content
          .trim()
          .isEmpty && fileUrl == null) {
        _setError('Сообщение не может быть пустым');
        return null;
      }

      print('📤 ChatProvider: Отправка сообщения в чат $chatId');
      _setMessageState(MessageLoadingState.sending, chatId);

      // ЛОГИРОВАНИЕ ДЛЯ ОТЛАДКИ
      print('📤 ChatProvider.sendMessage debug:');
      print('📝 Content: $content');
      print('🖼️ Message type: $messageType');
      print('🔗 File URL: $fileUrl');
      print('📄 File name: $fileName');
      print('📊 File size: $fileSize');
      print('↩️ Reply to: $replyTo');

      final apiResponse = await ChatApi.sendMessageRaw(
        chatId: chatId,
        content: content.trim(),
        messageType: messageType,
        fileUrl: fileUrl,
        fileName: fileName,
        fileSize: fileSize,
        replyTo: replyTo,
      );

      print('✅ ChatProvider: API response received');
      print('📄 Status: ${apiResponse.statusCode}');
      print('✅ Success: ${apiResponse.success}');
      print('📋 Response data: ${apiResponse.data}');
      print('❌ Error: ${apiResponse.error}');
      print('💬 Message: ${apiResponse.message}');

      _setMessageState(MessageLoadingState.idle, chatId);

      if (apiResponse.success && apiResponse.data != null) {
        try {
          final responseData = apiResponse.data as Map<String, dynamic>;
          print('📋 Response data keys: ${responseData.keys}');

          Map<String, dynamic>? messageData;

          if (responseData.containsKey('message')) {
            messageData = responseData['message'] as Map<String, dynamic>;
          } else if (responseData.containsKey('data')) {
            final data = responseData['data'];
            if (data is Map<String, dynamic>) {
              messageData = data;
            }
          } else {
            messageData = responseData;
          }

          if (messageData == null) {
            print('❌ ChatProvider: Не удалось найти данные сообщения в ответе');
            _setError('Не удалось отправить сообщение');
            return null;
          }

          print('📋 Parsed message data keys: ${messageData.keys}');

          final message = Message.fromJson(
            messageData,
            currentUserId: _currentUser?.id,
          );

          print('✅ ChatProvider: Message created successfully');
          print('📱 Message ID: ${message.id}');
          print('📄 Final message type: ${message.messageType}');
          print('🔗 Final file URL: ${message.fileUrl}');

          _handleNewMessage(message);

          print('✅ ChatProvider: Сообщение успешно отправлено: ${message.id}');
          return message;
        } catch (e, stackTrace) {
          print('❌ ChatProvider: Ошибка парсинга ответа: $e');
          print('📋 Stack trace: $stackTrace');
          print('📋 Response data was: ${apiResponse.data}');

          final tempMessage = Message(
            id: 'temp_${DateTime
                .now()
                .millisecondsSinceEpoch}',
            chatId: chatId,
            sender: _currentUser ?? User.empty,
            content: content.trim(),
            messageType: messageType,
            fileUrl: fileUrl,
            fileName: fileName,
            fileSize: fileSize,
            createdAt: DateTime.now(),
            isMine: true,
          );

          _handleNewMessage(tempMessage);
          return tempMessage;
        }
      } else {
        print('❌ ChatProvider: API не вернул успешный ответ');
        _setError('Не удалось отправить сообщение: ${apiResponse.error ??
            apiResponse.message}');
        return null;
      }
    } catch (e) {
      print('❌ ChatProvider: Ошибка отправки сообщения: $e');
      _setError('Ошибка отправки сообщения: ${e.toString()}');
      _setMessageState(MessageLoadingState.error, chatId);
      return null;
    }
  }

  Future<Message?> editMessage({
    required String messageId,
    required String content,
  }) async {
    try {
      if (content
          .trim()
          .isEmpty) {
        _setError('Сообщение не может быть пустым');
        return null;
      }

      print('📤 ChatProvider: Редактирование сообщения $messageId');
      _setMessageState(MessageLoadingState.editing, _selectedChat?.id);

      final message = await _chatService.editMessage(
        messageId: messageId,
        content: content.trim(),
      );

      _setMessageState(MessageLoadingState.idle, _selectedChat?.id);

      if (message != null) {
        print(
            '✅ ChatProvider: Сообщение успешно отредактировано: ${message.id}');
        _refreshMessage(message.chatId, message.id);
      } else {
        _setError('Не удалось отредактировать сообщение');
      }

      return message;
    } catch (e) {
      print('❌ ChatProvider: Ошибка редактирования сообщения: $e');
      _setError('Ошибка редактирования сообщения: ${e.toString()}');
      _setMessageState(MessageLoadingState.error, _selectedChat?.id);
      return null;
    }
  }

  Future<bool> deleteMessage({
    required String chatId,
    required String messageId,
  }) async {
    try {
      print('📤 ChatProvider: Удаление сообщения $messageId');
      _setMessageState(MessageLoadingState.deleting, chatId);

      final success = await _chatService.deleteMessage(
        chatId: chatId,
        messageId: messageId,
      );

      _setMessageState(MessageLoadingState.idle, chatId);

      if (success) {
        print('✅ ChatProvider: Сообщение успешно удалено');
        _removeMessage(chatId, messageId);
      } else {
        _setError('Не удалось удалить сообщение');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка удаления сообщения: $e');
      _setError('Ошибка удаления сообщения: ${e.toString()}');
      _setMessageState(MessageLoadingState.error, chatId);
      return false;
    }
  }

  Future<List<Message>> searchMessagesInChat({
    required String chatId,
    required String searchTerm,
  }) async {
    try {
      if (searchTerm
          .trim()
          .isEmpty) {
        return [];
      }

      print('🔍 ChatProvider: Поиск сообщений в чате $chatId: "$searchTerm"');
      _setMessageState(MessageLoadingState.loading, chatId);

      final messages = await _chatService.searchMessages(
        chatId: chatId,
        searchTerm: searchTerm.trim(),
      );

      _setMessageState(MessageLoadingState.idle, chatId);
      print('✅ ChatProvider: Найдено ${messages
          .length} сообщений по запросу "$searchTerm"');
      return messages;
    } catch (e) {
      print('❌ ChatProvider: Ошибка поиска сообщений: $e');
      _setError('Ошибка поиска сообщений: ${e.toString()}');
      _setMessageState(MessageLoadingState.error, chatId);
      return [];
    }
  }

  Future<List<Message>> getMessagesByDate({
    required String chatId,
    required String date,
  }) async {
    try {
      print(
          '📅 ChatProvider: Получение сообщений по дате $date для чата $chatId');
      _setMessageState(MessageLoadingState.loading, chatId);

      final messages = await _chatService.getMessagesByDate(
        chatId: chatId,
        date: date,
      );

      _setMessageState(MessageLoadingState.idle, chatId);
      print('✅ ChatProvider: Найдено ${messages.length} сообщений за $date');
      return messages;
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения сообщений по дате: $e');
      _setError('Ошибка получения сообщений по дате: ${e.toString()}');
      _setMessageState(MessageLoadingState.error, chatId);
      return [];
    }
  }

  Future<List<Message>> getMessagesByType({
    required String chatId,
    required String type,
  }) async {
    try {
      print(
          '📁 ChatProvider: Получение сообщений по типу $type для чата $chatId');
      _setMessageState(MessageLoadingState.loading, chatId);

      final messages = await _chatService.getMessagesByType(
        chatId: chatId,
        type: type,
      );

      _setMessageState(MessageLoadingState.idle, chatId);
      print('✅ ChatProvider: Найдено ${messages.length} сообщений типа $type');
      return messages;
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения сообщений по типу: $e');
      _setError('Ошибка получения сообщений по типу: ${e.toString()}');
      _setMessageState(MessageLoadingState.error, chatId);
      return [];
    }
  }

  // ========== РЕАКЦИИ ==========

  Future<bool> addReaction({
    required String messageId,
    required String reaction,
  }) async {
    try {
      print(
          '📤 ChatProvider: Добавление реакции $reaction к сообщению $messageId');
      final success = await _chatService.addReaction(
        messageId: messageId,
        reaction: reaction,
      );

      if (success) {
        print('✅ ChatProvider: Реакция успешно добавлена');
        // Обновляем сообщение в кэше
        if (_selectedChat != null) {
          _refreshMessage(_selectedChat!.id, messageId);
        }
      } else {
        _setError('Не удалось добавить реакцию');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка добавления реакции: $e');
      _setError('Ошибка добавления реакции: ${e.toString()}');
      return false;
    }
  }

  Future<bool> removeReaction({
    required String messageId,
    String? reaction,
  }) async {
    try {
      print('📤 ChatProvider: Удаление реакции из сообщения $messageId');
      final success = await _chatService.removeReaction(
        messageId: messageId,
        reaction: reaction,
      );

      if (success) {
        print('✅ ChatProvider: Реакция успешно удалена');
        // Обновляем сообщение в кэше
        if (_selectedChat != null) {
          _refreshMessage(_selectedChat!.id, messageId);
        }
      } else {
        _setError('Не удалось удалить реакцию');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка удаления реакции: $e');
      _setError('Ошибка удаления реакции: ${e.toString()}');
      return false;
    }
  }

  // ========== УЧАСТНИКИ ==========

  Future<void> loadParticipants({
    required String chatId,
    bool loadMore = false,
  }) async {
    print(
        '🔍 ChatProvider.loadParticipants: chatId=$chatId, loadMore=$loadMore');
    if (loadMore) {
      await _loadMoreParticipants(chatId);
    } else {
      await _loadInitialParticipants(chatId);
    }
  }

  Future<void> _loadInitialParticipants(String chatId) async {
    try {
      print('📤 ChatProvider: Загрузка участников чата $chatId');
      _setParticipantsState(ParticipantsLoadingState.loading, chatId);
      _participantsPage[chatId] = 0;
      _participantsLoadingMore[chatId] = false;

      final participants = await _chatService.getChatParticipants(chatId);
      print('📊 ChatProvider: Сервис вернул ${participants.length} участников');

      _participants[chatId] = participants;
      _hasMoreParticipants[chatId] =
          participants.length >= _participantsPageSize;
      _participantsLoadingMore[chatId] = false;

      _setParticipantsState(ParticipantsLoadingState.idle, chatId);
      print('✅ ChatProvider: Загружено ${participants
          .length} участников для чата $chatId');
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки участников: $e');
      _setError('Ошибка загрузки участников: ${e.toString()}');
      _setParticipantsState(ParticipantsLoadingState.error, chatId);
    }
  }

  Future<void> _loadMoreParticipants(String chatId) async {
    if (_participantsLoadingMore[chatId] ?? false) return;

    try {
      print(
          '📤 ChatProvider: Загрузка дополнительных участников для чата $chatId');
      _participantsLoadingMore[chatId] = true;
      _setParticipantsState(ParticipantsLoadingState.loadingMore, chatId);

      final page = (_participantsPage[chatId] ?? 0) + 1;
      _participantsPage[chatId] = page;

      final moreParticipants = await _chatService.getChatParticipants(chatId);

      if (moreParticipants.isNotEmpty) {
        final currentParticipants = _participants[chatId] ?? [];
        final existingIds = Set<String>.from(
            currentParticipants.map((p) => p.id));
        final newParticipants = moreParticipants.where((p) =>
        !existingIds.contains(p.id)).toList();

        _participants[chatId] = [...currentParticipants, ...newParticipants];
      }

      _hasMoreParticipants[chatId] = false;
      _participantsLoadingMore[chatId] = false;

      _setParticipantsState(ParticipantsLoadingState.idle, chatId);
      print('✅ ChatProvider: Загружено ${moreParticipants
          .length} дополнительных участников для чата $chatId');
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки дополнительных участников: $e');
      _participantsLoadingMore[chatId] = false;
      _setError('Ошибка загрузки участников: ${e.toString()}');
      _setParticipantsState(ParticipantsLoadingState.error, chatId);
    }
  }

  Future<bool> inviteUsers({
    required String chatId,
    required List<String> userIds,
  }) async {
    try {
      print('📤 ChatProvider: Приглашение ${userIds
          .length} пользователей в чат $chatId');
      final success = await _chatService.inviteUsers(
        chatId: chatId,
        userIds: userIds,
      );

      if (success) {
        // Обновляем список участников
        await loadParticipants(chatId: chatId, loadMore: false);
        print('✅ ChatProvider: Пользователи успешно приглашены');
      } else {
        _setError('Не удалось пригласить пользователей');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка приглашения пользователей: $e');
      _setError('Ошибка приглашения пользователей: ${e.toString()}');
      return false;
    }
  }

  Future<bool> removeUser({
    required String chatId,
    required String userId,
  }) async {
    try {
      print('📤 ChatProvider: Удаление пользователя $userId из чата $chatId');
      final success = await _chatService.removeUser(
        chatId: chatId,
        userId: userId,
      );

      if (success) {
        // Обновляем список участников
        if (_participants.containsKey(chatId)) {
          _participants[chatId]!.removeWhere((user) => user.id == userId);
        }
        print('✅ ChatProvider: Пользователь успешно удален');
        notifyListeners();
      } else {
        _setError('Не удалось удалить пользователя');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка удаления пользователя: $e');
      _setError('Ошибка удаления пользователя: ${e.toString()}');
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
          '📤 ChatProvider: Изменение роли пользователя $userId -> $role в чате $chatId');
      _setModeratorState(ModeratorActionState.changingRole);

      final success = await _chatService.changeUserRole(
        chatId: chatId,
        userId: userId,
        role: role,
      );

      _setModeratorState(ModeratorActionState.idle);

      if (success) {
        // Обновляем список участников
        await loadParticipants(chatId: chatId, loadMore: false);
        print('✅ ChatProvider: Роль пользователя успешно изменена');
      } else {
        _setError('Не удалось изменить роль пользователя');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка изменения роли пользователя: $e');
      _setModeratorState(ModeratorActionState.error);
      _setError('Ошибка изменения роли пользователя: ${e.toString()}');
      return false;
    }
  }

  // ========== МОДЕРАЦИЯ ==========

  Future<bool> banUser({
    required String chatId,
    required String userId,
    String reason = '',
    int durationDays = 0,
  }) async {
    try {
      print('📤 ChatProvider: Бан пользователя $userId в чате $chatId');
      _setModeratorState(ModeratorActionState.banning);

      final success = await _chatService.banUser(
        chatId: chatId,
        userId: userId,
        reason: reason,
        durationDays: durationDays,
      );

      _setModeratorState(ModeratorActionState.idle);

      if (success) {
        // Обновляем список забаненных пользователей
        await loadBannedUsers(chatId: chatId);
        print('✅ ChatProvider: Пользователь успешно забанен');
      } else {
        _setError('Не удалось забанить пользователя');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка бана пользователя: $e');
      _setModeratorState(ModeratorActionState.error);
      _setError('Ошибка бана пользователя: ${e.toString()}');
      return false;
    }
  }

  Future<bool> unbanUser({
    required String chatId,
    required String userId,
  }) async {
    try {
      print('📤 ChatProvider: Разбан пользователя $userId в чате $chatId');
      _setModeratorState(ModeratorActionState.unbanning);

      final success = await _chatService.unbanUser(
        chatId: chatId,
        userId: userId,
      );

      _setModeratorState(ModeratorActionState.idle);

      if (success) {
        // Обновляем список забаненных пользователей
        await loadBannedUsers(chatId: chatId);
        print('✅ ChatProvider: Пользователь успешно разбанен');
      } else {
        _setError('Не удалось разбанить пользователя');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка разбана пользователя: $e');
      _setModeratorState(ModeratorActionState.error);
      _setError('Ошибка разбана пользователя: ${e.toString()}');
      return false;
    }
  }

  Future<void> loadBannedUsers({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📤 ChatProvider: Загрузка забаненных пользователей чата $chatId');
      final bannedUsers = await _chatService.getBannedUsers(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );

      _bannedUsers = bannedUsers;
      print('✅ ChatProvider: Загружено ${bannedUsers
          .length} забаненных пользователей');
      notifyListeners();
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки забаненных пользователей: $e');
    }
  }

  Future<bool> muteUser({
    required String chatId,
    required String userId,
    String reason = '',
    int durationMinutes = 60,
  }) async {
    try {
      print('📤 ChatProvider: Мут пользователя $userId в чате $chatId');
      _setModeratorState(ModeratorActionState.muting);

      final success = await _chatService.muteUser(
        chatId: chatId,
        userId: userId,
        reason: reason,
        durationMinutes: durationMinutes,
      );

      _setModeratorState(ModeratorActionState.idle);

      if (success) {
        print('✅ ChatProvider: Пользователь успешно замьючен');
      } else {
        _setError('Не удалось замьютить пользователя');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка мута пользователя: $e');
      _setModeratorState(ModeratorActionState.error);
      _setError('Ошибка мута пользователя: ${e.toString()}');
      return false;
    }
  }

  // ========== PIN/UNPIN СООБЩЕНИЙ ==========

  Future<bool> pinMessage({
    required String chatId,
    required String messageId,
    String reason = '',
  }) async {
    try {
      print('📤 ChatProvider: Закрепление сообщения $messageId в чате $chatId');
      final success = await _chatService.pinMessage(
        chatId: chatId,
        messageId: messageId,
        reason: reason,
      );

      if (success) {
        // Обновляем сообщение в кэше
        _refreshMessage(chatId, messageId);
        print('✅ ChatProvider: Сообщение успешно закреплено');
      } else {
        _setError('Не удалось закрепить сообщение');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка закрепления сообщения: $e');
      _setError('Ошибка закрепления сообщения: ${e.toString()}');
      return false;
    }
  }

  Future<bool> unpinMessage({
    required String chatId,
    String? messageId,
  }) async {
    try {
      print('📤 ChatProvider: Открепление сообщения в чате $chatId');
      final success = await _chatService.unpinMessage(
        chatId: chatId,
        messageId: messageId,
      );

      if (success) {
        // Обновляем сообщение в кэше
        if (messageId != null) {
          _refreshMessage(chatId, messageId);
        } else {
          _refreshMessages(chatId);
        }
        print('✅ ChatProvider: Сообщение успешно откреплено');
      } else {
        _setError('Не удалось открепить сообщение');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка открепления сообщения: $e');
      _setError('Ошибка открепления сообщения: ${e.toString()}');
      return false;
    }
  }

  Future<List<Message>> loadPinnedMessages({
    required String chatId,
    int limit = 10,
    int offset = 0,
  }) async {
    try {
      print('📤 ChatProvider: Загрузка закрепленных сообщений чата $chatId');
      return await _chatService.getPinnedMessages(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки закрепленных сообщений: $e');
      return [];
    }
  }

  // ========== ОПЕРАЦИИ С ЧАТОМ ==========

  Future<Chat?> getChatInfo(String chatId, {bool forceRefresh = false}) async {
    try {
      print(
          '📤 ChatProvider: Получение информации о чате $chatId (forceRefresh: $forceRefresh)');
      return await _chatService.getChatInfo(chatId, forceRefresh: forceRefresh);
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения информации о чате: $e');
      return null;
    }
  }

  Future<bool> updateChatSettings({
    required String chatId,
    required Map<String, dynamic> settings,
  }) async {
    try {
      print('📤 ChatProvider: Обновление настроек чата $chatId');
      final success = await _chatService.updateChatSettings(
        chatId: chatId,
        settings: settings,
      );

      if (success) {
        print('✅ ChatProvider: Настройки чата успешно обновлены');
        _refreshChat(chatId);
        return true;
      } else {
        _setError('Не удалось обновить настройки чата');
        return false;
      }
    } catch (e) {
      print('❌ ChatProvider: Ошибка обновления настроек чата: $e');
      _setError('Ошибка обновления настроек чата: ${e.toString()}');
      return false;
    }
  }

  void _updateChatInList(Chat chat) {
    try {
      final index = _chats.indexWhere((c) => c.id == chat.id);
      if (index != -1) {
        _chats[index] = chat;
      } else {
        _chats.add(chat);
      }

      if (_selectedChat?.id == chat.id) {
        _selectedChat = chat;
      }

      _filterChats();
      notifyListeners();
    } catch (e) {
      print('❌ ChatProvider: Ошибка обновления чата в списке: $e');
    }
  }

  // ========== JOIN/LEAVE CHAT ==========

  Future<bool> joinChat(String chatId) async {
    try {
      final chat = await getChatInfo(chatId, forceRefresh: false);
      if (chat != null && chat.isMember) {
        print(
            'ℹ️ ChatProvider: Пользователь уже является участником чата $chatId');
        final updatedChat = chat.copyWith(isMember: true);
        _updateChatInList(updatedChat);
        return true;
      }

      print('📤 ChatProvider: Присоединение к чату $chatId');
      final success = await _chatService.joinChat(chatId);

      if (success) {
        final chatInfo = await getChatInfo(chatId, forceRefresh: true);
        if (chatInfo != null) {
          final updatedChat = chatInfo.copyWith(isMember: true);
          _updateChatInList(updatedChat);
          notifyListeners();
        }
        print('✅ ChatProvider: Успешно присоединились к чату');
        return true;
      }

      _setError('Не удалось присоединиться к чату');
      return false;
    } catch (e) {
      print('❌ ChatProvider: Ошибка присоединения к чату: $e');

      final errorStr = e.toString();
      if (errorStr.contains('already a member') ||
          errorStr.contains('already joined') ||
          errorStr.contains('400') ||
          errorStr.contains('You are already a member')) {
        print(
            'ℹ️ ChatProvider: Пользователь уже является участником чата $chatId (обработано)');

        final index = _chats.indexWhere((c) => c.id == chatId);
        if (index != -1) {
          final oldChat = _chats[index];
          final updatedChat = oldChat.copyWith(isMember: true);
          _chats[index] = updatedChat;

          if (_selectedChat?.id == chatId) {
            _selectedChat = updatedChat;
          }

          _filterChats();
          notifyListeners();
        }

        return true;
      }

      _setError('Ошибка присоединения к чату: ${e.toString()}');
      return false;
    }
  }

  Future<bool> leaveChat(String chatId) async {
    try {
      final chat = await getChatInfo(chatId, forceRefresh: false);
      if (chat != null && !chat.isMember) {
        print(
            'ℹ️ ChatProvider: Пользователь уже не является участником чата $chatId');
        return true;
      }

      print('📤 ChatProvider: Выход из чата $chatId');
      final success = await _chatService.leaveChat(chatId);

      if (success) {
        if (_selectedChat?.id == chatId) {
          clearSelectedChat();
        }

        final index = _chats.indexWhere((c) => c.id == chatId);
        if (index != -1) {
          final oldChat = _chats[index];
          final updatedChat = oldChat.copyWith(isMember: false);
          _chats[index] = updatedChat;
          _filterChats();
          notifyListeners();
        }

        await refreshChats();
        print('✅ ChatProvider: Успешно вышли из чата');
        return true;
      }

      _setError('Не удалось выйти из чата');
      return false;
    } catch (e) {
      print('❌ ChatProvider: Ошибка выхода из чата: $e');
      _setError('Ошибка выхода из чата: ${e.toString()}');
      return false;
    }
  }

  // ========== КРОСС-ПОСТИНГ ==========

  Future<Map<String, dynamic>> crossPostToFeed({
    required String chatId,
    required String messageId,
    String? title,
    String visibility = 'public',
  }) async {
    try {
      print(
          '📤 ChatProvider: Кросс-постинг сообщения $messageId из чата $chatId');
      return await _chatService.crossPostToFeed(
        chatId: chatId,
        messageId: messageId,
        title: title,
        visibility: visibility,
      );
    } catch (e) {
      print('❌ ChatProvider: Ошибка кросс-постинга: $e');
      _setError('Ошибка кросс-постинга: ${e.toString()}');
      return {};
    }
  }

  Future<void> loadCrossPosts({
    String? chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📤 ChatProvider: Загрузка кросс-постов');
      final crossPosts = await _chatService.getCrossPosts(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );

      _crossPosts = crossPosts;
      print('✅ ChatProvider: Загружено ${crossPosts.length} кросс-постов');
      notifyListeners();
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки кросс-постов: $e');
    }
  }

  Future<bool> deleteCrossPost({
    required String crossPostId,
  }) async {
    try {
      print('📤 ChatProvider: Удаление кросс-поста $crossPostId');
      final success = await _chatService.deleteCrossPost(
        crossPostId: crossPostId,
      );

      if (success) {
        await loadCrossPosts();
        print('✅ ChatProvider: Кросс-пост успешно удален');
      } else {
        _setError('Не удалось удалить кросс-пост');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка удаления кросс-поста: $e');
      _setError('Ошибка удаления кросс-поста: ${e.toString()}');
      return false;
    }
  }

  // ========== СОЗДАНИЕ ЧАТА ==========

  Future<Chat?> createChat({
    required String type,
    String name = '',
    String? description,
    String? otherUserId,
    bool isPublic = false,
    int maxMembers = 100,
    String? category,
    List<String>? tags,
    List<String>? participants,
  }) async {
    try {
      if (name
          .trim()
          .isEmpty && type != 'private') {
        _setError('Название чата не может быть пустым');
        return null;
      }

      print('📤 ChatProvider: Создание нового чата: $name (тип: $type)');

      final createdChat = await _chatService.createChat(
        type: type,
        name: name.trim(),
        description: description,
        otherUserId: otherUserId,
        isPublic: isPublic,
        maxMembers: maxMembers,
        category: category,
        tags: tags,
        participants: participants,
      );

      if (createdChat != null) {
        await refreshChats();
        await selectChat(createdChat);
        print('✅ ChatProvider: Чат успешно создан: ${createdChat.id}');
      } else {
        _setError('Не удалось создать чат');
      }

      return createdChat;
    } catch (e) {
      print('❌ ChatProvider: Ошибка создания чата: $e');
      _setError('Ошибка создания чата: ${e.toString()}');
      return null;
    }
  }

  Future<Chat?> createChatWithAvatar({
    required String type,
    String name = '',
    String? description,
    String? otherUserId,
    bool isPublic = false,
    int maxMembers = 100,
    String? category,
    List<String>? tags,
    List<String>? participants,
    String? avatarUrl,
  }) async {
    try {
      if (name
          .trim()
          .isEmpty && type != 'private') {
        _setError('Название чата не может быть пустым');
        return null;
      }

      print(
          '📤 ChatProvider: Создание нового чата с аватаркой: $name (тип: $type)');

      final createdChat = await _chatService.createChat(
        type: type,
        name: name.trim(),
        description: description,
        otherUserId: otherUserId,
        isPublic: isPublic,
        maxMembers: maxMembers,
        category: category,
        tags: tags,
        participants: participants,
      );

      if (createdChat == null) {
        _setError('Не удалось создать чат');
        return null;
      }

      print('✅ Основной чат создан: ${createdChat.id}');

      Chat? resultChat = createdChat;

      if (avatarUrl != null && avatarUrl.isNotEmpty) {
        try {
          print('🔄 Попытка установить аватарку: $avatarUrl');

          final updatedChat = type == 'channel'
              ? await _chatService.updateChannelAvatarViaUrl(
            channelId: createdChat.id,
            avatarUrl: avatarUrl,
          )
              : await _chatService.updateChatAvatarViaUrl(
            chatId: createdChat.id,
            avatarUrl: avatarUrl,
          );

          if (updatedChat != null) {
            print('✅ Аватарка успешно установлена');
            resultChat = updatedChat;
            _updateChatInList(updatedChat);
          } else {
            print('⚠️ Аватарка не установлена, но чат создан');
            resultChat = createdChat;
          }
        } catch (e) {
          print('⚠️ Ошибка установки аватарки: $e');
          resultChat = createdChat;
        }
      }

      await refreshChats();
      if (resultChat != null) {
        await selectChat(resultChat);
      }

      return resultChat;
    } catch (e) {
      print('❌ ChatProvider: Ошибка создания чата с аватаркой: $e');
      _setError('Ошибка создания чата: ${e.toString()}');
      return null;
    }
  }

  // ========== ПОИСК ПОЛЬЗОВАТЕЛЕЙ ==========

  Future<List<User>> searchUsers({
    required String query,
    bool excludeSelf = true,
    String? onlyInChat,
    bool onlyContacts = false,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      if (query
          .trim()
          .isEmpty) {
        return [];
      }

      print('🔍 ChatProvider: Поиск пользователей: "$query"');
      return await _chatService.searchUsers(
        query: query.trim(),
        excludeSelf: excludeSelf,
        onlyInChat: onlyInChat,
        onlyContacts: onlyContacts,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ ChatProvider: Ошибка поиска пользователей: $e');
      return [];
    }
  }

  Future<void> searchUsersWithResults({
    required String query,
    bool excludeSelf = true,
    String? onlyInChat,
    bool onlyContacts = false,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      if (query
          .trim()
          .isEmpty) {
        _searchResults = [];
        notifyListeners();
        return;
      }

      print(
          '🔍 ChatProvider: Поиск пользователей с сохранением результатов: "$query"');
      _setSearchState(SearchLoadingState.loading);
      _searchQuery = query;

      final users = await searchUsers(
        query: query.trim(),
        excludeSelf: excludeSelf,
        onlyInChat: onlyInChat,
        onlyContacts: onlyContacts,
        limit: limit,
        offset: offset,
      );

      _searchResults = users;
      _setSearchState(SearchLoadingState.idle);

      print('✅ ChatProvider: Найдено ${users.length} пользователей');
      notifyListeners();
    } catch (e) {
      print('❌ ChatProvider: Ошибка поиска пользователей с результатами: $e');
      _setError('Ошибка поиска пользователей: ${e.toString()}');
      _setSearchState(SearchLoadingState.error);
    }
  }

  // ========== ГЛОБАЛЬНЫЙ ПОИСК ==========

  Future<void> globalSearch({
    required String query,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      if (query
          .trim()
          .isEmpty) {
        _searchResults = [];
        notifyListeners();
        return;
      }

      print('🔍 ChatProvider: Глобальный поиск: "$query"');
      _setSearchState(SearchLoadingState.loading);
      _searchQuery = query;

      final results = await _chatService.globalSearch(
        query: query.trim(),
        limit: limit,
        offset: offset,
      );

      _searchResults = results;
      _setSearchState(SearchLoadingState.idle);

      print('✅ ChatProvider: Найдено ${results
          .length} результатов по запросу "$query"');
      notifyListeners();
    } catch (e) {
      print('❌ ChatProvider: Ошибка глобального поиска: $e');
      _setError('Ошибка поиска: ${e.toString()}');
      _setSearchState(SearchLoadingState.error);
    }
  }

  void clearSearchResults() {
    _searchResults = [];
    _searchQuery = '';
    _setSearchState(SearchLoadingState.idle);
    notifyListeners();
  }

  // ========== УВЕДОМЛЕНИЯ ==========

  Future<Map<String, dynamic>> getUnreadCount() async {
    try {
      print('📤 ChatProvider: Получение количества непрочитанных');
      return await _chatService.getUnreadCount();
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения количества непрочитанных: $e');
      return {'total_unread': 0, 'chats': []};
    }
  }

  // ========== MARK AS READ ==========

  Future<bool> markAsRead({
    required String chatId,
    String? messageId,
  }) async {
    try {
      print('📤 ChatProvider: Пометить чат $chatId как прочитанный');
      final success = await _chatService.markAsRead(
        chatId: chatId,
        messageId: messageId,
      );

      if (success) {
        final index = _chats.indexWhere((c) => c.id == chatId);
        if (index != -1) {
          final oldChat = _chats[index];
          final updatedChat = oldChat.copyWith(unreadCount: 0);
          _chats[index] = updatedChat;

          if (_selectedChat?.id == chatId) {
            _selectedChat = updatedChat;
          }

          _filterChats();
          notifyListeners();
        }

        print('✅ ChatProvider: Чат помечен как прочитанный');
      } else {
        _setError('Не удалось пометить чат как прочитанный');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка пометки как прочитанного: $e');
      _setError('Ошибка пометки как прочитанного: ${e.toString()}');
      return false;
    }
  }

  Future<bool> markAllRead() async {
    try {
      print('📤 ChatProvider: Пометить все чаты как прочитанные');
      final success = await _chatService.markAllRead();

      if (success) {
        for (int i = 0; i < _chats.length; i++) {
          _chats[i] = _chats[i].copyWith(unreadCount: 0);
        }

        if (_selectedChat != null) {
          final index = _chats.indexWhere((c) => c.id == _selectedChat!.id);
          if (index != -1) {
            _selectedChat = _chats[index];
          }
        }

        _filterChats();
        notifyListeners();

        print('✅ ChatProvider: Все чаты помечены как прочитанные');
      } else {
        _setError('Не удалось пометить все чаты как прочитанные');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка пометки всех чатов как прочитанных: $e');
      _setError('Ошибка пометки всех чатов как прочитанных: ${e.toString()}');
      return false;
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
      print('📤 ChatProvider: Обновление настроек уведомлений для чата $chatId');
      return await _chatService.updateNotificationSettings(
        chatId: chatId,
        notifyMessages: notifyMessages,
        notifyMentions: notifyMentions,
        notifyReactions: notifyReactions,
        muteUntil: muteUntil,
      );
    } catch (e) {
      print('❌ ChatProvider: Ошибка обновления настроек уведомлений: $e');
      return false;
    }
  }

  // ========== ПУБЛИЧНЫЕ КАНАЛЫ И ЧАТЫ ==========

  Future<List<Chat>> getPublicChannels({
    String? category,
    String? search,
    String sortBy = 'popular',
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('🎯 ChatProvider: Получение публичных каналов');

      final channels = await _chatService.getPublicChannels(
        category: category,
        search: search,
        sortBy: sortBy,
        limit: limit,
        offset: offset,
      );

      _publicChannels = channels;
      print('✅ ChatProvider: Получено ${channels.length} публичных каналов');
      return channels;
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения публичных каналов: $e');
      _setError('Ошибка получения каналов: ${e.toString()}');
      return [];
    }
  }

  Future<void> refreshPublicChannels({
    String? category,
    String? search,
    String sortBy = 'popular',
    int limit = 20,
  }) async {
    try {
      print('🔄 ChatProvider: Обновление публичных каналов');
      await getPublicChannels(
        category: category,
        search: search,
        sortBy: sortBy,
        limit: limit,
        offset: 0,
      );
      notifyListeners();
    } catch (e) {
      print('❌ ChatProvider: Ошибка обновления публичных каналов: $e');
    }
  }

  Future<List<Chat>> getPublicChats({
    String type = 'channel',
    String? category,
    String? search,
    String sortBy = 'popular',
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('🎯 ChatProvider: Получение публичных чатов');

      final chats = await _chatService.getPublicChats(
        type: type,
        category: category,
        search: search,
        sortBy: sortBy,
        limit: limit,
        offset: offset,
      );

      print('✅ ChatProvider: Получено ${chats.length} публичных чатов');
      return chats;
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения публичных чатов: $e');
      _setError('Ошибка получения чатов: ${e.toString()}');
      return [];
    }
  }

  // ========== КАНАЛЫ ==========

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
      if (name
          .trim()
          .isEmpty) {
        _setError('Название канала не может быть пустым');
        return null;
      }

      print('📤 ChatProvider: Создание канала: $name');
      final channel = await _chatService.createChannel(
        name: name.trim(),
        description: description,
        isPublic: isPublic,
        maxMembers: maxMembers,
        category: category,
        tags: tags,
        settings: settings,
      );

      if (channel != null) {
        await refreshPublicChannels();
        print('✅ ChatProvider: Канал успешно создан');
      } else {
        _setError('Не удалось создать канал');
      }

      return channel;
    } catch (e) {
      print('❌ ChatProvider: Ошибка создания канала: $e');
      _setError('Ошибка создания канала: ${e.toString()}');
      return null;
    }
  }

  Future<Map<String, dynamic>> getChannelByLink(String link) async {
    try {
      print('📤 ChatProvider: Получение канала по ссылке: $link');
      return await _chatService.getChannelByLink(link);
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения канала по ссылке: $e');
      _setError('Ошибка получения канала: ${e.toString()}');
      return {};
    }
  }

  Future<List<dynamic>> getPopularChannels({
    String type = 'channel',
    String? category,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('📤 ChatProvider: Получение популярных каналов');
      return await _chatService.getPopularChats(
        type: type,
        category: category,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения популярных каналов: $e');
      return [];
    }
  }

  Future<bool> subscribeToChannel(String chatId) async {
    try {
      print('📤 ChatProvider: Подписка на канал $chatId');
      final success = await _chatService.subscribeToChannel(chatId);

      if (success) {
        final chat = await getChatInfo(chatId, forceRefresh: true);
        if (chat != null) {
          final updatedChat = chat.copyWith(isMember: true);
          _updateChatInList(updatedChat);
        }
        print('✅ ChatProvider: Успешно подписались на канал');
      } else {
        _setError('Не удалось подписаться на канал');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка подписки на канал: $e');
      _setError('Ошибка подписки на канал: ${e.toString()}');
      return false;
    }
  }

  Future<bool> unsubscribeFromChannel(String chatId) async {
    try {
      print('📤 ChatProvider: Отписка от канала $chatId');
      final success = await _chatService.unsubscribeFromChannel(chatId);

      if (success) {
        final chat = await getChatInfo(chatId, forceRefresh: true);
        if (chat != null) {
          final updatedChat = chat.copyWith(isMember: false);
          _updateChatInList(updatedChat);
        }
        print('✅ ChatProvider: Успешно отписались от канала');
      } else {
        _setError('Не удалось отписаться от канала');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка отписки от канала: $e');
      _setError('Ошибка отписки от канала: ${e.toString()}');
      return false;
    }
  }

  // ========== ФАЙЛЫ И МЕДИА ==========

  Future<void> loadMedia({
    required String chatId,
    bool loadMore = false,
    String fileType = 'all',
  }) async {
    if (loadMore) {
      await _loadMoreMedia(chatId, fileType);
    } else {
      await _loadInitialMedia(chatId, fileType);
    }
  }

  Future<void> _loadInitialMedia(String chatId, String fileType) async {
    try {
      print('📤 ChatProvider: Загрузка медиа файлов чата $chatId');
      _mediaLoadingMore[chatId] = false;
      _hasMoreMedia[chatId] = true;

      final media = await _chatService.getMedia(
        chatId: chatId,
        fileType: fileType,
        limit: _mediaPageSize,
        offset: 0,
      );

      _mediaFiles = media;
      _mediaPage[chatId] = 0;
      _hasMoreMedia[chatId] = media.length >= _mediaPageSize;
      _mediaLoadingMore[chatId] = false;

      print('✅ ChatProvider: Загружено ${media
          .length} медиа файлов для чата $chatId');
      notifyListeners();
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки медиа файлов: $e');
    }
  }

  Future<void> _loadMoreMedia(String chatId, String fileType) async {
    if (_mediaLoadingMore[chatId] ?? false) return;

    try {
      print(
          '📤 ChatProvider: Загрузка дополнительных медиа файлов для чата $chatId');
      _mediaLoadingMore[chatId] = true;
      notifyListeners();

      final page = (_mediaPage[chatId] ?? 0) + 1;
      _mediaPage[chatId] = page;

      final moreMedia = await _chatService.getMedia(
        chatId: chatId,
        fileType: fileType,
        limit: _mediaPageSize,
        offset: page * _mediaPageSize,
      );

      if (moreMedia.isNotEmpty) {
        _mediaFiles = [..._mediaFiles, ...moreMedia];
      }

      _hasMoreMedia[chatId] = moreMedia.length >= _mediaPageSize;
      _mediaLoadingMore[chatId] = false;

      print('✅ ChatProvider: Загружено ${moreMedia
          .length} дополнительных медиа файлов для чата $chatId');
      notifyListeners();
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки дополнительных медиа файлов: $e');
      _mediaLoadingMore[chatId] = false;
      notifyListeners();
    }
  }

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
      print('📤 ChatProvider: Загрузка файла $fileName в чат $chatId');
      _setFileState(FileActionState.uploading);

      final result = await _chatService.uploadFile(
        chatId: chatId,
        fileName: fileName,
        fileUrl: fileUrl,
        fileType: fileType,
        fileSize: fileSize,
        mimeType: mimeType,
        thumbnailUrl: thumbnailUrl,
        duration: duration,
        width: width,
        height: height,
        description: description,
      );

      _setFileState(FileActionState.idle);

      if (result.isNotEmpty) {
        await loadMedia(chatId: chatId);
        print('✅ ChatProvider: Файл успешно загружен');
      } else {
        _setError('Не удалось загрузить файл');
      }

      return result;
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки файла: $e');
      _setFileState(FileActionState.error);
      _setError('Ошибка загрузки файла: ${e.toString()}');
      return {};
    }
  }

  Future<bool> deleteFile({
    required String chatId,
    required String fileId,
  }) async {
    try {
      print('📤 ChatProvider: Удаление файла $fileId из чата $chatId');
      _setFileState(FileActionState.deleting);

      final success = await _chatService.deleteFile(
        chatId: chatId,
        fileId: fileId,
      );

      _setFileState(FileActionState.idle);

      if (success) {
        await loadMedia(chatId: chatId);
        print('✅ ChatProvider: Файл успешно удален');
      } else {
        _setError('Не удалось удалить файл');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка удаления файла: $e');
      _setFileState(FileActionState.error);
      _setError('Ошибка удаления файла: ${e.toString()}');
      return false;
    }
  }

  Future<Map<String, dynamic>> getFileInfo(String fileId) async {
    try {
      print('📤 ChatProvider: Получение информации о файле $fileId');
      return await _chatService.getFileInfo(fileId);
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения информации о файле: $e');
      return {};
    }
  }

  // ========== АВАТАРКИ ==========

  Future<Map<String, dynamic>> generateChatAvatarUploadUrl({
    required String chatId,
    required String fileName,
    String contentType = 'image/jpeg',
  }) async {
    try {
      print('📤 ChatProvider: Генерация URL для загрузки аватарки чата $chatId');
      return await _chatService.generateChatAvatarUploadUrl(
        chatId: chatId,
        fileName: fileName,
        contentType: contentType,
      );
    } catch (e) {
      print('❌ ChatProvider: Ошибка генерации URL для аватарки: $e');
      return {};
    }
  }

  Future<Chat?> updateChatAvatar({
    required String chatId,
    required XFile imageFile,
  }) async {
    try {
      print('📤 ChatProvider: Обновление аватарки чата $chatId');
      final chat = await _chatService.updateChatAvatar(
        chatId: chatId,
        imageFile: imageFile,
      );

      if (chat != null) {
        _updateChatInList(chat);
        print('✅ ChatProvider: Аватарка чата успешно обновлена');
      } else {
        _setError('Не удалось обновить аватарку чата');
      }

      return chat;
    } catch (e) {
      print('❌ ChatProvider: Ошибка обновления аватарки чата: $e');
      _setError('Ошибка обновления аватарки чата: ${e.toString()}');
      return null;
    }
  }

  Future<Chat?> updateChatAvatarViaUrl({
    required String chatId,
    required String avatarUrl,
  }) async {
    try {
      print('📤 ChatProvider: Обновление аватарки чата $chatId через URL');
      final chat = await _chatService.updateChatAvatarViaUrl(
        chatId: chatId,
        avatarUrl: avatarUrl,
      );

      if (chat != null) {
        _updateChatInList(chat);
        print('✅ ChatProvider: Аватарка чата успешно обновлена через URL');
      } else {
        _setError('Не удалось обновить аватарку чата');
      }

      return chat;
    } catch (e) {
      print('❌ ChatProvider: Ошибка обновления аватарки чата через URL: $e');
      _setError('Ошибка обновления аватарки чата: ${e.toString()}');
      return null;
    }
  }

  Future<Chat?> updateChannelAvatarViaUrl({
    required String channelId,
    required String avatarUrl,
  }) async {
    try {
      print('📤 ChatProvider: Обновление аватарки канала $channelId через URL');
      final chat = await _chatService.updateChannelAvatarViaUrl(
        channelId: channelId,
        avatarUrl: avatarUrl,
      );

      if (chat != null) {
        _updateChatInList(chat);
        print('✅ ChatProvider: Аватарка канала успешно обновлена через URL');
      } else {
        _setError('Не удалось обновить аватарку канала');
      }

      return chat;
    } catch (e) {
      print('❌ ChatProvider: Ошибка обновления аватарки канала через URL: $e');
      _setError('Ошибка обновления аватарки канала: ${e.toString()}');
      return null;
    }
  }

  Future<bool> removeChatAvatar({
    required String chatId,
  }) async {
    try {
      print('📤 ChatProvider: Удаление аватарки чата $chatId');
      final success = await _chatService.removeChatAvatar(
        chatId: chatId,
      );

      if (success) {
        final chat = await getChatInfo(chatId, forceRefresh: true);
        if (chat != null) {
          _updateChatInList(chat);
        }
        print('✅ ChatProvider: Аватарка чата успешно удалена');
      } else {
        _setError('Не удалось удалить аватарку чата');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка удаления аватарки чата: $e');
      _setError('Ошибка удаления аватарки чата: ${e.toString()}');
      return false;
    }
  }

  // ========== МЕДИА СООБЩЕНИЙ ==========

  Future<Message?> sendPhotoMessage({
    required String chatId,
    required XFile imageFile,
    String? caption,
  }) async {
    try {
      print('📤 ChatProvider: Отправка фото сообщения в чат $chatId');
      _setMessageState(MessageLoadingState.sending, chatId);

      final message = await _chatService.sendPhotoMessage(
        chatId: chatId,
        imageFile: imageFile,
        caption: caption,
      );

      _setMessageState(MessageLoadingState.idle, chatId);

      if (message != null) {
        print('✅ ChatProvider: Фото сообщение успешно отправлено');
        _handleNewMessage(message);
      } else {
        _setError('Не удалось отправить фото сообщение');
      }

      return message;
    } catch (e) {
      print('❌ ChatProvider: Ошибка отправки фото сообщения: $e');
      _setError('Ошибка отправки фото сообщения: ${e.toString()}');
      _setMessageState(MessageLoadingState.error, chatId);
      return null;
    }
  }

  // ========== ЗАКЛАДКИ ==========

  Future<void> loadBookmarks({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📤 ChatProvider: Загрузка закладок');
      final bookmarks = await _chatService.getBookmarks(
        limit: limit,
        offset: offset,
      );

      _bookmarks = bookmarks;
      print('✅ ChatProvider: Загружено ${bookmarks.length} закладок');
      notifyListeners();
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки закладок: $e');
    }
  }

  Future<Map<String, dynamic>> addBookmark({
    required String messageId,
    String title = '',
    String notes = '',
  }) async {
    try {
      print('📤 ChatProvider: Добавление закладки для сообщения $messageId');
      final result = await _chatService.addBookmark(
        messageId: messageId,
        title: title,
        notes: notes,
      );

      if (result.isNotEmpty) {
        await loadBookmarks();
        print('✅ ChatProvider: Закладка успешно добавлена');
      } else {
        _setError('Не удалось добавить закладку');
      }

      return result;
    } catch (e) {
      print('❌ ChatProvider: Ошибка добавления закладки: $e');
      _setError('Ошибка добавления закладки: ${e.toString()}');
      return {};
    }
  }

  Future<bool> removeBookmark(String bookmarkId) async {
    try {
      print('📤 ChatProvider: Удаление закладки $bookmarkId');
      final success = await _chatService.removeBookmark(bookmarkId);

      if (success) {
        await loadBookmarks();
        print('✅ ChatProvider: Закладка успешно удалена');
      } else {
        _setError('Не удалось удалить закладку');
      }

      return success;
    } catch (e) {
      print('❌ ChatProvider: Ошибка удаления закладки: $e');
      _setError('Ошибка удаления закладки: ${e.toString()}');
      return false;
    }
  }

  // ========== АКТИВНОСТЬ ==========

  Future<void> loadActivityFeed({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📤 ChatProvider: Загрузка ленты активности');
      final feed = await _chatService.getActivityFeed(
        limit: limit,
        offset: offset,
      );

      _activityFeed = feed;
      print('✅ ChatProvider: Загружено ${feed
          .length} записей в ленте активности');
      notifyListeners();
    } catch (e) {
      print('❌ ChatProvider: Ошибка загрузки ленты активности: $e');
    }
  }

  // ========== ПОЛУЧЕНИЕ ДАННЫХ ==========

  Future<Map<String, dynamic>> getChatStats(String chatId) async {
    try {
      print('📤 ChatProvider: Получение статистики чата $chatId');
      return await _chatService.getChatStats(chatId);
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения статистики чата: $e');
      return {};
    }
  }

  Future<Map<String, dynamic>> getUserStats() async {
    try {
      print('📤 ChatProvider: Получение статистики пользователя');
      return await _chatService.getUserStats();
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения статистики пользователя: $e');
      return {};
    }
  }

  Future<Map<String, dynamic>> getOnlineStatus({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📤 ChatProvider: Получение онлайн статуса для чата $chatId');
      return await _chatService.getOnlineStatus(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ ChatProvider: Ошибка получения онлайн статуса: $e');
      return {};
    }
  }

  // ========== ОБРАБОТКА СОБЫТИЙ ==========

  void _handleChatEvent(Map<String, dynamic> event) {
    try {
      final type = event['type'] as String? ?? '';
      final data = event['data'] as Map<String, dynamic>? ?? {};

      if (type.isEmpty || data.isEmpty) return;

      switch (type) {
        case 'new_message':
        case 'message_sent':
          break;

        case 'message_edited':
          final chatId = data['chatId'] as String?;
          final messageId = data['messageId'] as String?;
          if (chatId != null && messageId != null) {
            _refreshMessage(chatId, messageId);
          }
          break;

        case 'message_deleted':
          final chatId = data['chatId'] as String?;
          final messageId = data['messageId'] as String?;
          if (chatId != null && messageId != null) {
            _removeMessage(chatId, messageId);
          }
          break;

        case 'chat_updated':
          final chatId = data['chatId'] as String?;
          if (chatId != null) {
            _refreshChat(chatId);
          }
          break;

        case 'reaction_added':
        case 'reaction_removed':
          final chatId = data['chatId'] as String?;
          final messageId = data['messageId'] as String?;
          if (chatId != null && messageId != null) {
            _refreshMessage(chatId, messageId);
          }
          break;

        case 'user_joined':
        case 'user_left':
        case 'user_removed':
        case 'users_invited':
        case 'user_banned':
        case 'user_unbanned':
        case 'user_muted':
          final chatId = data['chatId'] as String?;
          if (chatId != null) {
            _refreshParticipants(chatId);
            _refreshBannedUsers(chatId);
          }
          break;

        case 'user_role_changed':
          final chatId = data['chatId'] as String?;
          final userId = data['userId'] as String?;
          if (chatId != null) {
            _refreshParticipants(chatId);
            _updateUserRoleInCache(chatId, userId);
          }
          break;

        case 'chat_created':
        case 'private_chat_created':
        case 'channel_created':
          final chatId = data['chatId'] as String?;
          if (chatId != null) {
            _refreshChats();
          }
          break;

        case 'message_pinned':
        case 'message_unpinned':
          final chatId = data['chatId'] as String?;
          final messageId = data['messageId'] as String?;
          if (chatId != null && messageId != null) {
            _refreshMessage(chatId, messageId);
            _refreshPinnedMessages(chatId);
          }
          break;

        case 'file_uploaded':
        case 'file_deleted':
          final chatId = data['chatId'] as String?;
          if (chatId != null) {
            _refreshMedia(chatId);
          }
          break;

        case 'cross_post_created':
        case 'cross_post_deleted':
          _refreshCrossPosts();
          break;

        case 'typing_started':
          final chatId = data['chatId'] as String?;
          final userId = data['userId'] as String?;
          if (chatId != null && userId != null) {
            if (!_typingStatus.containsKey(chatId)) {
              _typingStatus[chatId] = {};
            }
            _typingStatus[chatId]![userId] = {
              'isTyping': true,
              'timestamp': DateTime
                  .now()
                  .millisecondsSinceEpoch,
            };

            if (_selectedChat?.id == chatId) {
              notifyListeners();
            }
          }
          break;

        case 'typing_ended':
          final chatId = data['chatId'] as String?;
          final userId = data['userId'] as String?;
          if (chatId != null && userId != null) {
            if (_typingStatus.containsKey(chatId)) {
              _typingStatus[chatId]!.remove(userId);

              if (_selectedChat?.id == chatId) {
                notifyListeners();
              }
            }
          }
          break;

        case 'messages_read':
          final chatId = data['chatId'] as String?;
          if (chatId != null) {
            final index = _chats.indexWhere((c) => c.id == chatId);
            if (index != -1) {
              final oldChat = _chats[index];
              final updatedChat = oldChat.copyWith(unreadCount: 0);
              _chats[index] = updatedChat;

              if (_selectedChat?.id == chatId) {
                _selectedChat = updatedChat;
              }

              _filterChats();
              notifyListeners();
            }
          }
          break;

        default:
          print('⚠️ ChatProvider: Неизвестный тип события: $type');
      }
    } catch (e) {
      print('❌ ChatProvider: Ошибка обработки события чата: $e');
    }
  }

  void _updateUserRoleInCache(String chatId, String? userId) {
    try {
      if (userId == null) return;

      if (_participants.containsKey(chatId)) {
        final index = _participants[chatId]!.indexWhere((user) =>
        user.id == userId);
        if (index != -1) {
          // TODO: Обновить роль пользователя в кэше
          notifyListeners();
        }
      }
    } catch (e) {
      print('❌ Error updating user role in cache: $e');
    }
  }

  // ========== ОБНОВЛЕНИЕ КЭША ==========

  void _refreshChat(String chatId) {
    Future.delayed(Duration(milliseconds: 100), () async {
      try {
        final chat = await getChatInfo(chatId, forceRefresh: true);
        if (chat != null) {
          _updateChatInList(chat);
        }
      } catch (e) {
        print('❌ ChatProvider: Ошибка обновления чата в кэше: $e');
      }
    });
  }

  void _refreshMessage(String chatId, String messageId) {
    Future.delayed(Duration(milliseconds: 100), () async {
      try {
        await loadMessages(chatId: chatId, refresh: true);
      } catch (e) {
        print('❌ ChatProvider: Ошибка обновления сообщения в кэше: $e');
      }
    });
  }

  void _refreshMessages(String chatId) {
    Future.delayed(Duration(milliseconds: 100), () async {
      try {
        await loadMessages(chatId: chatId, refresh: true);
      } catch (e) {
        print('❌ ChatProvider: Ошибка обновления сообщений в кэше: $e');
      }
    });
  }

  void _removeMessage(String chatId, String messageId) {
    try {
      if (_messages.containsKey(chatId)) {
        _messages[chatId]!.removeWhere((m) => m.id == messageId);
        notifyListeners();
      }
    } catch (e) {
      print('❌ ChatProvider: Ошибка удаления сообщения из кэша: $e');
    }
  }

  void _refreshParticipants(String chatId) {
    Future.delayed(Duration(milliseconds: 100), () async {
      try {
        await loadParticipants(chatId: chatId);
      } catch (e) {
        print('❌ ChatProvider: Ошибка обновления участников в кэше: $e');
      }
    });
  }

  void _refreshBannedUsers(String chatId) {
    Future.delayed(Duration(milliseconds: 100), () async {
      try {
        await loadBannedUsers(chatId: chatId);
      } catch (e) {
        print('❌ ChatProvider: Ошибка обновления забаненных пользователей: $e');
      }
    });
  }

  void _refreshMedia(String chatId) {
    Future.delayed(Duration(milliseconds: 100), () async {
      try {
        await loadMedia(chatId: chatId);
      } catch (e) {
        print('❌ ChatProvider: Ошибка обновления медиа файлов: $e');
      }
    });
  }

  void _refreshPinnedMessages(String chatId) {
    Future.delayed(Duration(milliseconds: 100), () async {
      try {
        await loadPinnedMessages(chatId: chatId);
      } catch (e) {
        print('❌ ChatProvider: Ошибка обновления закрепленных сообщений: $e');
      }
    });
  }

  void _refreshCrossPosts() {
    Future.delayed(Duration(milliseconds: 100), () async {
      try {
        await loadCrossPosts();
      } catch (e) {
        print('❌ ChatProvider: Ошибка обновления кросс-постов: $e');
      }
    });
  }

  // ========== УПРАВЛЕНИЕ СОСТОЯНИЯМИ ==========

  void _setChatState(ChatLoadingState state) {
    _chatState = state;
    if (state == ChatLoadingState.error) {
      Future.delayed(Duration(seconds: 3), () {
        if (_chatState == ChatLoadingState.error) {
          _chatState = ChatLoadingState.idle;
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void _setMessageState(MessageLoadingState state, String? chatId) {
    _messageState = state;
    if (state == MessageLoadingState.error) {
      Future.delayed(Duration(seconds: 3), () {
        if (_messageState == MessageLoadingState.error) {
          _messageState = MessageLoadingState.idle;
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void _setParticipantsState(ParticipantsLoadingState state, String? chatId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _participantsState = state;

      if (state == ParticipantsLoadingState.error) {
        Future.delayed(const Duration(seconds: 3), () {
          if (_participantsState == ParticipantsLoadingState.error) {
            _participantsState = ParticipantsLoadingState.idle;
            notifyListeners();
          }
        });
      }

      notifyListeners();
    });
  }

  void _setSearchState(SearchLoadingState state) {
    _searchState = state;
    if (state == SearchLoadingState.error) {
      Future.delayed(Duration(seconds: 3), () {
        if (_searchState == SearchLoadingState.error) {
          _searchState = SearchLoadingState.idle;
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void _setModeratorState(ModeratorActionState state) {
    _moderatorState = state;
    if (state == ModeratorActionState.error) {
      Future.delayed(Duration(seconds: 3), () {
        if (_moderatorState == ModeratorActionState.error) {
          _moderatorState = ModeratorActionState.idle;
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void _setFileState(FileActionState state) {
    _fileState = state;
    if (state == FileActionState.error) {
      Future.delayed(Duration(seconds: 3), () {
        if (_fileState == FileActionState.error) {
          _fileState = FileActionState.idle;
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void _setError(String message) {
    print('⚠️ ChatProvider: Установка ошибки: $message');
    _errorMessage = message;
    notifyListeners();

    Timer(const Duration(seconds: 5), () {
      if (_errorMessage == message) {
        _errorMessage = null;
        notifyListeners();
      }
    });
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // ========== УПРАВЛЕНИЕ КЭШЕМ ==========

  void clearCache() {
    print('🗑️ ChatProvider: Очистка кэша');

    _chatService.clearCache();
    _messages.clear();
    _participants.clear();
    _publicChannels.clear();
    _searchResults.clear();
    _bannedUsers.clear();
    _mediaFiles.clear();
    _bookmarks.clear();
    _activityFeed.clear();
    _crossPosts.clear();

    _hasMoreMessages.clear();
    _messagesLoadingMore.clear();
    _participantsLoadingMore.clear();
    _hasMoreParticipants.clear();
    _mediaLoadingMore.clear();
    _hasMoreMedia.clear();

    _participantsPage.clear();
    _mediaPage.clear();
    _crossPostsPage.clear();

    _typingStatus.clear();
    if (_typingTimer != null) {
      _typingTimer!.cancel();
      _typingTimer = null;
    }

    print('✅ ChatProvider: Кэш очищен');
    notifyListeners();
  }

  void clearChatCache(String chatId) {
    print('🗑️ ChatProvider: Очистка кэша для чата $chatId');

    _chatService.clearChatCache(chatId);
    _messages.remove(chatId);
    _participants.remove(chatId);
    _hasMoreMessages.remove(chatId);
    _messagesLoadingMore.remove(chatId);
    _participantsLoadingMore.remove(chatId);
    _hasMoreParticipants.remove(chatId);
    _mediaLoadingMore.remove(chatId);
    _hasMoreMedia.remove(chatId);
    _participantsPage.remove(chatId);
    _mediaPage.remove(chatId);

    _typingStatus.remove(chatId);

    print('✅ ChatProvider: Кэш для чата $chatId очищен');
    notifyListeners();
  }

  // ========== СИНХРОНИЗАЦИЯ ==========

  Future<void> syncChatData(String chatId) async {
    try {
      print('🔄 ChatProvider: Синхронизация данных чата $chatId');

      await Future.wait([
        getChatInfo(chatId, forceRefresh: true),
        loadMessages(chatId: chatId, refresh: true),
        loadParticipants(chatId: chatId),
        loadMedia(chatId: chatId),
        loadPinnedMessages(chatId: chatId),
        if (_selectedChat != null && !_selectedChat!.isPrivate) loadBannedUsers(
            chatId: chatId),
      ]);

      print('✅ ChatProvider: Данные чата успешно синхронизированы');
    } catch (e) {
      print('❌ ChatProvider: Ошибка синхронизации данных чата: $e');
    }
  }

  Future<void> syncAllData() async {
    try {
      print('🔄 ChatProvider: Синхронизация всех данных');

      await Future.wait([
        refreshChats(),
        loadBookmarks(),
        loadActivityFeed(),
        loadCrossPosts(),
      ]);

      print('✅ ChatProvider: Все данные успешно синхронизированы');
    } catch (e) {
      print('❌ ChatProvider: Ошибка синхронизации всех данных: $e');
    }
  }

  // ========== ОТЛАДКА ==========

  void printDebugInfo() {
    print('\n🔍 ChatProvider: Отладочная информация 🔍');
    print('📊 Количество чатов: ${_chats.length}');
    print('📊 Отфильтровано чатов: ${_filteredChats.length}');
    print('📊 Публичных каналов: ${_publicChannels.length}');
    print('📊 Результатов поиска: ${_searchResults.length}');
    print('📊 Забаненных пользователей: ${_bannedUsers.length}');
    print('📊 Медиа файлов: ${_mediaFiles.length}');
    print('📊 Закладок: ${_bookmarks.length}');
    print('📊 Записей в ленте: ${_activityFeed.length}');
    print('📊 Кросс-постов: ${_crossPosts.length}');
    print('📊 Кэшировано сообщений в ${_messages.length} чатах');
    print('📊 Кэшировано участников в ${_participants.length} чатах');
    print('🎯 Выбранный чат: ${_selectedChat?.name} (${_selectedChat?.id})');
    print('🔎 Поисковый запрос: "$_searchQuery"');
    print('⌨️  Статусов печатания: ${_typingStatus.length}');
    print('⚡ Состояние чатов: $_chatState');
    print('💬 Состояние сообщений: $_messageState');
    print('👥 Состояние участников: $_participantsState');
    print('🔍 Состояние поиска: $_searchState');
    print('🔨 Состояние модерации: $_moderatorState');
    print('📎 Состояние файлов: $_fileState');
    print('❌ Ошибка: $_errorMessage');
    print('📈 Пагинация чатов: страница $_chatPage, осталось: $_hasMoreChats');
    print('-' * 50);
  }

  // ========== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ==========

  ChatService get chatService => _chatService;

  bool isCurrentUser(String userId) {
    return userId == _currentUser?.id;
  }

  bool isMessageMine(Message message) {
    return message.sender.id == _currentUser?.id;
  }

  bool canSendMessagesInChat(Chat chat) {
    return _chatRepository.canSendMessages(chat, chat.userRole);
  }

  Future<String> getChatDisplayName(Chat chat) async {
    return await _chatRepository.getChatDisplayName(chat);
  }

  Future<String> getChatDisplayAvatar(Chat chat) async {
    return await _chatRepository.getChatDisplayAvatar(chat);
  }

  // ========== ОЧИСТКА РЕСУРСОВ ==========

  @override
  void dispose() {
    print('🔌 ChatProvider: Освобождение ресурсов...');
    _disposed = true;

    _chatsSubscription?.cancel();
    _newMessagesSubscription?.cancel();
    _chatUpdatesSubscription?.cancel();
    _chatEventsSubscription?.cancel();

    if (_typingTimer != null) {
      _typingTimer!.cancel();
      _typingTimer = null;
    }

    _chatService.dispose();

    print('✅ ChatProvider: Ресурсы освобождены');
    super.dispose();
  }
}