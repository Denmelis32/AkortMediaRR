// lib/services/chat_service.dart - ПОЛНЫЙ ОБНОВЛЕННЫЙ ФАЙЛ
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../repositories/chat_repository.dart';
import '../core/models/chat_models/chat.dart';
import '../core/models/chat_models/message.dart';
import '../core/models/user_model.dart';
import '../providers/auth_provider.dart';
import '../core/models/model_parser.dart';

class ChatService {
  final ChatRepository _repository;
  final AuthProvider? _authProvider;

  // Кэширование
  final Map<String, Chat> _chatCache = {};
  final Map<String, List<Message>> _messageCache = {};
  final Map<String, List<User>> _participantCache = {};
  final Map<String, DateTime> _chatCacheTime = {};
  final Map<String, DateTime> _messageCacheTime = {};
  final Map<String, DateTime> _participantCacheTime = {};
  final Duration _cacheDuration = Duration(minutes: 5);

  // Stream контроллеры
  final StreamController<List<Chat>> _chatsController = StreamController<
      List<Chat>>.broadcast();
  final StreamController<Message> _newMessagesController = StreamController<
      Message>.broadcast();
  final StreamController<Chat> _chatUpdatesController = StreamController<
      Chat>.broadcast();
  final StreamController<
      Map<String, dynamic>> _chatEventsController = StreamController<
      Map<String, dynamic>>.broadcast();

  // Пагинация
  final Map<String, int> _messagePage = {};
  final Map<String, bool> _hasMoreMessages = {};
  final int _pageSize = 50;

  // Тайпинг статусы
  final Map<String, Map<String, dynamic>> _typingStatus = {};
  final Map<String, Timer> _typingTimers = {};

  // Геттеры
  Stream<List<Chat>> get chatsStream => _chatsController.stream;

  Stream<Message> get newMessagesStream => _newMessagesController.stream;

  Stream<Chat> get chatUpdatesStream => _chatUpdatesController.stream;

  Stream<Map<String, dynamic>> get chatEventsStream =>
      _chatEventsController.stream;

  ChatService({
    required ChatRepository repository,
    AuthProvider? authProvider,
  })
      : _repository = repository,
        _authProvider = authProvider;

  // ========== ИНИЦИАЛИЗАЦИЯ ==========

  Future<void> initialize() async {
    try {
      print('🔧 Initializing ChatService...');

      // Устанавливаем токен из AuthProvider
      if (_authProvider?.token != null) {
        ChatRepository.setAuthToken(_authProvider!.token!);
      }

      print('✅ ChatService initialized successfully');
    } catch (e) {
      print('❌ ChatService initialization error: $e');
    }
  }

  // ========== ПРИВАТНЫЕ ЧАТЫ И СТАТУСЫ (НОВЫЕ ФУНКЦИИ) ==========

