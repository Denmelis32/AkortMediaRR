// lib/core/api/chat_api.dart
import 'dart:convert';
import 'package:dio/dio.dart';
import '../models/api_response.dart';
import '../models/chat.dart';
import '../models/message.dart';

class ChatApi {
  static const String baseUrl = 'https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net';
  static final Dio _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));

  static String? _authToken;
  static bool _isInitialized = false;

  // Инициализация с интерцепторами
  static void _initialize() {
    if (_isInitialized) return;

    print('🔧 Initializing ChatApi...');

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        options.headers['Content-Type'] = 'application/json';
        options.headers['Accept'] = 'application/json';

        if (_authToken != null && _authToken!.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $_authToken';
          print('🔑 Adding auth token to request');
        }

        print('📤 ${options.method} ${options.baseUrl}${options.path}');
        if (options.data != null) {
          print('📦 Body: ${options.data}');
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        print('✅ Response ${response.statusCode}: ${response.requestOptions.path}');

        // Обработка больших чисел
        if (response.data is Map) {
          response.data = _convertLargeNumbers(response.data);
        }

        handler.next(response);
      },
      onError: (error, handler) {
        print('❌ API Error: ${error.type} - ${error.message}');
        handler.next(error);
      },
    ));

    _isInitialized = true;
    print('✅ ChatApi initialized successfully');
  }

  // Конвертация больших чисел в строки и преобразование LinkedMap в Map<String, dynamic>
  static dynamic _convertLargeNumbers(dynamic data) {
    if (data is Map) {
      final result = <String, dynamic>{};
      data.forEach((key, value) {
        final String keyString = key.toString();

        if (value is num && value > 9007199254740991) {
          // Число больше MAX_SAFE_INTEGER в JavaScript
          result[keyString] = value.toString();
        } else if (value is Map) {
          result[keyString] = _convertLargeNumbers(value);
        } else if (value is List) {
          result[keyString] =
              value.map((item) => _convertLargeNumbers(item)).toList();
        } else {
          result[keyString] = value;
        }
      });
      return result;
    } else if (data is List) {
      return data.map((item) => _convertLargeNumbers(item)).toList();
    }
    return data;
  }

  // Безопасное преобразование Map
  static Map<String, dynamic> _safeConvertMap(dynamic data) {
    if (data == null) return {};

    if (data is Map<String, dynamic>) {
      return data;
    }

    if (data is Map) {
      final result = <String, dynamic>{};
      data.forEach((key, value) {
        result[key.toString()] = value;
      });
      return result;
    }

    return {};
  }

  // Установить токен
  static void setAuthToken(String token) {
    _authToken = token;

    if (!_isInitialized) {
      _initialize();
    }

    print('🔑 Token set in ChatApi');
  }

  // ========== API МЕТОДЫ ==========

  // 🎯 Получить список чатов пользователя
  static Future<ApiResponse<List<Chat>>> getChats({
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
        if (category != null) 'category': category,
        if (search != null) 'search': search,
        'limit': limit,
        'offset': offset,
      };

      print('📤 GET /chats with params: $params');

      final response = await _dio.get('/chats', queryParameters: params);
      final responseData = _safeConvertMap(response.data);

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (responseData.containsKey('data') &&
            responseData['data'] is Map &&
            (responseData['data'] as Map).containsKey('chats')) {
          final chatsData = (responseData['data'] as Map)['chats'] as List;
          final chats = chatsData
              .where((item) => item != null)
              .map((item) => Chat.fromJson(_safeConvertMap(item)))
              .toList();

          return ApiResponse<List<Chat>>(
            data: chats,
            error: null,
            statusCode: 200,
            success: true,
          );
        }
      }

      return ApiResponse<List<Chat>>(
        data: [],
        error: responseData['message']?.toString() ?? 'Failed to load chats',
        statusCode: response.statusCode ?? 400,
        success: false,
      );
    } catch (e) {
      print('❌ Error in getChats: $e');
      return ApiResponse<List<Chat>>(
        data: [],
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Создать чат
  static Future<ApiResponse<Chat>> createChat({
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
        if (name != null) 'name': name,
        if (description != null) 'description': description,
        if (otherUserId != null) 'other_user_id': otherUserId,
        'is_public': isPublic,
        'max_members': maxMembers,
        if (category != null) 'category': category,
        if (tags != null) 'tags': tags,
        if (participants != null) 'participants': participants,
      };

      print('📤 POST /chats with body: $body');

      final response = await _dio.post('/chats', data: body);
      final responseData = _safeConvertMap(response.data);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          responseData['success'] == true) {
        if (responseData.containsKey('data')) {
          final data = _safeConvertMap(responseData['data']);

          // Вариант 1: Если есть chat_id
          if (data.containsKey('chat_id')) {
            final chatId = data['chat_id'].toString();

            // Создаем временный объект чата
            final chat = Chat(
              id: chatId,
              name: name ?? 'Новый чат',
              type: type,
              description: description,
              createdBy: data['created_by']?.toString() ?? '0',
              createdAt: DateTime.now(),
              userRole: 'owner',
              isPublic: isPublic,
              maxMembers: maxMembers,
              participantsCount: 1,
            );

            return ApiResponse<Chat>(
              data: chat,
              error: null,
              statusCode: response.statusCode ?? 201,
              success: true,
            );
          }

          // Вариант 2: Если есть полный объект чата
          else if (data.containsKey('id')) {
            final chat = Chat.fromJson(data);
            return ApiResponse<Chat>(
              data: chat,
              error: null,
              statusCode: response.statusCode ?? 201,
              success: true,
            );
          }
        }
      }

      return ApiResponse<Chat>(
        data: null,
        error: responseData['message']?.toString() ?? 'Failed to create chat',
        statusCode: response.statusCode ?? 400,
        success: false,
      );
    } catch (e) {
      print('❌ Error in createChat: $e');
      return ApiResponse<Chat>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Получить информацию о чате
  static Future<ApiResponse<Chat>> getChatInfo(String chatId) async {
    try {
      _initialize();

      print('📤 GET /chats/$chatId');

      final response = await _dio.get('/chats/$chatId');
      final responseData = _safeConvertMap(response.data);

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (responseData.containsKey('data')) {
          final data = _safeConvertMap(responseData['data']);
          final chat = Chat.fromJson(data);

          return ApiResponse<Chat>(
            data: chat,
            error: null,
            statusCode: 200,
            success: true,
          );
        }
      }

      return ApiResponse<Chat>(
        data: null,
        error: responseData['message']?.toString() ?? 'Failed to get chat info',
        statusCode: response.statusCode ?? 400,
        success: false,
      );
    } catch (e) {
      print('❌ Error in getChatInfo: $e');
      return ApiResponse<Chat>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Получить сообщения чата
  // lib/core/api/chat_api.dart - исправленный метод getMessages
  static Future<ApiResponse<List<Message>>> getMessages({
    required String chatId,
    int limit = 50,
    int offset = 0,
    required String currentUserId,
  }) async {
    try {
      _initialize();

      final params = {
        'limit': limit,
        'offset': offset,
      };

      print('📤 GET /chats/$chatId/messages with params: $params');

      final response = await _dio.get(
          '/chats/$chatId/messages', queryParameters: params);
      final responseData = _safeConvertMap(response.data);

      // Безопасная проверка success
      bool success = response.statusCode == 200 || response.statusCode == 201;
      if (responseData.containsKey('success')) {
        final successValue = responseData['success'];
        if (successValue is bool) {
          success = successValue;
        } else if (successValue is String) {
          success = successValue.toLowerCase() == 'true';
        } else if (successValue is num) {
          success = successValue == 1;
        }
      }

      if (success) {
        List<dynamic> messagesData = [];

        // Пробуем разные форматы ответа
        try {
          if (responseData.containsKey('data')) {
            final data = responseData['data'];
            if (data != null) {
              final safeData = _safeConvertMap(data);
              if (safeData.containsKey('messages')) {
                final messages = safeData['messages'];
                if (messages is List) {
                  messagesData = messages;
                } else {
                  print('⚠️ messages field is not a List: ${messages
                      .runtimeType}');
                }
              } else if (safeData is Map) {
                // Если это Map, проверяем не список ли это сообщений в другом формате
                print('⚠️ data is Map, looking for messages in keys: ${safeData
                    .keys}');
                // Пробуем найти любой ключ, который содержит список
                for (var key in safeData.keys) {
                  final value = safeData[key];
                  if (value is List) {
                    messagesData = value;
                    print('✅ Found messages list in key: $key');
                    break;
                  }
                }
              }
            }
          } else if (responseData.containsKey('messages') &&
              responseData['messages'] is List) {
            messagesData = responseData['messages'] as List;
          }
        } catch (e) {
          print('❌ Error parsing messages data: $e');
        }

        print('📄 Found ${messagesData.length} messages in response');

        final List<Message> messages = [];
        for (var item in messagesData) {
          if (item == null) continue;

          try {
            final safeItem = _safeConvertMap(item);
            final message = Message.fromJson(safeItem, currentUserId);

            // Дополнительная диагностика
            if (message.id.isEmpty) {
              print('⚠️ Message with empty ID: $safeItem');
              continue;
            }

            messages.add(message);
          } catch (e) {
            print('❌ Error parsing individual message: $e');
            print('❌ Message data type: ${item.runtimeType}');
            print('❌ Message data: $item');
          }
        }

        print('✅ Successfully parsed ${messages.length} messages');

        return ApiResponse<List<Message>>(
          data: messages,
          error: null,
          statusCode: response.statusCode ?? 200,
          success: true,
        );
      }

      return ApiResponse<List<Message>>(
        data: [],
        error: responseData['message']?.toString() ?? 'Failed to get messages',
        statusCode: response.statusCode ?? 400,
        success: false,
      );
    } catch (e) {
      print('❌ Error in getMessages: $e');
      return ApiResponse<List<Message>>(
        data: [],
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Отправить сообщение
  static Future<ApiResponse<Message>> sendMessage({
    required String chatId,
    required String content,
    String messageType = 'text',
    String? fileUrl,
    String? fileName,
    int? fileSize,
    String? replyTo,
    required String currentUserId,
  }) async {
    try {
      _initialize();

      final body = {
        'content': content,
        'message_type': messageType,
        if (fileUrl != null) 'file_url': fileUrl,
        if (fileName != null) 'file_name': fileName,
        if (fileSize != null) 'file_size': fileSize,
        if (replyTo != null) 'reply_to': replyTo,
      };

      print('📤 POST /chats/$chatId/messages with body: $body');

      final response = await _dio.post('/chats/$chatId/messages', data: body);
      final responseData = _safeConvertMap(response.data);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          responseData['success'] == true) {
        if (responseData.containsKey('data')) {
          final data = _safeConvertMap(responseData['data']);
          final message = Message.fromJson(data, currentUserId);

          return ApiResponse<Message>(
            data: message,
            error: null,
            statusCode: response.statusCode ?? 201,
            success: true,
          );
        }
      }

      return ApiResponse<Message>(
        data: null,
        error: responseData['message']?.toString() ?? 'Failed to send message',
        statusCode: response.statusCode ?? 400,
        success: false,
      );
    } catch (e) {
      print('❌ Error in sendMessage: $e');
      return ApiResponse<Message>(
        data: null,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Присоединиться к чату
  static Future<ApiResponse<bool>> joinChat(String chatId) async {
    try {
      _initialize();

      print('📤 POST /chats/$chatId/join');

      final response = await _dio.post('/chats/$chatId/join');
      final responseData = _safeConvertMap(response.data);

      return ApiResponse<bool>(
        data: responseData['success'] == true,
        error: responseData['message']?.toString(),
        statusCode: response.statusCode ?? 200,
        success: responseData['success'] == true,
      );
    } catch (e) {
      print('❌ Error in joinChat: $e');
      return ApiResponse<bool>(
        data: false,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Выйти из чата
  static Future<ApiResponse<bool>> leaveChat(String chatId) async {
    try {
      _initialize();

      print('📤 POST /chats/$chatId/leave');

      final response = await _dio.post('/chats/$chatId/leave');
      final responseData = _safeConvertMap(response.data);

      return ApiResponse<bool>(
        data: responseData['success'] == true,
        error: responseData['message']?.toString(),
        statusCode: response.statusCode ?? 200,
        success: responseData['success'] == true,
      );
    } catch (e) {
      print('❌ Error in leaveChat: $e');
      return ApiResponse<bool>(
        data: false,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Отметить сообщения как прочитанные
  static Future<ApiResponse<bool>> markAsRead({
    required String chatId,
    required List<String> messageIds,
  }) async {
    try {
      _initialize();

      final body = {
        'message_ids': messageIds,
      };

      print('📤 POST /chats/$chatId/read with body: $body');

      final response = await _dio.post('/chats/$chatId/read', data: body);
      final responseData = _safeConvertMap(response.data);

      return ApiResponse<bool>(
        data: responseData['success'] == true,
        error: responseData['message']?.toString(),
        statusCode: response.statusCode ?? 200,
        success: responseData['success'] == true,
      );
    } catch (e) {
      print('❌ Error in markAsRead: $e');
      return ApiResponse<bool>(
        data: false,
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Получить публичные каналы (без авторизации)
  static Future<ApiResponse<List<Chat>>> getPublicChannels({
    String? category,
    String? search,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      _initialize();

      final params = {
        if (category != null) 'category': category,
        if (search != null) 'search': search,
        'limit': limit,
        'offset': offset,
      };

      print('📤 GET /channels with params: $params');

      final response = await _dio.get('/channels', queryParameters: params);
      final responseData = _safeConvertMap(response.data);

      if (response.statusCode == 200 && responseData['success'] == true) {
        if (responseData.containsKey('data') &&
            responseData['data'] is Map &&
            (_safeConvertMap(responseData['data'])).containsKey('chats')) {
          final dataMap = _safeConvertMap(responseData['data']);
          final chatsData = (dataMap['chats'] as List?) ?? [];
          final chats = chatsData
              .where((item) => item != null)
              .map((item) => Chat.fromJson(_safeConvertMap(item)))
              .toList();

          return ApiResponse<List<Chat>>(
            data: chats,
            error: null,
            statusCode: 200,
            success: true,
          );
        }
      }

      return ApiResponse<List<Chat>>(
        data: [],
        error: responseData['message']?.toString() ??
            'Failed to load public channels',
        statusCode: response.statusCode ?? 400,
        success: false,
      );
    } catch (e) {
      print('❌ Error in getPublicChannels: $e');
      return ApiResponse<List<Chat>>(
        data: [],
        error: 'Network error: ${e.toString()}',
        statusCode: 0,
        success: false,
      );
    }
  }
}