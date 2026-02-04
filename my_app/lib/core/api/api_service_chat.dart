// lib/core/api/api_service_chat.dart - ПОЛНЫЙ ОБНОВЛЕННЫЙ ФАЙЛ С ВСЕМИ ФУНКЦИЯМИ
import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import '../models/api_response.dart';

class ChatApi {
  static const String baseUrl =
      'https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net';
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  static String? _authToken;
  static bool _isInitialized = false;

  // Инициализация
  static void _initialize() {
    if (_isInitialized) return;

    print('🔧 Initializing ChatApi...');

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers['Content-Type'] = 'application/json';
          options.headers['Accept'] = 'application/json';

          if (_authToken != null && _authToken!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_authToken';
          }

          // Логирование запросов только в дебаг режиме
          assert(() {
            print('📤 ${options.method} ${options.baseUrl}${options.path}');
            if (options.data != null) {
              print('📦 Body: ${options.data}');
            }
            return true;
          }());

          handler.next(options);
        },
        onResponse: (response, handler) {
          assert(() {
            print(
              '✅ Response ${response.statusCode}: ${response.requestOptions.path}',
            );
            return true;
          }());
          handler.next(response);
        },
        onError: (error, handler) {
          print('❌ API Error: ${error.type} - ${error.message}');
          if (error.response != null) {
            print('❌ Response status: ${error.response!.statusCode}');
            print('❌ Response data: ${error.response!.data}');
          }
          handler.next(error);
        },
      ),
    );

    _isInitialized = true;
    print('✅ ChatApi initialized successfully');
  }

  // Установить токен
  static void setAuthToken(String token) {
    _authToken = token;

    if (!_isInitialized) {
      _initialize();
    }

    print('🔑 Token set in ChatApi');
  }

  // Получить токен
  static String? getAuthToken() => _authToken;

  // ========== НОВЫЕ ФУНКЦИИ ДЛЯ ПРИВАТНЫХ ЧАТОВ И СТАТУСОВ ==========

  // 1. Создать приватный чат (улучшенная версия)
  static Future<ApiResponse<Map<String, dynamic>>> createPrivateChatRaw({
    required String otherUserId,
  }) async {
    try {
      _initialize();

      final body = {'other_user_id': otherUserId};

      print('📤 POST /chats/private');
      print('📦 Request body: $body');

      final response = await _dio.post('/chats/private', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in createPrivateChatRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 2. Получить информацию о собеседнике в приватном чате
  static Future<ApiResponse<Map<String, dynamic>>> getConversationPartnerRaw({
    required String chatId,
  }) async {
    try {
      _initialize();

      print('📤 GET /chats/$chatId/partner');
      final response = await _dio.get('/chats/$chatId/partner');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in getConversationPartnerRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 3. Получить статус сообщения (кто прочитал, когда)
  static Future<ApiResponse<Map<String, dynamic>>> getMessageStatusRaw({
    required String messageId,
  }) async {
    try {
      _initialize();

      print('📤 GET /messages/$messageId/status');
      final response = await _dio.get('/messages/$messageId/status');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in getMessageStatusRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 4. Обновить статус "печатает..."
  static Future<ApiResponse<Map<String, dynamic>>> updateTypingStatusRaw({
    required String chatId,
    required bool isTyping,
  }) async {
    try {
      _initialize();

      final body = {'is_typing': isTyping};

      print('📤 POST /chats/$chatId/typing');
      print('📦 Request body: $body');

      final response = await _dio.post('/chats/$chatId/typing', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in updateTypingStatusRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 5. Получить статусы "печатает..." для чата
  static Future<ApiResponse<Map<String, dynamic>>> getTypingStatusRaw({
    required String chatId,
  }) async {
    try {
      _initialize();

      print('📤 GET /chats/$chatId/typing');
      final response = await _dio.get('/chats/$chatId/typing');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in getTypingStatusRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 6. Отметить сообщения как прочитанные (новая улучшенная версия)
  static Future<ApiResponse<Map<String, dynamic>>> markMessagesAsReadRaw({
    required String chatId,
    List<String>? messageIds,
    bool markAll = false,
  }) async {
    try {
      _initialize();

      final body = {
        if (messageIds != null && messageIds.isNotEmpty)
          'message_ids': messageIds,
        'mark_all': markAll,
      };

      print('📤 POST /chats/$chatId/read');
      print('📦 Request body: $body');

      final response = await _dio.post('/chats/$chatId/read', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in markMessagesAsReadRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 7. Получить последнее сообщение в чате
  static Future<ApiResponse<Map<String, dynamic>>> getLastMessageRaw({
    required String chatId,
  }) async {
    try {
      _initialize();

      print('📤 GET /chats/$chatId/messages?limit=1');
      final response = await _dio.get('/chats/$chatId/messages?limit=1');

      final parsedResponse = _parseRawResponse<List<dynamic>>(response);

      if (parsedResponse.success &&
          parsedResponse.data != null &&
          parsedResponse.data!.isNotEmpty) {
        return ApiResponse<Map<String, dynamic>>(
          data: parsedResponse.data![0] as Map<String, dynamic>,
          error: null,
          statusCode: parsedResponse.statusCode,
          success: true,
        );
      } else {
        return ApiResponse<Map<String, dynamic>>(
          data: null,
          error: 'No messages found',
          statusCode: parsedResponse.statusCode,
          success: false,
        );
      }
    } catch (e) {
      print('❌ Error in getLastMessageRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 8. Получить статистику непрочитанных сообщений по чатам
  static Future<ApiResponse<Map<String, dynamic>>> getUnreadStatsRaw() async {
    try {
      _initialize();

      print('📤 GET /chats');
      final response = await _dio.get('/chats');

      final parsedResponse = _parseRawResponse<Map<String, dynamic>>(response);

      if (parsedResponse.success && parsedResponse.data != null) {
        // Извлекаем статистику из ответа
        final chatsList = parsedResponse.data!['chats'] as List<dynamic>?;
        final stats = parsedResponse.data!['stats'] as Map<String, dynamic>?;

        if (stats != null) {
          return ApiResponse<Map<String, dynamic>>(
            data: stats,
            error: null,
            statusCode: parsedResponse.statusCode,
            success: true,
          );
        }
      }

      return ApiResponse<Map<String, dynamic>>(
        data: {
          'total_unread': 0,
          'private_unread': 0,
          'group_unread': 0,
          'channel_unread': 0,
          'chats_with_unread': 0,
        },
        error: 'No stats found',
        statusCode: parsedResponse.statusCode,
        success: false,
      );
    } catch (e) {
      print('❌ Error in getUnreadStatsRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 9. Проверить, есть ли непрочитанные сообщения в чате
  static Future<ApiResponse<bool>> hasUnreadMessagesRaw({
    required String chatId,
  }) async {
    try {
      _initialize();

      print('📤 GET /chats/$chatId');
      final response = await _dio.get('/chats/$chatId');

      final parsedResponse = _parseRawResponse<Map<String, dynamic>>(response);

      if (parsedResponse.success && parsedResponse.data != null) {
        final unreadCount = parsedResponse.data!['unread_count'] as int? ?? 0;
        final hasUnread = parsedResponse.data!['has_unread'] as bool? ?? false;

        return ApiResponse<bool>(
          data: unreadCount > 0 || hasUnread,
          error: null,
          statusCode: parsedResponse.statusCode,
          success: true,
        );
      }

      return ApiResponse<bool>(
        data: false,
        error: 'Could not check unread status',
        statusCode: parsedResponse.statusCode,
        success: false,
      );
    } catch (e) {
      print('❌ Error in hasUnreadMessagesRaw: $e');
      return ApiResponse<bool>(
        data: false,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 10. Получить все непрочитанные сообщения в чате
  static Future<ApiResponse<List<dynamic>>> getUnreadMessagesRaw({
    required String chatId,
    int limit = 50,
  }) async {
    try {
      _initialize();

      // Сначала получаем информацию о чате
      final chatInfoResponse = await _dio.get('/chats/$chatId');
      final chatInfo = _parseRawResponse<Map<String, dynamic>>(
        chatInfoResponse,
      );

      if (!chatInfo.success || chatInfo.data == null) {
        return ApiResponse<List<dynamic>>(
          data: [],
          error: 'Failed to get chat info',
          statusCode: chatInfo.statusCode,
          success: false,
        );
      }

      final lastReadAt = chatInfo.data!['last_read_at'] as String?;

      if (lastReadAt == null) {
        // Если нет времени последнего прочтения, получаем все сообщения
        return await getMessagesRaw(chatId: chatId, limit: limit);
      }

      // Получаем сообщения после lastReadAt
      final params = {'limit': limit, 'last_message_time': lastReadAt};

      print('📤 GET /chats/$chatId/messages (after $lastReadAt)');
      final response = await _dio.get(
        '/chats/$chatId/messages',
        queryParameters: params,
      );

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getUnreadMessagesRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: [],
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 11. Отметить одно сообщение как прочитанное
  static Future<ApiResponse<Map<String, dynamic>>> markMessageAsReadRaw({
    required String chatId,
    required String messageId,
  }) async {
    try {
      return await markMessagesAsReadRaw(
        chatId: chatId,
        messageIds: [messageId],
        markAll: false,
      );
    } catch (e) {
      print('❌ Error in markMessageAsReadRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 12. Получить время последнего прочтения в чате
  static Future<ApiResponse<DateTime?>> getLastReadTimeRaw({
    required String chatId,
  }) async {
    try {
      _initialize();

      print('📤 GET /chats/$chatId');
      final response = await _dio.get('/chats/$chatId');

      final parsedResponse = _parseRawResponse<Map<String, dynamic>>(response);

      if (parsedResponse.success && parsedResponse.data != null) {
        final lastReadAtStr = parsedResponse.data!['last_read_at'] as String?;

        if (lastReadAtStr != null && lastReadAtStr.isNotEmpty) {
          try {
            final lastReadAt = DateTime.parse(lastReadAtStr);
            return ApiResponse<DateTime?>(
              data: lastReadAt,
              error: null,
              statusCode: parsedResponse.statusCode,
              success: true,
            );
          } catch (e) {
            print('❌ Error parsing datetime: $e');
          }
        }
      }

      return ApiResponse<DateTime?>(
        data: null,
        error: 'No last read time found',
        statusCode: parsedResponse.statusCode,
        success: false,
      );
    } catch (e) {
      print('❌ Error in getLastReadTimeRaw: $e');
      return ApiResponse<DateTime?>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 13. Получить сводку статусов всех сообщений в чате
  static Future<ApiResponse<Map<String, dynamic>>>
  getChatMessageStatusSummaryRaw({required String chatId}) async {
    try {
      _initialize();

      print('📤 GET /chats/$chatId/messages?limit=100');
      final response = await _dio.get('/chats/$chatId/messages?limit=100');

      final parsedResponse = _parseRawResponse<List<dynamic>>(response);

      if (parsedResponse.success && parsedResponse.data != null) {
        final messages = parsedResponse.data!;

        int totalMessages = 0;
        int readMessages = 0;
        int unreadMessages = 0;
        int myMessages = 0;
        int otherMessages = 0;
        DateTime? lastMessageTime;
        DateTime? lastReadMessageTime;

        for (final message in messages) {
          if (message is Map<String, dynamic>) {
            totalMessages++;

            final isMine = message['is_mine'] as bool? ?? false;
            final status = message['status'] as String? ?? 'sent';
            final createdAt = message['created_at'] as String?;
            final readAt = message['read_at'] as String?;

            if (isMine) {
              myMessages++;
            } else {
              otherMessages++;
            }

            if (status == 'read') {
              readMessages++;
              if (readAt != null) {
                try {
                  final readTime = DateTime.parse(readAt);
                  if (lastReadMessageTime == null ||
                      readTime.isAfter(lastReadMessageTime!)) {
                    lastReadMessageTime = readTime;
                  }
                } catch (e) {
                  print('❌ Error parsing read_at: $e');
                }
              }
            } else {
              unreadMessages++;
            }

            if (createdAt != null) {
              try {
                final messageTime = DateTime.parse(createdAt);
                if (lastMessageTime == null ||
                    messageTime.isAfter(lastMessageTime!)) {
                  lastMessageTime = messageTime;
                }
              } catch (e) {
                print('❌ Error parsing created_at: $e');
              }
            }
          }
        }

        final summary = {
          'total_messages': totalMessages,
          'read_messages': readMessages,
          'unread_messages': unreadMessages,
          'my_messages': myMessages,
          'other_messages': otherMessages,
          'read_percentage': totalMessages > 0
              ? (readMessages / totalMessages * 100).round()
              : 0,
          'last_message_time': lastMessageTime?.toIso8601String(),
          'last_read_message_time': lastReadMessageTime?.toIso8601String(),
        };

        return ApiResponse<Map<String, dynamic>>(
          data: summary,
          error: null,
          statusCode: parsedResponse.statusCode,
          success: true,
        );
      }

      return ApiResponse<Map<String, dynamic>>(
        data: {
          'total_messages': 0,
          'read_messages': 0,
          'unread_messages': 0,
          'my_messages': 0,
          'other_messages': 0,
          'read_percentage': 0,
          'last_message_time': null,
          'last_read_message_time': null,
        },
        error: 'No messages found',
        statusCode: parsedResponse.statusCode,
        success: false,
      );
    } catch (e) {
      print('❌ Error in getChatMessageStatusSummaryRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 14. Отметить все чаты как прочитанные
  static Future<ApiResponse<Map<String, dynamic>>>
  markAllChatsAsReadRaw() async {
    try {
      _initialize();

      print('📤 POST /notifications/mark-all-read');
      final response = await _dio.post('/notifications/mark-all-read');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in markAllChatsAsReadRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 15. Получить детальную информацию о непрочитанных
  static Future<ApiResponse<List<Map<String, dynamic>>>>
  getDetailedUnreadInfoRaw() async {
    try {
      _initialize();

      print('📤 GET /chats');
      final response = await _dio.get('/chats');

      final parsedResponse = _parseRawResponse<Map<String, dynamic>>(response);

      if (parsedResponse.success && parsedResponse.data != null) {
        final chatsList = parsedResponse.data!['chats'] as List<dynamic>?;
        final unreadChats = <Map<String, dynamic>>[];

        if (chatsList != null) {
          for (final chat in chatsList) {
            if (chat is Map<String, dynamic>) {
              final unreadCount = chat['unread_count'] as int? ?? 0;
              final hasUnread = chat['has_unread'] as bool? ?? false;

              if (unreadCount > 0 || hasUnread) {
                unreadChats.add({
                  'chat_id': chat['id'],
                  'chat_name': chat['name'],
                  'chat_type': chat['type'],
                  'unread_count': unreadCount,
                  'last_message': chat['last_message'],
                  'last_message_time': chat['last_message_at'],
                  'last_read_time': chat['last_read_at'],
                });
              }
            }
          }
        }

        return ApiResponse<List<Map<String, dynamic>>>(
          data: unreadChats,
          error: null,
          statusCode: parsedResponse.statusCode,
          success: true,
        );
      }

      return ApiResponse<List<Map<String, dynamic>>>(
        data: [],
        error: 'No chats found',
        statusCode: parsedResponse.statusCode,
        success: false,
      );
    } catch (e) {
      print('❌ Error in getDetailedUnreadInfoRaw: $e');
      return ApiResponse<List<Map<String, dynamic>>>(
        data: [],
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // ========== СУЩЕСТВУЮЩИЕ ФУНКЦИИ (ОСТАВЛЕНЫ БЕЗ ИЗМЕНЕНИЙ) ==========

  // 16. Получить список чатов пользователя
  static Future<ApiResponse<List<dynamic>>> getChatsRaw({
    String type = 'all',
    String? category,
    String? search,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {
        'type': type,
        if (category != null && category.isNotEmpty) 'category': category,
        if (search != null && search.isNotEmpty) 'search': search,
        'limit': limit,
        'offset': offset,
      };

      print('📤 GET /chats');
      final response = await _dio.get('/chats', queryParameters: params);

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getChatsRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 17. Создать чат (общая версия)
  static Future<ApiResponse<Map<String, dynamic>>> createChatRaw({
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
      _initialize();

      final body = {
        'type': type,
        if (name != null && name.isNotEmpty) 'name': name,
        if (description != null && description.isNotEmpty)
          'description': description,
        if (otherUserId != null && otherUserId.isNotEmpty)
          'other_user_id': otherUserId,
        'is_public': isPublic,
        'max_members': maxMembers,
        if (category != null && category.isNotEmpty) 'category': category,
        if (tags != null && tags.isNotEmpty) 'tags': tags,
        if (participants != null && participants.isNotEmpty)
          'participants': participants,
      };

      print('📤 POST /chats');
      print('📦 Request body: $body');

      final response = await _dio.post('/chats', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in createChatRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 18. Получить информацию о чате
  static Future<ApiResponse<Map<String, dynamic>>> getChatInfoRaw(
    String chatId,
  ) async {
    try {
      _initialize();

      print('📤 GET /chats/$chatId');
      final response = await _dio.get('/chats/$chatId');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in getChatInfoRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: {},
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 19. Получить сообщения чата
  static Future<ApiResponse<List<dynamic>>> getMessagesRaw({
    required String chatId,
    int limit = 50,
    int offset = 0,
    String? lastMessageTime,
  }) async {
    try {
      _initialize();

      final params = {
        'limit': limit,
        'offset': offset,
        if (lastMessageTime != null && lastMessageTime.isNotEmpty)
          'last_message_time': lastMessageTime,
      };

      print('📤 GET /chats/$chatId/messages');
      final response = await _dio.get(
        '/chats/$chatId/messages',
        queryParameters: params,
      );

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getMessagesRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 20. Отправить сообщение
  static Future<ApiResponse<Map<String, dynamic>>> sendMessageRaw({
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
      _initialize();

      final body = {
        'content': content,
        'message_type': messageType,
        if (fileUrl != null && fileUrl.isNotEmpty) 'file_url': fileUrl,
        if (fileName != null && fileName.isNotEmpty) 'file_name': fileName,
        if (fileSize != null) 'file_size': fileSize,
        if (fileMimeType != null && fileMimeType.isNotEmpty)
          'file_mime_type': fileMimeType,
        if (thumbnailUrl != null && thumbnailUrl.isNotEmpty)
          'thumbnail_url': thumbnailUrl,
        if (imageWidth != null) 'image_width': imageWidth,
        if (imageHeight != null) 'image_height': imageHeight,
        if (replyTo != null && replyTo.isNotEmpty) 'reply_to': replyTo,
      };

      print('📤 POST /chats/$chatId/messages');
      print('📦 Request body: $body');

      final response = await _dio.post('/chats/$chatId/messages', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in sendMessageRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 21. Редактировать сообщение
  static Future<ApiResponse<Map<String, dynamic>>> editMessageRaw({
    required String messageId,
    required String content,
  }) async {
    try {
      _initialize();

      final body = {'content': content};

      print('📤 PUT /messages/$messageId/edit');
      final response = await _dio.put('/messages/$messageId/edit', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in editMessageRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 22. Удалить сообщение
  static Future<ApiResponse<Map<String, dynamic>>> deleteMessageRaw({
    required String messageId,
  }) async {
    try {
      _initialize();

      print('📤 DELETE /messages/$messageId/delete');
      final response = await _dio.delete('/messages/$messageId/delete');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in deleteMessageRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 23. Добавить реакцию
  static Future<ApiResponse<Map<String, dynamic>>> addReactionRaw({
    required String messageId,
    required String reaction,
  }) async {
    try {
      _initialize();

      final body = {'reaction': reaction};

      print('📤 POST /messages/$messageId/react');
      final response = await _dio.post(
        '/messages/$messageId/react',
        data: body,
      );

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in addReactionRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 24. Удалить реакцию
  static Future<ApiResponse<Map<String, dynamic>>> removeReactionRaw({
    required String messageId,
    String? reaction,
  }) async {
    try {
      _initialize();

      final body = {
        if (reaction != null && reaction.isNotEmpty) 'reaction': reaction,
      };

      print('📤 POST /messages/$messageId/unreact');
      final response = await _dio.post(
        '/messages/$messageId/unreact',
        data: body,
      );

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in removeReactionRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 25. Участники чата
  static Future<ApiResponse<List<dynamic>>> getParticipantsRaw({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {'limit': limit, 'offset': offset};

      print('📤 GET /chats/$chatId/participants');
      final response = await _dio.get(
        '/chats/$chatId/participants',
        queryParameters: params,
      );

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getParticipantsRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 26. Пригласить пользователей
  static Future<ApiResponse<Map<String, dynamic>>> inviteUsersRaw({
    required String chatId,
    required List<String> userIds,
  }) async {
    try {
      _initialize();

      final body = {'user_ids': userIds};

      print('📤 POST /chats/$chatId/invite');
      final response = await _dio.post('/chats/$chatId/invite', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in inviteUsersRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 27. Удалить участника
  static Future<ApiResponse<Map<String, dynamic>>> removeUserRaw({
    required String chatId,
    required String userId,
  }) async {
    try {
      _initialize();

      final body = {'user_id': userId};

      print('📤 POST /chats/$chatId/remove');
      final response = await _dio.post('/chats/$chatId/remove', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in removeUserRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 28. Изменить роль участника
  static Future<ApiResponse<Map<String, dynamic>>> changeUserRoleRaw({
    required String chatId,
    required String userId,
    required String role,
  }) async {
    try {
      _initialize();

      final body = {'user_id': userId, 'role': role};

      print('📤 PUT /chats/$chatId/role');
      final response = await _dio.put('/chats/$chatId/role', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in changeUserRoleRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 29. Забанить пользователя
  static Future<ApiResponse<Map<String, dynamic>>> banUserRaw({
    required String chatId,
    required String userId,
    String reason = '',
    int durationDays = 0,
  }) async {
    try {
      _initialize();

      final body = {
        'user_id': userId,
        'reason': reason,
        'duration_days': durationDays,
      };

      print('📤 POST /chats/$chatId/ban');
      final response = await _dio.post('/chats/$chatId/ban', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in banUserRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 30. Разбанить пользователя
  static Future<ApiResponse<Map<String, dynamic>>> unbanUserRaw({
    required String chatId,
    required String userId,
  }) async {
    try {
      _initialize();

      final body = {'user_id': userId};

      print('📤 POST /chats/$chatId/unban');
      final response = await _dio.post('/chats/$chatId/unban', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in unbanUserRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 31. Получить список забаненных
  static Future<ApiResponse<List<dynamic>>> getBannedUsersRaw({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {'limit': limit, 'offset': offset};

      print('📤 GET /chats/$chatId/banned');
      final response = await _dio.get(
        '/chats/$chatId/banned',
        queryParameters: params,
      );

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getBannedUsersRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 32. Замьютить пользователя
  static Future<ApiResponse<Map<String, dynamic>>> muteUserRaw({
    required String chatId,
    required String userId,
    String reason = '',
    int durationMinutes = 60,
  }) async {
    try {
      _initialize();

      final body = {
        'user_id': userId,
        'reason': reason,
        'duration_minutes': durationMinutes,
      };

      print('📤 POST /chats/$chatId/mute');
      final response = await _dio.post('/chats/$chatId/mute', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in muteUserRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 33. Загрузить файл (метаданные)
  static Future<ApiResponse<Map<String, dynamic>>> uploadFileRaw({
    required String chatId,
    required String fileName,
    required String fileType,
    required String fileUrl,
    int fileSize = 0,
    String? mimeType,
    String? thumbnailUrl,
    int? duration,
    int? width,
    int? height,
    String? description,
  }) async {
    try {
      _initialize();

      final body = {
        'file_name': fileName,
        'file_type': fileType,
        'file_url': fileUrl,
        'file_size': fileSize,
        if (mimeType != null && mimeType.isNotEmpty) 'mime_type': mimeType,
        if (thumbnailUrl != null && thumbnailUrl.isNotEmpty)
          'thumbnail_url': thumbnailUrl,
        if (duration != null) 'duration': duration,
        if (width != null) 'width': width,
        if (height != null) 'height': height,
        if (description != null && description.isNotEmpty)
          'description': description,
      };

      print('📤 POST /chats/$chatId/upload');
      final response = await _dio.post('/chats/$chatId/upload', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in uploadFileRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 34. Получить медиа чата
  static Future<ApiResponse<List<dynamic>>> getMediaRaw({
    required String chatId,
    String fileType = 'all',
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {'type': fileType, 'limit': limit, 'offset': offset};

      print('📤 GET /chats/$chatId/media');
      final response = await _dio.get(
        '/chats/$chatId/media',
        queryParameters: params,
      );

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getMediaRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 35. Удалить файл
  static Future<ApiResponse<Map<String, dynamic>>> deleteFileRaw({
    required String chatId,
    required String fileId,
  }) async {
    try {
      _initialize();

      final body = {'file_id': fileId};

      print('📤 DELETE /chats/$chatId/file');
      final response = await _dio.delete('/chats/$chatId/file', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in deleteFileRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 36. Получить информацию о файле
  static Future<ApiResponse<Map<String, dynamic>>> getFileInfoRaw(
    String fileId,
  ) async {
    try {
      _initialize();

      print('📤 GET /files/$fileId');
      final response = await _dio.get('/files/$fileId');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in getFileInfoRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 37. Генерация URL для загрузки фото в сообщение
  static Future<ApiResponse<Map<String, dynamic>>>
  generateMessagePhotoUploadUrlRaw({
    required String chatId,
    required String fileName,
    String contentType = 'image/jpeg',
  }) async {
    try {
      _initialize();

      final body = {'file_name': fileName, 'content_type': contentType};

      print('📤 POST /chats/$chatId/photos/upload-url');
      final response = await _dio.post(
        '/chats/$chatId/photos/upload-url',
        data: body,
      );

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in generateMessagePhotoUploadUrlRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 38. Генерация URL для загрузки аватарки чата/канала
  static Future<ApiResponse<Map<String, dynamic>>>
  generateChatAvatarUploadUrlRaw({
    required String chatId,
    required String fileName,
    String contentType = 'image/jpeg',
  }) async {
    try {
      _initialize();

      final body = {'file_name': fileName, 'content_type': contentType};

      print('📤 POST /chats/$chatId/avatar/upload');
      final response = await _dio.post(
        '/chats/$chatId/avatar/upload',
        data: body,
      );

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in generateChatAvatarUploadUrlRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 39. Обновить аватарку чата через URL
  static Future<ApiResponse<Map<String, dynamic>>> updateChatAvatarViaUrlRaw({
    required String chatId,
    required String avatarUrl,
  }) async {
    try {
      _initialize();

      final body = {'avatar_url': avatarUrl};

      print('📤 PUT /chats/$chatId/avatar');
      print('📦 Request body: $body');

      final response = await _dio.put('/chats/$chatId/avatar', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in updateChatAvatarViaUrlRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Failed to update chat avatar: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 40. Обновить аватарку канала через URL
  static Future<ApiResponse<Map<String, dynamic>>>
  updateChannelAvatarViaUrlRaw({
    required String channelId,
    required String avatarUrl,
  }) async {
    try {
      // Используем тот же метод, что и для чатов
      return await updateChatAvatarViaUrlRaw(
        chatId: channelId,
        avatarUrl: avatarUrl,
      );
    } catch (e) {
      print('❌ Error in updateChannelAvatarViaUrlRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Failed to update channel avatar via URL: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 41. Загрузить фото в сообщение
  static Future<ApiResponse<Map<String, dynamic>>> uploadMessagePhotoRaw({
    required String chatId,
    required XFile imageFile,
    String? caption,
  }) async {
    try {
      _initialize();

      // Сначала получаем presigned URL
      final urlResponse = await generateMessagePhotoUploadUrlRaw(
        chatId: chatId,
        fileName: path.basename(imageFile.path),
      );

      if (!urlResponse.success || urlResponse.data == null) {
        throw Exception('Failed to get upload URL');
      }

      final uploadData = urlResponse.data!;
      final uploadUrl = uploadData['upload_url'] as String;
      final publicUrl = uploadData['public_url'] as String;

      print('📤 Uploading to: $uploadUrl');

      // Читаем файл
      final bytes = await imageFile.readAsBytes();

      // Загружаем на S3 напрямую
      final uploadResponse = await Dio().put(
        uploadUrl,
        data: bytes,
        options: Options(
          headers: {
            'Content-Type': uploadData['content_type'] ?? 'image/jpeg',
            'Content-Length': bytes.length.toString(),
          },
        ),
      );

      if (uploadResponse.statusCode != 200) {
        throw Exception('Upload failed: ${uploadResponse.statusCode}');
      }

      print('✅ Photo uploaded successfully: $publicUrl');

      // Отправляем сообщение с фото
      return await sendMessageRaw(
        chatId: chatId,
        content: caption ?? '',
        messageType: 'image',
        fileUrl: publicUrl,
        fileName: path.basename(imageFile.path),
        fileSize: bytes.length,
      );
    } catch (e) {
      print('❌ Error in uploadMessagePhotoRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Failed to upload photo: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 42. Обновить аватарку чата/канала (полный процесс)
  static Future<ApiResponse<Map<String, dynamic>>> updateChatAvatarRaw({
    required String chatId,
    required XFile imageFile,
  }) async {
    try {
      _initialize();

      // Получаем presigned URL для загрузки аватарки
      final urlResponse = await generateChatAvatarUploadUrlRaw(
        chatId: chatId,
        fileName: path.basename(imageFile.path),
      );

      if (!urlResponse.success || urlResponse.data == null) {
        throw Exception('Failed to get upload URL for avatar');
      }

      final uploadData = urlResponse.data!;
      final uploadUrl = uploadData['upload_url'] as String;
      final publicUrl = uploadData['public_url'] as String;

      print('📤 Uploading avatar to: $uploadUrl');

      // Читаем и загружаем файл
      final bytes = await imageFile.readAsBytes();

      final uploadResponse = await Dio().put(
        uploadUrl,
        data: bytes,
        options: Options(
          headers: {
            'Content-Type': uploadData['content_type'] ?? 'image/jpeg',
            'Content-Length': bytes.length.toString(),
          },
        ),
      );

      if (uploadResponse.statusCode != 200) {
        throw Exception('Upload failed: ${uploadResponse.statusCode}');
      }

      print('✅ Avatar uploaded successfully: $publicUrl');

      // Используем метод для обновления аватарки через URL
      return await updateChatAvatarViaUrlRaw(
        chatId: chatId,
        avatarUrl: publicUrl,
      );
    } catch (e) {
      print('❌ Error in updateChatAvatarRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Failed to update chat avatar: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 43. Удалить аватарку чата
  static Future<ApiResponse<Map<String, dynamic>>> removeChatAvatarRaw({
    required String chatId,
  }) async {
    try {
      _initialize();

      print('📤 DELETE /chats/$chatId/avatar');
      final response = await _dio.delete('/chats/$chatId/avatar');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in removeChatAvatarRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 44. Отправить сообщение с фото
  static Future<ApiResponse<Map<String, dynamic>>> sendPhotoMessageRaw({
    required String chatId,
    required XFile imageFile,
    String? caption,
  }) async {
    try {
      return await uploadMessagePhotoRaw(
        chatId: chatId,
        imageFile: imageFile,
        caption: caption,
      );
    } catch (e) {
      print('❌ Error in sendPhotoMessageRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Failed to send photo: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 45. Поиск по сообщениям
  static Future<ApiResponse<List<dynamic>>> searchMessagesRaw({
    required String chatId,
    required String searchTerm,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final body = {
        'search_term': searchTerm,
        'limit': limit,
        'offset': offset,
      };

      print('📤 POST /chats/$chatId/messages/search');
      final response = await _dio.post(
        '/chats/$chatId/messages/search',
        data: body,
      );

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in searchMessagesRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 46. Сообщения по дате
  static Future<ApiResponse<List<dynamic>>> getMessagesByDateRaw({
    required String chatId,
    required String date,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {'date': date, 'limit': limit, 'offset': offset};

      print('📤 GET /chats/$chatId/messages/by-date');
      final response = await _dio.get(
        '/chats/$chatId/messages/by-date',
        queryParameters: params,
      );

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getMessagesByDateRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 47. Сообщения по типу
  static Future<ApiResponse<List<dynamic>>> getMessagesByTypeRaw({
    required String chatId,
    required String type,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {'type': type, 'limit': limit, 'offset': offset};

      print('📤 GET /chats/$chatId/messages/by-type');
      final response = await _dio.get(
        '/chats/$chatId/messages/by-type',
        queryParameters: params,
      );

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getMessagesByTypeRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 48. Глобальный поиск
  static Future<ApiResponse<List<dynamic>>> globalSearchRaw({
    required String query,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {'q': query, 'limit': limit, 'offset': offset};

      print('📤 GET /search/global');
      final response = await _dio.get(
        '/search/global',
        queryParameters: params,
      );

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in globalSearchRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 49. Поиск пользователей
  static Future<ApiResponse<List<dynamic>>> searchUsersRaw({
    required String query,
    int limit = 20,
    int offset = 0,
    bool excludeSelf = false,
    String? onlyInChat,
    bool onlyContacts = false,
  }) async {
    try {
      _initialize();

      final params = {
        'q': query,
        'limit': limit.toString(),
        'offset': offset.toString(),
        'exclude_self': excludeSelf.toString(),
        if (onlyInChat != null && onlyInChat.isNotEmpty) 'chat_id': onlyInChat,
        'only_contacts': onlyContacts.toString(),
      };

      print('📤 GET /search/users?q=$query');

      final response = await _dio.get(
        '/search/users',
        queryParameters: params,
        options: Options(headers: {'Authorization': 'Bearer ${_authToken}'}),
      );

      print('✅ Response ${response.statusCode} for /search/users');

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e, stackTrace) {
      print('❌ Error in searchUsersRaw: $e');
      print('📋 Stack trace: $stackTrace');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 50. Получить количество непрочитанных
  static Future<ApiResponse<Map<String, dynamic>>> getUnreadCountRaw() async {
    try {
      _initialize();

      print('📤 GET /stats/unread');
      final response = await _dio.get('/stats/unread');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in getUnreadCountRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 51. Обновить настройки уведомлений
  static Future<ApiResponse<Map<String, dynamic>>>
  updateNotificationSettingsRaw({
    required String chatId,
    bool? notifyMessages,
    bool? notifyMentions,
    bool? notifyReactions,
    String? muteUntil,
  }) async {
    try {
      _initialize();

      final body = {
        if (notifyMessages != null) 'notify_messages': notifyMessages,
        if (notifyMentions != null) 'notify_mentions': notifyMentions,
        if (notifyReactions != null) 'notify_reactions': notifyReactions,
        if (muteUntil != null && muteUntil.isNotEmpty) 'mute_until': muteUntil,
      };

      print('📤 PUT /chats/$chatId/notifications');
      final response = await _dio.put(
        '/chats/$chatId/notifications',
        data: body,
      );

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in updateNotificationSettingsRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 52. Отметить все как прочитанное
  static Future<ApiResponse<Map<String, dynamic>>> markAllReadRaw() async {
    try {
      _initialize();

      print('📤 POST /notifications/mark-all-read');
      final response = await _dio.post('/notifications/mark-all-read');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in markAllReadRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 53. Получить онлайн статус
  static Future<ApiResponse<Map<String, dynamic>>> getOnlineStatusRaw({
    required String chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {'limit': limit, 'offset': offset};

      print('📤 GET /chats/$chatId/online');
      final response = await _dio.get(
        '/chats/$chatId/online',
        queryParameters: params,
      );

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in getOnlineStatusRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 54. Закладки
  static Future<ApiResponse<Map<String, dynamic>>> addBookmarkRaw({
    required String messageId,
    String title = '',
    String notes = '',
  }) async {
    try {
      _initialize();

      final body = {'title': title, 'notes': notes};

      print('📤 POST /messages/$messageId/bookmark');
      final response = await _dio.post(
        '/messages/$messageId/bookmark',
        data: body,
      );

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in addBookmarkRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 55. Удалить закладку
  static Future<ApiResponse<Map<String, dynamic>>> removeBookmarkRaw(
    String bookmarkId,
  ) async {
    try {
      _initialize();

      print('📤 DELETE /bookmarks/$bookmarkId');
      final response = await _dio.delete('/bookmarks/$bookmarkId');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in removeBookmarkRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 56. Получить закладки
  static Future<ApiResponse<List<dynamic>>> getBookmarksRaw({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {'limit': limit, 'offset': offset};

      print('📤 GET /bookmarks');
      final response = await _dio.get('/bookmarks', queryParameters: params);

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getBookmarksRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 57. Получить ленту активности
  static Future<ApiResponse<List<dynamic>>> getActivityFeedRaw({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {'limit': limit, 'offset': offset};

      print('📤 GET /feed');
      final response = await _dio.get('/feed', queryParameters: params);

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getActivityFeedRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 58. Получить обновления чата
  static Future<ApiResponse<Map<String, dynamic>>> getChatUpdatesRaw({
    required String chatId,
  }) async {
    try {
      _initialize();

      print('📤 GET /chats/$chatId/updates');
      final response = await _dio.get('/chats/$chatId/updates');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in getChatUpdatesRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 59. Получить статистику чата
  static Future<ApiResponse<Map<String, dynamic>>> getChatStatsRaw({
    required String chatId,
  }) async {
    try {
      _initialize();

      print('📤 GET /chats/$chatId/stats');
      final response = await _dio.get('/chats/$chatId/stats');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in getChatStatsRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 60. Получить статистику пользователя
  static Future<ApiResponse<Map<String, dynamic>>> getUserStatsRaw() async {
    try {
      _initialize();

      print('📤 GET /stats/user');
      final response = await _dio.get('/stats/user');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in getUserStatsRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 61. Публикация сообщения из канала в ленту
  static Future<ApiResponse<Map<String, dynamic>>> crossPostToFeedRaw({
    required String chatId,
    required String messageId,
    String? title,
    String visibility = 'public',
    List<String>? hashtags,
  }) async {
    try {
      _initialize();

      final body = {
        if (title != null && title.isNotEmpty) 'title': title,
        'visibility': visibility,
        if (hashtags != null && hashtags.isNotEmpty) 'hashtags': hashtags,
      };

      print('📤 POST /chats/$chatId/messages/$messageId/cross-post');
      print('📦 Request body: $body');

      final response = await _dio.post(
        '/chats/$chatId/messages/$messageId/cross-post',
        data: body,
      );

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in crossPostToFeedRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 62. Получить список кросс-постов пользователя
  static Future<ApiResponse<List<dynamic>>> getCrossPostsRaw({
    String? chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {
        if (chatId != null && chatId.isNotEmpty) 'chat_id': chatId,
        'limit': limit,
        'offset': offset,
      };

      print('📤 GET /chats/cross-posts');
      final response = await _dio.get(
        '/chats/cross-posts',
        queryParameters: params,
      );

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getCrossPostsRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: [],
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 63. Удалить кросс-пост
  static Future<ApiResponse<Map<String, dynamic>>> deleteCrossPostRaw({
    required String crossPostId,
  }) async {
    try {
      _initialize();

      print('📤 DELETE /chats/cross-posts/$crossPostId');
      final response = await _dio.delete('/chats/cross-posts/$crossPostId');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in deleteCrossPostRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 64. Получить публичные чаты
  static Future<ApiResponse<List<dynamic>>> getPublicChatsRaw({
    String type = 'all',
    String? category,
    String? search,
    String sortBy = 'popular',
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {
        'type': type,
        if (category != null && category.isNotEmpty) 'category': category,
        if (search != null && search.isNotEmpty) 'search': search,
        'sort_by': sortBy,
        'limit': limit,
        'offset': offset,
      };

      print('📤 GET /chats/public');
      final response = await _dio.get('/chats/public', queryParameters: params);

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getPublicChatsRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 65. Получить популярные чаты
  static Future<ApiResponse<List<dynamic>>> getPopularChatsRaw({
    String type = 'channel',
    String? category,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {
        'type': type,
        if (category != null && category.isNotEmpty) 'category': category,
        'limit': limit,
        'offset': offset,
      };

      print('📤 GET /channels/popular');
      final response = await _dio.get(
        '/channels/popular',
        queryParameters: params,
      );

      return _parseRawResponse<List<dynamic>>(response);
    } catch (e) {
      print('❌ Error in getPopularChatsRaw: $e');
      return ApiResponse<List<dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 66. Создать канал
  static Future<ApiResponse<Map<String, dynamic>>> createChannelRaw({
    required String name,
    String? description,
    bool isPublic = true,
    int maxMembers = 10000,
    String? category,
    List<String>? tags,
    Map<String, dynamic>? settings,
  }) async {
    try {
      _initialize();

      final body = {
        'name': name,
        'type': 'channel',
        if (description != null && description.isNotEmpty)
          'description': description,
        'is_public': isPublic,
        'max_members': maxMembers,
        if (category != null && category.isNotEmpty) 'category': category,
        if (tags != null && tags.isNotEmpty) 'tags': tags,
        if (settings != null) 'settings': settings,
      };

      print('📤 POST /channels/create');
      final response = await _dio.post('/channels/create', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in createChannelRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 67. Получить канал по ссылке
  static Future<ApiResponse<Map<String, dynamic>>> getChannelByLinkRaw(
    String link,
  ) async {
    try {
      _initialize();

      print('📤 GET /channels/link/$link');
      final response = await _dio.get('/channels/link/$link');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in getChannelByLinkRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 68. Подписаться на канал
  static Future<ApiResponse<Map<String, dynamic>>> subscribeToChannelRaw(
    String chatId,
  ) async {
    try {
      _initialize();

      print('📤 POST /chats/$chatId/subscribe');
      final response = await _dio.post('/chats/$chatId/subscribe');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in subscribeToChannelRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 69. Отписаться от канала
  static Future<ApiResponse<Map<String, dynamic>>> unsubscribeFromChannelRaw(
    String chatId,
  ) async {
    try {
      _initialize();

      print('📤 POST /chats/$chatId/unsubscribe');
      final response = await _dio.post('/chats/$chatId/unsubscribe');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in unsubscribeFromChannelRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 70. Закрепить сообщение
  static Future<ApiResponse<Map<String, dynamic>>> pinMessageRaw({
    required String chatId,
    required String messageId,
    String reason = '',
  }) async {
    try {
      _initialize();

      final body = {'message_id': messageId, 'reason': reason};

      print('📤 POST /chats/$chatId/pin');
      final response = await _dio.post('/chats/$chatId/pin', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in pinMessageRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 71. Открепить сообщение
  static Future<ApiResponse<Map<String, dynamic>>> unpinMessageRaw({
    required String chatId,
    String? messageId,
  }) async {
    try {
      _initialize();

      final body = {
        if (messageId != null && messageId.isNotEmpty) 'message_id': messageId,
      };

      print('📤 POST /chats/$chatId/unpin');
      final response = await _dio.post('/chats/$chatId/unpin', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in unpinMessageRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 72. Присоединиться к чату
  static Future<ApiResponse<Map<String, dynamic>>> joinChatRaw(
    String chatId,
  ) async {
    try {
      _initialize();

      print('📤 POST /chats/$chatId/join');
      final response = await _dio.post('/chats/$chatId/join');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in joinChatRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 73. Выйти из чата
  static Future<ApiResponse<Map<String, dynamic>>> leaveChatRaw(
    String chatId,
  ) async {
    try {
      _initialize();

      print('📤 POST /chats/$chatId/leave');
      final response = await _dio.post('/chats/$chatId/leave');

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in leaveChatRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 74. Обновить настройки чата
  static Future<ApiResponse<Map<String, dynamic>>> updateChatSettingsRaw({
    required String chatId,
    required Map<String, dynamic> settings,
  }) async {
    try {
      _initialize();

      final body = {'settings': settings};

      print('📤 PUT /chats/$chatId/settings');
      final response = await _dio.put('/chats/$chatId/settings', data: body);

      return _parseRawResponse<Map<String, dynamic>>(response);
    } catch (e) {
      print('❌ Error in updateChatSettingsRaw: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // ========== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ==========

  // ✅ УПРОЩЕННАЯ ВЕРСИЯ _parseRawResponse() БЕЗ СЛОЖНЫХ ПРОВЕРОК
  static ApiResponse<T> _parseRawResponse<T>(Response<dynamic> response) {
    try {
      final statusCode = response.statusCode ?? 500;
      final success = statusCode >= 200 && statusCode < 300;

      dynamic rawData = response.data;
      dynamic parsedData;
      String? error;

      // ✅ ИСПРАВЛЕНО: Простая конвертация без сложных проверок типов
      if (rawData != null) {
        // Если это Map (любого типа), конвертируем в Map<String, dynamic>
        if (rawData is Map) {
          try {
            // Простая конвертация
            final Map<String, dynamic> convertedMap = {};
            rawData.forEach((key, value) {
              convertedMap[key.toString()] = value;
            });

            // Извлекаем стандартные поля
            error =
                convertedMap['error']?.toString() ??
                convertedMap['message']?.toString() ??
                convertedMap['detail']?.toString();

            // Ищем данные в стандартных полях
            if (convertedMap.containsKey('data')) {
              parsedData = convertedMap['data'];
            } else if (convertedMap.containsKey('chats')) {
              parsedData = convertedMap['chats'];
            } else {
              parsedData = convertedMap;
            }
          } catch (e) {
            print('❌ Error converting Map in _parseRawResponse: $e');
            parsedData = null;
          }
        }
        // Если это List, оставляем как есть
        else if (rawData is List) {
          parsedData = rawData;
        }
        // Если это String, пробуем декодировать JSON
        else if (rawData is String) {
          try {
            final decoded = jsonDecode(rawData);
            // Рекурсивный вызов с декодированными данными
            return _parseRawResponse<T>(
              Response(
                requestOptions: response.requestOptions,
                data: decoded,
                statusCode: statusCode,
                headers: response.headers,
              ),
            );
          } catch (e) {
            parsedData = rawData;
          }
        }
        // Любой другой тип
        else {
          parsedData = rawData;
        }
      }

      // ✅ ИСПРАВЛЕНО: Простая конвертация в нужный тип
      if (T == List<dynamic>) {
        if (parsedData is! List) {
          // Пробуем извлечь список из Map
          if (parsedData is Map<String, dynamic>) {
            if (parsedData.containsKey('chats')) {
              final chats = parsedData['chats'];
              parsedData = chats is List ? chats : [];
            } else if (parsedData.containsKey('channels')) {
              final channels = parsedData['channels'];
              parsedData = channels is List ? channels : [];
            } else if (parsedData.containsKey('messages')) {
              final messages = parsedData['messages'];
              parsedData = messages is List ? messages : [];
            } else {
              parsedData = [];
            }
          } else {
            parsedData = [];
          }
        }
      } else if (T == Map<String, dynamic>) {
        if (parsedData is! Map<String, dynamic>) {
          if (parsedData is Map) {
            try {
              // Простая конвертация
              final Map<String, dynamic> convertedMap = {};
              parsedData.forEach((key, value) {
                convertedMap[key.toString()] = value;
              });
              parsedData = convertedMap;
            } catch (e) {
              print('❌ Error converting to Map<String, dynamic>: $e');
              parsedData = <String, dynamic>{};
            }
          } else {
            parsedData = <String, dynamic>{};
          }
        }
      }

      return ApiResponse<T>(
        data: parsedData as T?,
        error: error,
        statusCode: statusCode,
        success: success,
        message: (parsedData is Map
            ? (parsedData as Map)['message']?.toString()
            : null),
      );
    } catch (e, stackTrace) {
      print('❌ Error in _parseRawResponse: $e');
      print('📋 Stack trace: $stackTrace');
      print('📋 Response data type: ${response.data.runtimeType}');
      print('📋 Response data: ${response.data}');

      // Возвращаем пустой результат подходящего типа
      dynamic emptyData;
      if (T == List<dynamic>) {
        emptyData = <dynamic>[];
      } else if (T == Map<String, dynamic>) {
        emptyData = <String, dynamic>{};
      }

      return ApiResponse<T>(
        data: emptyData as T?,
        error: 'Failed to parse response: $e',
        statusCode: response.statusCode ?? 500,
        success: false,
      );
    }
  }

  // Очистка ресурсов
  static Future<void> dispose() async {
    print('🗑️ ChatApi disposed');
  }
}