  /// Создать приватный чат с другим пользователем
  Future<Chat?> createPrivateChat({
    required String otherUserId,
  }) async {
    try {
      print('📱 ChatService: Creating private chat with user $otherUserId');

      final chat = await _repository.createPrivateChat(
        otherUserId: otherUserId,
      );

      if (chat != null) {
        _chatCache[chat.id] = chat;
        _chatsController.add(_getCachedChats());
        _notifyEvent('private_chat_created', {
          'chatId': chat.id,
          'otherUserId': otherUserId,
        });
        print('✅ Private chat created: ${chat.id}');
      }

      return chat;
    } catch (e, stackTrace) {
      print('❌ ChatService error creating private chat: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Получить информацию о собеседнике в приватном чате
  Future<User?> getConversationPartner({
    required String chatId,
  }) async {
    try {
      print('📱 ChatService: Getting conversation partner for chat $chatId');

      final partner = await _repository.getConversationPartner(
        chatId: chatId,
      );

      if (partner != null) {
        print('✅ Conversation partner: ${partner.displayName}');
      }

      return partner;
    } catch (e, stackTrace) {
      print('❌ ChatService error getting conversation partner: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Получить статус сообщения (кто прочитал, когда)
  Future<Map<String, dynamic>> getMessageStatus({
    required String messageId,
  }) async {
    try {
      print('📱 ChatService: Getting message status for $messageId');

      final status = await _repository.getMessageStatus(
        messageId: messageId,
      );

      return status;
    } catch (e, stackTrace) {
      print('❌ ChatService error getting message status: $e');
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
          '📱 ChatService: Updating typing status for chat $chatId to $isTyping');

      final success = await _repository.updateTypingStatus(
        chatId: chatId,
        isTyping: isTyping,
      );

      if (success) {
        print('✅ Typing status updated');

        // Локально обновляем статус
        final userId = _authProvider?.user?.id;
        if (userId != null) {
          if (!_typingStatus.containsKey(chatId)) {
            _typingStatus[chatId] = {};
          }
          _typingStatus[chatId]![userId] = {
            'isTyping': isTyping,
            'updatedAt': DateTime.now().toIso8601String(),
          };

          // Очищаем предыдущий таймер
          if (_typingTimers.containsKey('$chatId-$userId')) {
            _typingTimers['$chatId-$userId']!.cancel();
          }

          // Автоматически очищаем статус через 5 секунд
          if (isTyping) {
            final timer = Timer(Duration(seconds: 5), () {
              _typingStatus[chatId]!.remove(userId);
              _notifyEvent('typing_ended', {
                'chatId': chatId,
                'userId': userId,
              });
            });
            _typingTimers['$chatId-$userId'] = timer;
          } else {
            _typingStatus[chatId]!.remove(userId);
          }

          _notifyEvent(isTyping ? 'typing_started' : 'typing_ended', {
            'chatId': chatId,
            'userId': userId,
          });
        }
      }

      return success;
    } catch (e, stackTrace) {
      print('❌ ChatService error updating typing status: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить статусы "печатает..." для чата
  Future<Map<String, dynamic>> getTypingStatus({
    required String chatId,
  }) async {
    try {
      print('📱 ChatService: Getting typing status for chat $chatId');

      final status = await _repository.getTypingStatus(
        chatId: chatId,
      );

      return status;
    } catch (e, stackTrace) {
      print('❌ ChatService error getting typing status: $e');
      print('❌ Stack trace: $stackTrace');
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
      print('📱 ChatService: Marking messages as read for chat $chatId');
      print('📱 Mark all: $markAll, Message IDs: $messageIds');

      final success = await _repository.markMessagesAsRead(
        chatId: chatId,
        messageIds: messageIds,
        markAll: markAll,
      );

      if (success) {
        print('✅ Messages marked as read successfully');

        // Обновляем локальный кэш
        if (_chatCache.containsKey(chatId)) {
          final oldChat = _chatCache[chatId]!;
          final newChat = oldChat.copyWith(unreadCount: 0);
          _chatCache[chatId] = newChat;
          _chatsController.add(_getCachedChats());
        }

        _notifyEvent('messages_read', {
          'chatId': chatId,
          'messageIds': messageIds,
          'markAll': markAll,
        });
      }

      return success;
    } catch (e, stackTrace) {
      print('❌ ChatService error marking messages as read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== НОВЫЕ ФУНКЦИИ ДЛЯ ПРОЧИТАННЫХ/НЕПРОЧИТАННЫХ СООБЩЕНИЙ ==========

  /// Получить последнее сообщение в чате
  Future<Message?> getLastMessage({
    required String chatId,
  }) async {
    try {
      print('📱 ChatService: Getting last message for chat $chatId');
      return await _repository.getLastMessage(chatId: chatId);
    } catch (e, stackTrace) {
      print('❌ ChatService error getting last message: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Получить статистику непрочитанных сообщений по чатам
  Future<Map<String, dynamic>> getUnreadStats() async {
    try {
      print('📱 ChatService: Getting unread stats');
      return await _repository.getUnreadStats();
    } catch (e, stackTrace) {
      print('❌ ChatService error getting unread stats: $e');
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
  Future<bool> hasUnreadMessages({
    required String chatId,
  }) async {
    try {
      print('📱 ChatService: Checking unread messages for chat $chatId');
      return await _repository.hasUnreadMessages(chatId: chatId);
    } catch (e, stackTrace) {
      print('❌ ChatService error checking unread messages: $e');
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
      print('📱 ChatService: Getting unread messages for chat $chatId');
      return await _repository.getUnreadMessages(chatId: chatId, limit: limit);
    } catch (e, stackTrace) {
      print('❌ ChatService error getting unread messages: $e');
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
          '📱 ChatService: Marking message $messageId as read in chat $chatId');
      return await _repository.markMessageAsRead(
        chatId: chatId,
        messageId: messageId,
      );
    } catch (e, stackTrace) {
      print('❌ ChatService error marking message as read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить время последнего прочтения в чате
  Future<DateTime?> getLastReadTime({
    required String chatId,
  }) async {
    try {
      print('📱 ChatService: Getting last read time for chat $chatId');
      return await _repository.getLastReadTime(chatId: chatId);
    } catch (e, stackTrace) {
      print('❌ ChatService error getting last read time: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Получить сводку статусов всех сообщений в чате
  Future<Map<String, dynamic>> getChatMessageStatusSummary({
    required String chatId,
  }) async {
    try {
      print('📱 ChatService: Getting message status summary for chat $chatId');
      return await _repository.getChatMessageStatusSummary(chatId: chatId);
    } catch (e, stackTrace) {
      print('❌ ChatService error getting message status summary: $e');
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
      print('📱 ChatService: Marking all chats as read');
      return await _repository.markAllChatsAsRead();
    } catch (e, stackTrace) {
      print('❌ ChatService error marking all chats as read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить детальную информацию о непрочитанных сообщениях
  Future<List<Map<String, dynamic>>> getDetailedUnreadInfo() async {
    try {
      print('📱 ChatService: Getting detailed unread info');
      return await _repository.getDetailedUnreadInfo();
    } catch (e, stackTrace) {
      print('❌ ChatService error getting detailed unread info: $e');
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
          '📱 ChatService: Getting read status for message $messageId in chat $chatId');
      return await _repository.getMessageReadStatus(
        chatId: chatId,
        messageId: messageId,
      );
    } catch (e, stackTrace) {
      print('❌ ChatService error getting message read status: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  /// Получить количество непрочитанных сообщений в конкретном чате
  Future<int> getChatUnreadCount({
    required String chatId,
  }) async {
    try {
      print('📱 ChatService: Getting unread count for chat $chatId');
      return await _repository.getChatUnreadCount(chatId: chatId);
    } catch (e, stackTrace) {
      print('❌ ChatService error getting chat unread count: $e');
      print('❌ Stack trace: $stackTrace');
      return 0;
    }
  }

  /// Отметить все непрочитанные сообщения в чате как прочитанные (удобный метод)
  Future<bool> markAllUnreadMessagesAsRead({
    required String chatId,
  }) async {
    try {
      print(
          '📱 ChatService: Marking all unread messages as read in chat $chatId');
      return await _repository.markAllUnreadMessagesAsRead(chatId: chatId);
    } catch (e, stackTrace) {
      print('❌ ChatService error marking all unread messages as read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить время последнего сообщения в чате
  Future<DateTime?> getLastMessageTime({
    required String chatId,
  }) async {
    try {
      print('📱 ChatService: Getting last message time for chat $chatId');
      return await _repository.getLastMessageTime(chatId: chatId);
    } catch (e, stackTrace) {
      print('❌ ChatService error getting last message time: $e');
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
          '📱 ChatService: Checking if message $messageId is read in chat $chatId');
      return await _repository.isMessageRead(
        chatId: chatId,
        messageId: messageId,
      );
    } catch (e, stackTrace) {
      print('❌ ChatService error checking if message is read: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить количество новых сообщений с момента последнего прочтения
  Future<int> getNewMessagesCount({
    required String chatId,
  }) async {
    try {
      print('📱 ChatService: Getting new messages count for chat $chatId');
      return await _repository.getNewMessagesCount(chatId: chatId);
    } catch (e, stackTrace) {
      print('❌ ChatService error getting new messages count: $e');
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
      print('📱 ChatService: Updating last read time for chat $chatId');
      return await _repository.updateLastReadTime(
        chatId: chatId,
        readTime: readTime,
      );
    } catch (e, stackTrace) {
      print('❌ ChatService error updating last read time: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  /// Получить статистику сообщений (прочитанные vs непрочитанные)
  Future<Map<String, int>> getMessageStats({
    required String chatId,
  }) async {
    try {
      print('📱 ChatService: Getting message stats for chat $chatId');
      return await _repository.getMessageStats(chatId: chatId);
    } catch (e, stackTrace) {
      print('❌ ChatService error getting message stats: $e');
      print('❌ Stack trace: $stackTrace');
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
          '📱 ChatService: Checking if should show unread notification for chat $chatId');
      return await _repository.shouldShowUnreadNotification(chatId: chatId);
    } catch (e, stackTrace) {
      print('❌ ChatService error checking unread notification: $e');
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
      print('📱 ChatService: Syncing read statuses for chat $chatId');
      return await _repository.syncReadStatuses(
        chatId: chatId,
        readMessageIds: readMessageIds,
      );
    } catch (e, stackTrace) {
      print('❌ ChatService error syncing read statuses: $e');
      print('❌ Stack trace: $stackTrace');
      return false;
    }
  }

  // ========== ОБРАБОТКА СОБЫТИЙ ==========

  void _notifyEvent(String eventType, Map<String, dynamic> data) {
    try {
      final event = {
        'type': eventType,
        'data': data,
        'timestamp': DateTime.now().toIso8601String(),
      };
      _chatEventsController.add(event);
    } catch (e) {
      print('❌ Error notifying event: $e');
    }
  }

  // ========== ЧАТЫ ==========

// lib/services/chat_service.dart
  Future<List<Chat>> getChats({
    String type = 'all',
    String? category,
    String? search,
    bool refresh = false,
    int page = 0,
  }) async {
    try {
      print('📱 ChatService.getChats: Начало загрузки чатов');
      print('📱 Параметры: page=$page, type=$type, refresh=$refresh');

      // Ключ кэша
      final cacheKey = 'chats_${type}_${category}_${search}_$page';

      // Проверяем кэш, если не требуется обновление
      if (!refresh && _chatCacheTime.containsKey(cacheKey)) {
        final cachedTime = _chatCacheTime[cacheKey]!;
        if (DateTime.now().difference(cachedTime) < _cacheDuration) {
          print('📦 ChatService: Возвращаем кэшированные чаты');
          return _getCachedChats();
        }
      }

      print(
          '📤 ChatService: Получаем чаты с сервера (page: $page, type: $type)');
      final chats = await _repository.getChats(
        type: type,
        category: category,
        search: search,
        offset: page * _pageSize,
        limit: _pageSize,
      );

      // ОТЛАДКА: проверяем, что вернул репозиторий
      print('✅ ChatService: Репозиторий вернул ${chats.length} чатов');

      if (chats.isNotEmpty) {
        final firstChat = chats[0];
        print('🔍 ChatService: ПЕРВЫЙ ЧАТ ОТ РЕПОЗИТОРИЯ:');
        print('   ID: ${firstChat.id}');
        print('   Name: ${firstChat.name}');
        print('   lastMessagePreview: "${firstChat.lastMessagePreview}"');
        print('   lastMessageSender: "${firstChat.lastMessageSender}"');
        print('   lastMessageAt: ${firstChat.lastMessageAt}');
        print('   hasUnread: ${firstChat.hasUnread}');
        print('   unreadCount: ${firstChat.unreadCount}');
      }

      // Обогащаем приватные чаты с собеседниками
      await _enrichPrivateChatsWithPartners(chats);

      // Сохраняем в кэш
      if (page == 0) {
        _chatCache.clear();
        for (final chat in chats) {
          _chatCache[chat.id] = chat;
        }
        _chatCacheTime[cacheKey] = DateTime.now();
      } else {
        for (final chat in chats) {
          _chatCache[chat.id] = chat;
        }
      }

      print('✅ ChatService: Получено ${chats.length} чатов');

      // Отправляем обновление через stream
      _chatsController.add(chats);

      return chats;
    } catch (e) {
      print('❌ ChatService.getChats: Ошибка получения чатов: $e');

      // Пробуем вернуть из кэша в случае ошибки
      if (page == 0 && _chatCache.isNotEmpty) {
        print('⚠️ ChatService: Возвращаем кэшированные чаты из-за ошибки');
        return _getCachedChats();
      }

      return [];
    }
  }

  /// Обогащает приватные чаты информацией о собеседниках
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
            print('⚠️ Error loading partner for chat ${chat.id}: $e');
          }
        }
      }
    } catch (e) {
      print('⚠️ Error enriching private chats: $e');
    }
  }

  List<Chat> _getCachedChats() {
    return List<Chat>.from(_chatCache.values)
      ..sort((a, b) =>
          (b.lastMessageAt ?? b.createdAt).compareTo(
          a.lastMessageAt ?? a.createdAt));
  }

  Future<Chat?> getChatInfo(String chatId, {bool forceRefresh = false}) async {
    try {
      // Проверяем кэш
      if (!forceRefresh && _chatCache.containsKey(chatId)) {
        final cachedChat = _chatCache[chatId]!;
        final cachedTime = _chatCacheTime['chat_$chatId'];

        if (cachedTime != null &&
            DateTime.now().difference(cachedTime) < _cacheDuration) {
          print('📦 Returning cached chat info for $chatId');
          return cachedChat;
        }
      }

      print('📤 Getting chat info for $chatId');
      final chat = await _repository.getChatInfo(chatId);

      if (chat != null) {
        _chatCache[chat.id] = chat;
        _chatCacheTime['chat_${chat.id}'] = DateTime.now();
        print('✅ Got chat info: ${chat.name}');
      }

      return chat;
    } catch (e) {
      print('❌ Error getting chat info: $e');

      // Возвращаем из кэша в случае ошибки
      if (_chatCache.containsKey(chatId)) {
        print('⚠️ Returning cached chat info due to error');
        return _chatCache[chatId];
      }

      return null;
    }
  }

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
      print('📤 Creating chat: $name (type: $type)');
      final chat = await _repository.createChat(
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

      if (chat != null) {
        _chatCache[chat.id] = chat;
        _chatsController.add(_getCachedChats());
        _notifyEvent('chat_created', {
          'chatId': chat.id,
          'chatName': chat.name,
          'type': chat.type,
        });
        print('✅ Chat created: ${chat.id}');
      }

      return chat;
    } catch (e) {
      print('❌ Error creating chat: $e');
      return null;
    }
  }

  // ========== СООБЩЕНИЯ ==========

  Future<List<Message>> getMessages({
    required String chatId,
    bool loadMore = false,
    bool refresh = false,
  }) async {
    try {
      // Ключ кэша
      final cacheKey = 'messages_$chatId';

      // Если не загружаем больше и не обновляем, проверяем кэш
      if (!loadMore && !refresh && _messageCacheTime.containsKey(cacheKey)) {
        final cachedTime = _messageCacheTime[cacheKey]!;
        if (DateTime.now().difference(cachedTime) < _cacheDuration) {
          print('📦 Returning cached messages for chat $chatId');
          return _messageCache[chatId] ?? [];
        }
      }

      print('📤 Getting messages for chat $chatId (loadMore: $loadMore)');
      final messages = await _repository.getMessages(
        chatId: chatId,
        limit: _pageSize,
        offset: loadMore ? (_messagePage[chatId] ?? 0) * _pageSize : 0,
      );

      // Обновляем кэш
      if (!loadMore) {
        _messageCache[chatId] = messages;
        _messagePage[chatId] = 0;
      } else {
        final currentMessages = _messageCache[chatId] ?? [];
        _messageCache[chatId] = [...currentMessages, ...messages];
        _messagePage[chatId] = (_messagePage[chatId] ?? 0) + 1;
      }

      // Обновляем флаг наличия дополнительных сообщений
      _hasMoreMessages[chatId] = messages.length >= _pageSize;

      // Сохраняем время кэширования
      _messageCacheTime[cacheKey] = DateTime.now();

      print('✅ Got ${messages.length} messages for chat $chatId');
      return _messageCache[chatId] ?? [];
    } catch (e) {
      print('❌ Error getting messages: $e');

      // Пробуем вернуть из кэша в случае ошибки
      if (_messageCache.containsKey(chatId)) {
        print('⚠️ Returning cached messages due to error');
        return _messageCache[chatId]!;
      }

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
      print('📤 Getting messages by date for chat $chatId: $date');
      final messages = await _repository.getMessagesByDate(
        chatId: chatId,
        date: date,
        limit: limit,
        offset: offset,
      );

      print('✅ Got ${messages.length} messages by date');
      return messages;
    } catch (e) {
      print('❌ Error getting messages by date: $e');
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
      print('📤 Getting messages by type for chat $chatId: $type');
      final messages = await _repository.getMessagesByType(
        chatId: chatId,
        type: type,
        limit: limit,
        offset: offset,
      );

      print('✅ Got ${messages.length} messages by type');
      return messages;
    } catch (e) {
      print('❌ Error getting messages by type: $e');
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
    try {
      print('📤 Sending message to chat $chatId');
      final message = await _repository.sendMessage(
        chatId: chatId,
        content: content,
        messageType: messageType,
        fileUrl: fileUrl,
        fileName: fileName,
        fileSize: fileSize,
        replyTo: replyTo,
      );

      if (message != null) {
        // Добавляем сообщение в кэш
        if (!_messageCache.containsKey(chatId)) {
          _messageCache[chatId] = [];
        }
        _messageCache[chatId]!.add(message);

        // Отправляем через stream
        _newMessagesController.add(message);
        _notifyEvent('message_sent', {
          'chatId': chatId,
          'messageId': message.id,
        });

        // Обновляем кэш времени
        _messageCacheTime['messages_$chatId'] = DateTime.now();

        // Обновляем информацию о чате
        if (_chatCache.containsKey(chatId)) {
          final oldChat = _chatCache[chatId]!;
          final newChat = oldChat.copyWith(
            lastMessageAt: message.createdAt,
            lastMessagePreview: message.content,
          );
          _chatCache[chatId] = newChat;
          _chatsController.add(_getCachedChats());
        }

        print('✅ Message sent: ${message.id}');
      }

      return message;
    } catch (e) {
      print('❌ Error sending message: $e');
      return null;
    }
  }

  Future<Message?> editMessage({
    required String messageId,
    required String content,
  }) async {
    try {
      print('📤 Editing message $messageId');
      final message = await _repository.editMessage(
        messageId: messageId,
        content: content,
      );

      if (message != null) {
        // Обновляем сообщение в кэше
        final chatId = message.chatId;
        if (_messageCache.containsKey(chatId)) {
          final index = _messageCache[chatId]!.indexWhere((m) =>
          m.id == messageId);
          if (index != -1) {
            _messageCache[chatId]![index] = message;
            _notifyEvent('message_edited', {
              'chatId': chatId,
              'messageId': messageId,
            });
            print('✅ Message edited: $messageId');
          }
        }
      }

      return message;
    } catch (e) {
      print('❌ Error editing message: $e');
      return null;
    }
  }

  Future<bool> deleteMessage({
    required String chatId,
    required String messageId,
  }) async {
    try {
      print('📤 Deleting message $messageId');
      final success = await _repository.deleteMessage(
        messageId: messageId,
      );

      if (success) {
        // Удаляем сообщение из кэша
        if (_messageCache.containsKey(chatId)) {
          _messageCache[chatId]!.removeWhere((m) => m.id == messageId);
          _notifyEvent('message_deleted', {
            'chatId': chatId,
            'messageId': messageId,
          });
        }

        print('✅ Message deleted: $messageId');
      }

      return success;
    } catch (e) {
      print('❌ Error deleting message: $e');
      return false;
    }
  }

  // ========== РЕАКЦИИ ==========

  Future<bool> addReaction({
    required String messageId,
    required String reaction,
  }) async {
    try {
      print('📤 Adding reaction $reaction to message $messageId');
      final success = await _repository.addReaction(
        messageId: messageId,
        reaction: reaction,
      );

      if (success) {
        _notifyEvent('reaction_added', {
          'messageId': messageId,
          'reaction': reaction,
        });
        print('✅ Reaction added');
      }

      return success;
    } catch (e) {
      print('❌ Error adding reaction: $e');
      return false;
    }
  }

  Future<bool> removeReaction({
    required String messageId,
    String? reaction,
  }) async {
    try {
      print('📤 Removing reaction from message $messageId');
      final success = await _repository.removeReaction(
        messageId: messageId,
        reaction: reaction,
      );

      if (success) {
        _notifyEvent('reaction_removed', {
          'messageId': messageId,
          'reaction': reaction ?? 'all',
        });
        print('✅ Reaction removed');
      }

      return success;
    } catch (e) {
      print('❌ Error removing reaction: $e');
      return false;
    }
  }

  // ========== УЧАСТНИКИ ==========

  Future<List<User>> getChatParticipants(String chatId) async {
    try {
      // Проверяем кэш
      final cacheKey = 'participants_$chatId';
      final cachedTime = _participantCacheTime[cacheKey];

      if (cachedTime != null &&
          DateTime.now().difference(cachedTime) < _cacheDuration &&
          _participantCache.containsKey(chatId)) {
        print('📦 Returning cached participants for chat $chatId');
        return _participantCache[chatId]!;
      }

      print('📤 Getting participants for chat $chatId');
      final participants = await _repository.getChatParticipants(
          chatId: chatId);

      // Сохраняем в кэш
      _participantCache[chatId] = participants;
      _participantCacheTime[cacheKey] = DateTime.now();

      print('✅ Got ${participants.length} participants');
      return participants;
    } catch (e) {
      print('❌ Error getting chat participants: $e');

      // Возвращаем из кэша в случае ошибки
      if (_participantCache.containsKey(chatId)) {
        print('⚠️ Returning cached participants due to error');
        return _participantCache[chatId]!;
      }

      return [];
    }
  }

  Future<bool> inviteUsers({
    required String chatId,
    required List<String> userIds,
  }) async {
    try {
      print('📤 Inviting ${userIds.length} users to chat $chatId');
      final success = await _repository.inviteUsers(
        chatId: chatId,
        userIds: userIds,
      );

      if (success) {
        // Очищаем кэш участников
        _participantCache.remove(chatId);
        _participantCacheTime.remove('participants_$chatId');

        _notifyEvent('users_invited', {
          'chatId': chatId,
          'count': userIds.length,
        });
        print('✅ Users invited successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error inviting users: $e');
      return false;
    }
  }

  Future<bool> removeUser({
    required String chatId,
    required String userId,
  }) async {
    try {
      print('📤 Removing user $userId from chat $chatId');
      final success = await _repository.removeUser(
        chatId: chatId,
        userId: userId,
      );

      if (success) {
        // Очищаем кэш участников
        _participantCache.remove(chatId);
        _participantCacheTime.remove('participants_$chatId');

        _notifyEvent('user_removed', {
          'chatId': chatId,
          'userId': userId,
        });
        print('✅ User removed successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error removing user: $e');
      return false;
    }
  }

  Future<bool> changeUserRole({
    required String chatId,
    required String userId,
    required String role,
  }) async {
    try {
      print('📤 Changing user role: $userId -> $role in chat $chatId');
      final success = await _repository.changeUserRole(
        chatId: chatId,
        userId: userId,
        role: role,
      );

      if (success) {
        // Очищаем кэш участников
        _participantCache.remove(chatId);
        _participantCacheTime.remove('participants_$chatId');

        _notifyEvent('user_role_changed', {
          'chatId': chatId,
          'userId': userId,
          'role': role,
        });
        print('✅ User role changed successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error changing user role: $e');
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
      print('📤 Banning user $userId from chat $chatId');
      final success = await _repository.banUser(
        chatId: chatId,
        userId: userId,
        reason: reason,
        durationDays: durationDays,
      );

      if (success) {
        _notifyEvent('user_banned', {
          'chatId': chatId,
          'userId': userId,
          'reason': reason,
        });
        print('✅ User banned successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error banning user: $e');
      return false;
    }
  }

  Future<bool> unbanUser({
    required String chatId,
    required String userId,
  }) async {
    try {
      print('📤 Unbanning user $userId from chat $chatId');
      final success = await _repository.unbanUser(
        chatId: chatId,
        userId: userId,
      );

      if (success) {
        _notifyEvent('user_unbanned', {
          'chatId': chatId,
          'userId': userId,
        });
        print('✅ User unbanned successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error unbanning user: $e');
      return false;
    }
  }

  Future<List<dynamic>> getBannedUsers({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📤 Getting banned users for chat $chatId');
      return await _repository.getBannedUsers(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ Error getting banned users: $e');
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
      print('📤 Muting user $userId in chat $chatId');
      final success = await _repository.muteUser(
        chatId: chatId,
        userId: userId,
        reason: reason,
        durationMinutes: durationMinutes,
      );

      if (success) {
        _notifyEvent('user_muted', {
          'chatId': chatId,
          'userId': userId,
          'reason': reason,
        });
        print('✅ User muted successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error muting user: $e');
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
      print('📤 Pinning message $messageId in chat $chatId');
      final success = await _repository.pinMessage(
        chatId: chatId,
        messageId: messageId,
        reason: reason,
      );

      if (success) {
        _notifyEvent('message_pinned', {
          'chatId': chatId,
          'messageId': messageId,
          'reason': reason,
        });
        print('✅ Message pinned successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error pinning message: $e');
      return false;
    }
  }

  Future<bool> unpinMessage({
    required String chatId,
    String? messageId,
  }) async {
    try {
      print('📤 Unpinning message in chat $chatId');
      final success = await _repository.unpinMessage(
        chatId: chatId,
        messageId: messageId,
      );

      if (success) {
        _notifyEvent('message_unpinned', {
          'chatId': chatId,
          'messageId': messageId ?? 'all',
        });
        print('✅ Message unpinned successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error unpinning message: $e');
      return false;
    }
  }

  Future<List<Message>> getPinnedMessages({
    required String chatId,
    int limit = 10,
    int offset = 0,
  }) async {
    try {
      print('📤 Getting pinned messages for chat $chatId');
      return await _repository.getPinnedMessages(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ Error getting pinned messages: $e');
      return [];
    }
  }

  // ========== JOIN/LEAVE ==========

  Future<bool> joinChat(String chatId) async {
    try {
      print('📤 Joining chat $chatId');
      final success = await _repository.joinChat(chatId);

      if (success) {
        // Очищаем кэш чата
        _chatCache.remove(chatId);
        _chatCacheTime.remove('chat_$chatId');

        _notifyEvent('user_joined', {
          'chatId': chatId,
          'userId': _authProvider?.user?.id ?? 'unknown',
        });
        print('✅ Joined chat successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error joining chat: $e');
      return false;
    }
  }

  Future<bool> leaveChat(String chatId) async {
    try {
      print('📤 Leaving chat $chatId');
      final success = await _repository.leaveChat(chatId);

      if (success) {
        // Очищаем кэш чата
        _chatCache.remove(chatId);
        _chatCacheTime.remove('chat_$chatId');
        _messageCache.remove(chatId);
        _messageCacheTime.remove('messages_$chatId');
        _participantCache.remove(chatId);
        _participantCacheTime.remove('participants_$chatId');

        _notifyEvent('user_left', {
          'chatId': chatId,
          'userId': _authProvider?.user?.id ?? 'unknown',
        });
        print('✅ Left chat successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error leaving chat: $e');
      return false;
    }
  }

  // ========== НАСТРОЙКИ ЧАТА ==========

  Future<bool> updateChatSettings({
    required String chatId,
    required Map<String, dynamic> settings,
  }) async {
    try {
      print('📤 Updating chat settings for $chatId');
      final success = await _repository.updateChatSettings(
        chatId: chatId,
        settings: settings,
      );

      if (success) {
        _notifyEvent('chat_settings_updated', {
          'chatId': chatId,
        });
        print('✅ Chat settings updated successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error updating chat settings: $e');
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
      print('📤 Cross-posting message $messageId to feed');
      final result = await _repository.crossPostToFeed(
        chatId: chatId,
        messageId: messageId,
        title: title,
        visibility: visibility,
      );

      if (result.isNotEmpty) {
        _notifyEvent('cross_post_created', {
          'chatId': chatId,
          'messageId': messageId,
        });
        print('✅ Cross-post created successfully');
      }

      return result;
    } catch (e) {
      print('❌ Error cross-posting: $e');
      return {};
    }
  }

  Future<List<dynamic>> getCrossPosts({
    String? chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📤 Getting cross-posts');
      return await _repository.getCrossPosts(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ Error getting cross posts: $e');
      return [];
    }
  }

  Future<bool> deleteCrossPost({
    required String crossPostId,
  }) async {
    try {
      print('📤 Deleting cross-post $crossPostId');
      final success = await _repository.deleteCrossPost(
        crossPostId: crossPostId,
      );

      if (success) {
        _notifyEvent('cross_post_deleted', {
          'crossPostId': crossPostId,
        });
        print('✅ Cross-post deleted successfully');
      }

      return success;
    } catch (e) {
      print('❌ Error deleting cross post: $e');
      return false;
    }
  }

  // ========== ПОИСК ==========

  Future<List<Message>> searchMessages({
    required String chatId,
    required String searchTerm,
  }) async {
    try {
      print('🔍 Searching messages in chat $chatId: "$searchTerm"');
      return await _repository.searchMessages(
        chatId: chatId,
        searchTerm: searchTerm,
      );
    } catch (e) {
      print('❌ Error searching messages: $e');
      return [];
    }
  }

  Future<List<User>> searchUsers({
    required String query,
    bool excludeSelf = true,
    String? onlyInChat,
    bool onlyContacts = false,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('🔍 Searching users: "$query"');
      return await _repository.searchUsers(
        query: query,
        excludeSelf: excludeSelf,
        onlyInChat: onlyInChat,
        onlyContacts: onlyContacts,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ Error searching users: $e');
      return [];
    }
  }

  Future<List<dynamic>> globalSearch({
    required String query,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      String searchQuery = query.trim();

      if (searchQuery.isEmpty) {
        searchQuery = 'chat';
        print('⚠️ Empty search query, using default: "$searchQuery"');
      }

      if (searchQuery.length < 2) {
        searchQuery = '${searchQuery}a';
        print('⚠️ Query too short, adjusted to: "$searchQuery"');
      }

      print('🔍 Global search: "$searchQuery"');
      final result = await _repository.globalSearch(
        query: searchQuery,
        limit: limit,
        offset: offset,
      );

      print('📊 Global search results: ${result.length} items');
      return result;
    } catch (e) {
      print('❌ Error in global search: $e');
      return [];
    }
  }

  // ========== ПУБЛИЧНЫЕ КАНАЛЫ ==========

  Future<List<Chat>> getPublicChannels({
    String? category,
    String? search,
    String sortBy = 'popular',
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('🔧 ChatService: Getting public channels');
      final channels = await _repository.getPublicChannels(
        category: category,
        search: search,
        sortBy: sortBy,
        limit: limit,
        offset: offset,
      );

      print('📥 ChatService: Received ${channels.length} channels');
      return channels;
    } catch (e) {
      print('❌ ChatService error getting public channels: $e');
      return [];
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
      print('🔧 ChatService: Getting public chats');
      final chats = await _repository.getPublicChats(
        type: type,
        category: category,
        search: search,
        sortBy: sortBy,
        limit: limit,
        offset: offset,
      );

      print('✅ ChatService: Got ${chats.length} public chats');
      return chats;
    } catch (e) {
      print('❌ ChatService error getting public chats: $e');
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
      print('📤 Creating channel: $name');
      final channel = await _repository.createChannel(
        name: name,
        description: description,
        isPublic: isPublic,
        maxMembers: maxMembers,
        category: category,
        tags: tags,
        settings: settings,
      );

      if (channel != null) {
        _chatCache[channel.id] = channel;
        _chatsController.add(_getCachedChats());
        _notifyEvent('channel_created', {
          'channelId': channel.id,
          'channelName': channel.name,
        });
        print('✅ Channel created: ${channel.id}');
      }

      return channel;
    } catch (e) {
      print('❌ Error creating channel: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> getChannelByLink(String link) async {
    try {
      print('📤 Getting channel by link: $link');
      return await _repository.getChannelByLink(link);
    } catch (e) {
      print('❌ Error getting channel by link: $e');
      return {};
    }
  }

  Future<List<dynamic>> getPopularChats({
    String type = 'channel',
    String? category,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('📤 Getting popular channels');
      return await _repository.getPopularChats(
        type: type,
        category: category,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ Error getting popular channels: $e');
      return [];
    }
  }

  Future<bool> subscribeToChannel(String chatId) async {
    try {
      print('📤 Subscribing to channel $chatId');
      return await _repository.subscribeToChannel(chatId);
    } catch (e) {
      print('❌ Error subscribing to channel: $e');
      return false;
    }
  }

  Future<bool> unsubscribeFromChannel(String chatId) async {
    try {
      print('📤 Unsubscribing from channel $chatId');
      return await _repository.unsubscribeFromChannel(chatId);
    } catch (e) {
      print('❌ Error unsubscribing from channel: $e');
      return false;
    }
  }

  // ========== УВЕДОМЛЕНИЯ ==========

  Future<Map<String, dynamic>> getUnreadCount() async {
    try {
      print('📤 Getting unread count');
      return await _repository.getUnreadCount();
    } catch (e) {
      print('❌ Error getting unread count: $e');
      return {'total_unread': 0, 'chats': []};
    }
  }

  Future<bool> markAsRead({
    required String chatId,
    String? messageId,
  }) async {
    try {
      print('📤 Marking chat $chatId as read');
      return await _repository.markAsRead(
        chatId: chatId,
        messageId: messageId,
      );
    } catch (e) {
      print('❌ Error marking as read: $e');
      return false;
    }
  }

  Future<bool> markAllRead() async {
    try {
      print('📤 Marking all chats as read');
      return await _repository.markAllRead();
    } catch (e) {
      print('❌ Error marking all as read: $e');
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
      print('📤 Updating notification settings for chat $chatId');
      return await _repository.updateNotificationSettings(
        chatId: chatId,
        notifyMessages: notifyMessages,
        notifyMentions: notifyMentions,
        notifyReactions: notifyReactions,
        muteUntil: muteUntil,
      );
    } catch (e) {
      print('❌ Error updating notification settings: $e');
      return false;
    }
  }

  // ========== СТАТИСТИКА ==========

  Future<Map<String, dynamic>> getChatStats(String chatId) async {
    try {
      return await _repository.getChatStats(chatId);
    } catch (e) {
      print('❌ Error getting chat stats: $e');
      return {};
    }
  }

  Future<Map<String, dynamic>> getUserStats() async {
    try {
      return await _repository.getUserStats();
    } catch (e) {
      print('❌ Error getting user stats: $e');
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
      return await _repository.generateChatAvatarUploadUrl(
        chatId: chatId,
        fileName: fileName,
        contentType: contentType,
      );
    } catch (e) {
      print('❌ Error generating avatar upload URL: $e');
      return {};
    }
  }

  Future<Chat?> updateChatAvatar({
    required String chatId,
    required XFile imageFile,
  }) async {
    try {
      return await _repository.updateChatAvatar(
        chatId: chatId,
        imageFile: imageFile,
      );
    } catch (e) {
      print('❌ Error updating chat avatar: $e');
      return null;
    }
  }

  Future<Chat?> updateChatAvatarViaUrl({
    required String chatId,
    required String avatarUrl,
  }) async {
    try {
      print('📤 Updating chat avatar via URL for chat $chatId');
      return await _repository.updateChatAvatarViaUrl(
        chatId: chatId,
        avatarUrl: avatarUrl,
      );
    } catch (e) {
      print('❌ Error updating chat avatar via URL: $e');
      return null;
    }
  }

  Future<Chat?> updateChannelAvatarViaUrl({
    required String channelId,
    required String avatarUrl,
  }) async {
    try {
      print('📤 Updating channel avatar via URL for channel $channelId');
      return await _repository.updateChannelAvatarViaUrl(
        channelId: channelId,
        avatarUrl: avatarUrl,
      );
    } catch (e) {
      print('❌ Error updating channel avatar via URL: $e');
      return null;
    }
  }

  Future<bool> removeChatAvatar({
    required String chatId,
  }) async {
    try {
      return await _repository.removeChatAvatar(
        chatId: chatId,
      );
    } catch (e) {
      print('❌ Error removing chat avatar: $e');
      return false;
    }
  }

  // ========== ФАЙЛЫ И МЕДИА ==========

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
      print('📤 Uploading file $fileName to chat $chatId');
      return await _repository.uploadFile(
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
    } catch (e) {
      print('❌ Error uploading file: $e');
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
      return await _repository.getMedia(
        chatId: chatId,
        fileType: fileType,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ Error getting media: $e');
      return [];
    }
  }

  Future<bool> deleteFile({
    required String chatId,
    required String fileId,
  }) async {
    try {
      print('📤 Deleting file $fileId from chat $chatId');
      return await _repository.deleteFile(
        chatId: chatId,
        fileId: fileId,
      );
    } catch (e) {
      print('❌ Error deleting file: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> getFileInfo(String fileId) async {
    try {
      return await _repository.getFileInfo(fileId);
    } catch (e) {
      print('❌ Error getting file info: $e');
      return {};
    }
  }

  // ========== МЕДИА СООБЩЕНИЙ ==========

  Future<Message?> sendPhotoMessage({
    required String chatId,
    required XFile imageFile,
    String? caption,
  }) async {
    try {
      return await _repository.sendPhotoMessage(
        chatId: chatId,
        imageFile: imageFile,
        caption: caption,
      );
    } catch (e) {
      print('❌ Error sending photo message: $e');
      return null;
    }
  }

  // ========== ЗАКЛАДКИ ==========

  Future<Map<String, dynamic>> addBookmark({
    required String messageId,
    String title = '',
    String notes = '',
  }) async {
    try {
      print('📤 Adding bookmark to message $messageId');
      return await _repository.addBookmark(
        messageId: messageId,
        title: title,
        notes: notes,
      );
    } catch (e) {
      print('❌ Error adding bookmark: $e');
      return {};
    }
  }

  Future<bool> removeBookmark(String bookmarkId) async {
    try {
      print('📤 Removing bookmark $bookmarkId');
      return await _repository.removeBookmark(bookmarkId);
    } catch (e) {
      print('❌ Error removing bookmark: $e');
      return false;
    }
  }

  Future<List<dynamic>> getBookmarks({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📤 Getting bookmarks');
      return await _repository.getBookmarks(
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ Error getting bookmarks: $e');
      return [];
    }
  }

  // ========== АКТИВНОСТЬ ==========

  Future<List<dynamic>> getActivityFeed({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📤 Getting activity feed');
      return await _repository.getActivityFeed(
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ Error getting activity feed: $e');
      return [];
    }
  }

  // ========== ОНЛАЙН СТАТУС ==========

  Future<Map<String, dynamic>> getOnlineStatus({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📤 Getting online status for chat $chatId');
      return await _repository.getOnlineStatus(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      print('❌ Error getting online status: $e');
      return {};
    }
  }

  // ========== СИНХРОНИЗАЦИЯ ==========

  Future<void> syncChatData(String chatId) async {
    try {
      print('🔄 Syncing data for chat $chatId');

      // Параллельно синхронизируем все данные чата
      await Future.wait([
        getChatInfo(chatId, forceRefresh: true),
        getMessages(chatId: chatId, refresh: true),
        getChatParticipants(chatId),
        if (_repository.getMedia != null) getMedia(chatId: chatId),
        getPinnedMessages(chatId: chatId),
      ]);

      print('✅ Chat data synced successfully');
    } catch (e) {
      print('❌ Error syncing chat data: $e');
    }
  }

  // ========== УПРАВЛЕНИЕ КЭШЕМ ==========

  void clearCache() {
    _chatCache.clear();
    _messageCache.clear();
    _participantCache.clear();
    _chatCacheTime.clear();
    _messageCacheTime.clear();
    _participantCacheTime.clear();
    _messagePage.clear();
    _hasMoreMessages.clear();
    _typingStatus.clear();

    // Очищаем таймеры
    for (final timer in _typingTimers.values) {
      timer.cancel();
    }
    _typingTimers.clear();

    print('🗑️ ChatService cache cleared');
  }

  void clearChatCache(String chatId) {
    _chatCache.remove(chatId);
    _messageCache.remove(chatId);
    _participantCache.remove(chatId);
    _chatCacheTime.remove('chat_$chatId');
    _messageCacheTime.remove('messages_$chatId');
    _participantCacheTime.remove('participants_$chatId');
    _messagePage.remove(chatId);
    _hasMoreMessages.remove(chatId);
    _typingStatus.remove(chatId);

    // Очищаем таймеры для этого чата
    final userId = _authProvider?.user?.id;
    if (userId != null) {
      final timerKey = '$chatId-$userId';
      if (_typingTimers.containsKey(timerKey)) {
        _typingTimers[timerKey]!.cancel();
        _typingTimers.remove(timerKey);
      }
    }

    print('🗑️ Cache cleared for chat $chatId');
  }

  // ========== DEBUG ==========

  void printDebugInfo() {
    print('🔍 ChatService Debug Info:');
    print('🔍 Chat cache size: ${_chatCache.length}');
    print('🔍 Message cache size: ${_messageCache.length}');
    print('🔍 Participant cache size: ${_participantCache.length}');
    print('🔍 Active chat pages: ${_messagePage.length}');
    print('🔍 Typing statuses: ${_typingStatus.length}');

    for (final entry in _messageCache.entries) {
      print('🔍 Chat ${entry.key}: ${entry.value.length} messages');
    }
  }

  // ========== ДОПОЛНИТЕЛЬНЫЕ МЕТОДЫ ==========

  Future<List<Chat>> searchChats({
    required String query,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('🔍 Searching chats: "$query"');
      final chats = await _repository.searchChats(
        query: query,
        limit: limit,
        offset: offset,
      );

      // Обновляем кэш
      for (final chat in chats) {
        _chatCache[chat.id] = chat;
      }

      return chats;
    } catch (e) {
      print('❌ Error searching chats: $e');
      return [];
    }
  }

  Future<Chat?> createPrivateChatWithUser(User user) async {
    try {
      final chat = await _repository.createPrivateChatWithUser(user);
      if (chat != null) {
        _chatCache[chat.id] = chat;
        _chatsController.add(_getCachedChats());
        _notifyEvent('private_chat_created', {
          'chatId': chat.id,
          'userId': user.id,
        });
      }
      return chat;
    } catch (e) {
      print('❌ Error creating private chat: $e');
      return null;
    }
  }

  Future<String?> getChatDisplayAvatar(Chat chat) async {
    return await _repository.getChatDisplayAvatar(chat);
  }

  Future<String> getChatDisplayName(Chat chat) async {
    return await _repository.getChatDisplayName(chat);
  }

  Future<bool> isChannelMember(String chatId) async {
    return await _repository.isChannelMember(chatId);
  }

  Future<bool> isChannelAdmin(String chatId) async {
    return await _repository.isChannelAdmin(chatId);
  }

  Future<int> getChannelSubscribersCount(String chatId) async {
    return await _repository.getChannelSubscribersCount(chatId);
  }

  // ========== DISPOSE ==========

  void dispose() {
    _repository.dispose();
    _chatsController.close();
    _newMessagesController.close();
    _chatUpdatesController.close();
    _chatEventsController.close();

    // Очищаем таймеры
    for (final timer in _typingTimers.values) {
      timer.cancel();
    }
    _typingTimers.clear();

    print('🔌 ChatService disposed');
  }
}