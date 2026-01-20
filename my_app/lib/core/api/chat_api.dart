import 'dart:convert';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:my_app/core/models/api_response.dart';
import 'package:my_app/core/models/chat.dart';
import 'package:my_app/core/models/message.dart';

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

    // Добавляем интерцептор для обработки ошибок и логирования
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Устанавливаем заголовки
        options.headers['Content-Type'] = 'application/json';
        options.headers['Accept'] = 'application/json';

        if (_authToken != null && _authToken!.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $_authToken';
          print('🔑 Adding auth token to request');
        } else {
          print('⚠️ No auth token available');
        }

        print('📤 ${options.method} ${options.baseUrl}${options.path}');
        if (options.data != null) {
          print('📦 Body: ${options.data}');
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        print('✅ Response ${response.statusCode}: ${response.requestOptions.path}');
        handler.next(response);
      },
      onError: (error, handler) {
        print('❌ API Error: ${error.type} - ${error.message}');
        print('❌ URL: ${error.requestOptions.uri}');

        if (error.response != null) {
          print('❌ Response Status: ${error.response!.statusCode}');
          print('❌ Response Data: ${error.response!.data}');
        }

        // Обработка ошибки 401 - неавторизован
        if (error.response?.statusCode == 401) {
          print('🔐 Authentication required - token may be invalid or expired');
        }

        handler.next(error);
      },
    ));

    _isInitialized = true;
    print('✅ ChatApi initialized successfully');
  }

  // Установить токен
  static void setAuthToken(String token) {
    _authToken = token;

    // Гарантируем инициализацию при установке токена
    if (!_isInitialized) {
      _initialize();
    }

    print('🔑 Token set in ChatApi');
  }

  // Вспомогательный метод для безопасного парсинга больших чисел
  static String _safeParseId(dynamic value) {
    if (value == null) return '0';
    if (value is String) return value;
    if (value is int) return value.toString();
    if (value is double) return value.toInt().toString();
    return value.toString();
  }

  // 🎯 Получить список чатов
  static Future<ApiResponse<List<Chat>>> getChats() async {
    try {
      _initialize();

      print('📤 GET /chats');

      final response = await _dio.get('/chats');

      print('📡 Response status: ${response.statusCode}');
      print('🎯 Response data type: ${response.data.runtimeType}');

      // КРИТИЧЕСКОЕ: Проверяем сырые данные до парсинга
      if (response.data is Map) {
        final data = response.data as Map<String, dynamic>;
        print('🎯 Full response structure: ${data.keys.toList()}');

        if (data.containsKey('data')) {
          final responseData = data['data'] as Map<String, dynamic>;
          print('🎯 Data structure: ${responseData.keys.toList()}');

          if (responseData.containsKey('chats')) {
            final chatsList = responseData['chats'] as List;
            print('🎯 Found ${chatsList.length} chats');

            for (var i = 0; i < chatsList.length; i++) {
              final chat = chatsList[i] as Map<String, dynamic>;
              final rawId = chat['id'];
              print('🎯 Chat $i - RAW ID: $rawId, Type: ${rawId.runtimeType}');

              // Проверяем, нужно ли конвертировать
              if (rawId is num && rawId > 9007199254740991) {
                print('⚠️ WARNING: Large number detected! $rawId');
              }
            }
          }
        }
      }

      if (response.statusCode == 200) {
        final responseData = response.data as Map<String, dynamic>;

        if (responseData['success'] == true) {
          if (responseData.containsKey('data')) {
            final data = responseData['data'] as Map<String, dynamic>;

            if (data.containsKey('chats') && data['chats'] is List) {
              final chatsList = data['chats'] as List;
              print('📊 Processing ${chatsList.length} chats');

              try {
                final chats = chatsList
                    .where((item) => item is Map<String, dynamic>)
                    .map((item) {
                  // КРИТИЧЕСКИЙ ШАГ: Принудительная конвертация ID
                  final itemMap = Map<String, dynamic>.from(item as Map<String, dynamic>);

                  // ID чата
                  if (itemMap.containsKey('id')) {
                    final originalId = itemMap['id'];
                    final stringId = _safeParseId(originalId);
                    itemMap['id'] = stringId;
                    print('🔄 Chat ID converted: $originalId -> $stringId');
                  }

                  // created_by
                  if (itemMap.containsKey('created_by')) {
                    itemMap['created_by'] = _safeParseId(itemMap['created_by']);
                  }

                  return Chat.fromJson(itemMap);
                })
                    .toList();

                // Дополнительная проверка
                for (var chat in chats) {
                  print('✅ Final Chat: ${chat.name}, ID: ${chat.id} (${chat.id.runtimeType})');
                }

                return ApiResponse<List<Chat>>(
                  data: chats,
                  error: null,
                  statusCode: response.statusCode ?? 200,
                  success: true,
                );
              } catch (e) {
                print('❌ Error parsing chats: $e');
                return ApiResponse<List<Chat>>(
                  data: [],
                  error: 'Error parsing chat data: $e',
                  statusCode: response.statusCode ?? 500,
                  success: false,
                );
              }
            } else {
              print('⚠️ No chats array found in response data');
              return ApiResponse<List<Chat>>(
                data: [],
                error: 'No chats found in response',
                statusCode: response.statusCode ?? 404,
                success: false,
              );
            }
          } else {
            print('⚠️ No data field in response');
            return ApiResponse<List<Chat>>(
              data: [],
              error: 'Invalid response format',
              statusCode: response.statusCode ?? 422,
              success: false,
            );
          }
        } else {
          return ApiResponse<List<Chat>>(
            data: [],
            error: responseData['message'] ?? 'Failed to load chats',
            statusCode: response.statusCode ?? 400,
            success: false,
          );
        }
      } else {
        return ApiResponse<List<Chat>>(
          data: [],
          error: 'Server error: ${response.statusCode}',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } on DioException catch (e) {
      print('❌ Dio error in getChats: $e');
      if (e.response != null) {
        print('❌ Response status: ${e.response!.statusCode}');
        print('❌ Response data: ${e.response!.data}');
      }

      String errorMessage = 'Network error: ${e.message}';
      if (e.response?.statusCode == 401) {
        errorMessage = 'Authentication required. Please login again.';
      }

      return ApiResponse<List<Chat>>(
        data: [],
        error: errorMessage,
        statusCode: e.response?.statusCode ?? 0,
        success: false,
      );
    } catch (e) {
      print('❌ Unexpected error in getChats: $e');
      return ApiResponse<List<Chat>>(
        data: [],
        error: 'Unexpected error: $e',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Создать новый чат
  static Future<ApiResponse<Chat>> createChat({
    required String type,
    required String name,
    String? description,
    String? otherUserId,
    String? avatarUrl,
    bool isPublic = false,
    int maxMembers = 100,
  }) async {
    try {
      _initialize();

      print('📤 POST /chats');

      final body = {
        'type': type,
        'name': name,
        if (description != null) 'description': description,
        if (otherUserId != null) 'other_user_id': otherUserId,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
        'is_public': isPublic,
        'max_members': maxMembers,
      };

      print('📦 Body: $body');

      final response = await _dio.post('/chats', data: body);

      print('📡 Response status: ${response.statusCode}');
      print('📄 Response data: ${response.data}');

      final responseData = response.data as Map<String, dynamic>;

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (responseData['success'] == true) {
          final data = responseData['data'] as Map<String, dynamic>?;

          if (data != null && data.containsKey('chat_id')) {
            // КРИТИЧЕСКОЕ: Получаем ID как есть и конвертируем в String
            final rawChatId = data['chat_id'];
            final chatId = _safeParseId(rawChatId);

            print('🎯 RAW chat_id from server: $rawChatId (${rawChatId.runtimeType})');
            print('🎯 Converted to String: $chatId');

            final chat = Chat(
              id: chatId,
              name: name,
              type: type,
              description: description,
              createdBy: data.containsKey('created_by')
                  ? _safeParseId(data['created_by'])
                  : '0',
              createdAt: data['created_at'] != null
                  ? DateTime.parse(data['created_at'] as String)
                  : DateTime.now(),
              userRole: 'owner',
              isPublic: isPublic,
              maxMembers: maxMembers,
              lastMessageAt: data['created_at'] != null
                  ? DateTime.parse(data['created_at'] as String)
                  : DateTime.now(),
              joinedAt: data['created_at'] != null
                  ? DateTime.parse(data['created_at'] as String)
                  : DateTime.now(),
            );

            print('✅ Chat created with ID: $chatId (${chatId.runtimeType})');

            return ApiResponse<Chat>(
              data: chat,
              error: null,
              statusCode: response.statusCode ?? 201,
              success: true,
            );
          } else if (data != null && data.containsKey('id')) {
            try {
              final dataWithStringIds = Map<String, dynamic>.from(data);
              if (dataWithStringIds.containsKey('id')) {
                final rawId = dataWithStringIds['id'];
                dataWithStringIds['id'] = _safeParseId(rawId);
                print('🔄 Full chat object ID converted: $rawId -> ${dataWithStringIds['id']}');
              }

              final chat = Chat.fromJson(dataWithStringIds);
              print('✅ Chat created with ID: ${chat.id} (full object)');

              return ApiResponse<Chat>(
                data: chat,
                error: null,
                statusCode: response.statusCode ?? 201,
                success: true,
              );
            } catch (e) {
              print('❌ Error parsing full chat object: $e');
              return ApiResponse<Chat>(
                data: null,
                error: 'Error parsing chat response: $e',
                statusCode: response.statusCode ?? 422,
                success: false,
              );
            }
          } else {
            print('⚠️ Created chat data missing chat_id or id');
            return ApiResponse<Chat>(
              data: null,
              error: 'Invalid response format: no chat ID found',
              statusCode: response.statusCode ?? 422,
              success: false,
            );
          }
        } else {
          return ApiResponse<Chat>(
            data: null,
            error: responseData['message'] ?? 'Failed to create chat',
            statusCode: response.statusCode ?? 400,
            success: false,
          );
        }
      } else {
        return ApiResponse<Chat>(
          data: null,
          error: responseData['message'] ?? 'Server error: ${response.statusCode}',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } on DioException catch (e) {
      print('❌ Dio error in createChat: $e');

      String errorMessage = 'Network error: ${e.message}';
      if (e.response?.statusCode == 401) {
        errorMessage = 'Authentication required. Please login again.';
      }

      return ApiResponse<Chat>(
        data: null,
        error: errorMessage,
        statusCode: e.response?.statusCode ?? 0,
        success: false,
      );
    } catch (e) {
      print('❌ Unexpected error in createChat: $e');
      return ApiResponse<Chat>(
        data: null,
        error: 'Unexpected error: $e',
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

      print('📡 Response status: ${response.statusCode}');

      final responseData = response.data as Map<String, dynamic>;

      if (response.statusCode == 200) {
        if (responseData['success'] == true) {
          final data = responseData['data'] as Map<String, dynamic>?;

          if (data != null) {
            try {
              final dataWithStringIds = Map<String, dynamic>.from(data);
              if (dataWithStringIds.containsKey('id')) {
                dataWithStringIds['id'] = _safeParseId(dataWithStringIds['id']);
              }
              if (dataWithStringIds.containsKey('created_by')) {
                dataWithStringIds['created_by'] = _safeParseId(dataWithStringIds['created_by']);
              }

              final chat = Chat.fromJson(dataWithStringIds);
              return ApiResponse<Chat>(
                data: chat,
                error: null,
                statusCode: response.statusCode ?? 200,
                success: true,
              );
            } catch (e) {
              print('❌ Error parsing chat info: $e');
              return ApiResponse<Chat>(
                data: null,
                error: 'Error parsing chat info: $e',
                statusCode: response.statusCode ?? 422,
                success: false,
              );
            }
          } else {
            return ApiResponse<Chat>(
              data: null,
              error: 'No chat data found',
              statusCode: response.statusCode ?? 404,
              success: false,
            );
          }
        } else {
          return ApiResponse<Chat>(
            data: null,
            error: responseData['message'] ?? 'Failed to get chat info',
            statusCode: response.statusCode ?? 400,
            success: false,
          );
        }
      } else {
        return ApiResponse<Chat>(
          data: null,
          error: responseData['message'] ?? 'Server error: ${response.statusCode}',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } on DioException catch (e) {
      print('❌ Dio error in getChatInfo: $e');
      return ApiResponse<Chat>(
        data: null,
        error: 'Network error: ${e.message}',
        statusCode: e.response?.statusCode ?? 0,
        success: false,
      );
    } catch (e) {
      print('❌ Unexpected error in getChatInfo: $e');
      return ApiResponse<Chat>(
        data: null,
        error: 'Unexpected error: $e',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Обновить информацию о чате (ДОБАВЛЕННЫЙ МЕТОД)
  static Future<ApiResponse<Chat>> updateChat({
    required String chatId,
    required String name,
    String? description,
    String? avatarUrl,
    bool? isPublic,
    int? maxMembers,
    Map<String, dynamic>? settings,
  }) async {
    try {
      _initialize();

      print('📤 PUT /chats/$chatId');

      final body = {
        'name': name,
        if (description != null) 'description': description,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
        if (isPublic != null) 'is_public': isPublic,
        if (maxMembers != null) 'max_members': maxMembers,
        if (settings != null) 'settings': settings,
      };

      print('📦 Body: $body');

      final response = await _dio.put('/chats/$chatId', data: body);

      print('📡 Response status: ${response.statusCode}');

      final responseData = response.data as Map<String, dynamic>;

      if (response.statusCode == 200) {
        if (responseData['success'] == true) {
          final data = responseData['data'] as Map<String, dynamic>?;

          if (data != null) {
            try {
              final dataWithStringIds = Map<String, dynamic>.from(data);
              if (dataWithStringIds.containsKey('id')) {
                dataWithStringIds['id'] = _safeParseId(dataWithStringIds['id']);
              }
              if (dataWithStringIds.containsKey('created_by')) {
                dataWithStringIds['created_by'] = _safeParseId(dataWithStringIds['created_by']);
              }

              final chat = Chat.fromJson(dataWithStringIds);
              return ApiResponse<Chat>(
                data: chat,
                error: null,
                statusCode: response.statusCode ?? 200,
                success: true,
              );
            } catch (e) {
              print('❌ Error parsing updated chat: $e');
              return ApiResponse<Chat>(
                data: null,
                error: 'Error parsing chat response: $e',
                statusCode: response.statusCode ?? 422,
                success: false,
              );
            }
          } else {
            return ApiResponse<Chat>(
              data: null,
              error: 'No chat data in response',
              statusCode: response.statusCode ?? 422,
              success: false,
            );
          }
        } else {
          return ApiResponse<Chat>(
            data: null,
            error: responseData['message'] ?? 'Failed to update chat',
            statusCode: response.statusCode ?? 400,
            success: false,
          );
        }
      } else {
        return ApiResponse<Chat>(
          data: null,
          error: responseData['message'] ?? 'Server error: ${response.statusCode}',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } on DioException catch (e) {
      print('❌ Dio error in updateChat: $e');
      return ApiResponse<Chat>(
        data: null,
        error: 'Network error: ${e.message}',
        statusCode: e.response?.statusCode ?? 0,
        success: false,
      );
    } catch (e) {
      print('❌ Unexpected error in updateChat: $e');
      return ApiResponse<Chat>(
        data: null,
        error: 'Unexpected error: $e',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Получить сообщения чата
  static Future<ApiResponse<List<Message>>> getMessages({
    required String chatId,
    int limit = 50,
    int offset = 0,
    required String currentUserId,
  }) async {
    try {
      _initialize();

      print('📤 GET /chats/$chatId/messages');

      final params = {
        'limit': limit,
        'offset': offset,
      };

      final response = await _dio.get(
        '/chats/$chatId/messages',
        queryParameters: params,
      );

      print('📡 Response status: ${response.statusCode}');

      final responseData = response.data as Map<String, dynamic>;

      if (response.statusCode == 200) {
        if (responseData['success'] == true) {
          dynamic messagesData;

          if (responseData['data'] is Map) {
            final data = responseData['data'] as Map<String, dynamic>;
            if (data.containsKey('messages') && data['messages'] is List) {
              messagesData = data['messages'];
            } else {
              messagesData = [];
            }
          } else if (responseData['data'] is List) {
            messagesData = responseData['data'];
          } else {
            messagesData = [];
          }

          if (messagesData is List) {
            final messages = messagesData
                .where((item) => item is Map<String, dynamic>)
                .map((item) {
              final itemMap = Map<String, dynamic>.from(item as Map<String, dynamic>);
              // Конвертируем ID в строки
              if (itemMap.containsKey('id')) {
                itemMap['id'] = _safeParseId(itemMap['id']);
              }
              if (itemMap.containsKey('chat_id')) {
                itemMap['chat_id'] = _safeParseId(itemMap['chat_id']);
              }
              return Message.fromJson(itemMap, currentUserId);
            })
                .toList();

            return ApiResponse<List<Message>>(
              data: messages,
              error: null,
              statusCode: response.statusCode ?? 200,
              success: true,
            );
          } else {
            return ApiResponse<List<Message>>(
              data: [],
              error: 'Messages data is not a list',
              statusCode: response.statusCode ?? 422,
              success: false,
            );
          }
        } else {
          return ApiResponse<List<Message>>(
            data: [],
            error: responseData['message'] ?? 'Failed to get messages',
            statusCode: response.statusCode ?? 400,
            success: false,
          );
        }
      } else {
        return ApiResponse<List<Message>>(
          data: [],
          error: responseData['message'] ?? 'Server error: ${response.statusCode}',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } on DioException catch (e) {
      print('❌ Dio error in getMessages: $e');
      return ApiResponse<List<Message>>(
        data: [],
        error: 'Network error: ${e.message}',
        statusCode: e.response?.statusCode ?? 0,
        success: false,
      );
    } catch (e) {
      print('❌ Unexpected error in getMessages: $e');
      return ApiResponse<List<Message>>(
        data: [],
        error: 'Unexpected error: $e',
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
    String? fileMimeType,
    String? thumbnailUrl,
    int? imageWidth,
    int? imageHeight,
    String? replyTo,
    required String currentUserId,
  }) async {
    try {
      _initialize();

      print('📤 POST /chats/$chatId/messages');

      final body = {
        'content': content,
        'message_type': messageType,
        if (fileUrl != null) 'file_url': fileUrl,
        if (fileName != null) 'file_name': fileName,
        if (fileSize != null) 'file_size': fileSize,
        if (fileMimeType != null) 'file_mime_type': fileMimeType,
        if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
        if (imageWidth != null) 'image_width': imageWidth,
        if (imageHeight != null) 'image_height': imageHeight,
        if (replyTo != null) 'reply_to': replyTo,
      };

      print('📦 Body: $body');

      final response = await _dio.post('/chats/$chatId/messages', data: body);

      print('📡 Response status: ${response.statusCode}');

      final responseData = response.data as Map<String, dynamic>;

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (responseData['success'] == true && responseData['data'] != null) {
          final data = responseData['data'] as Map<String, dynamic>;
          final dataWithStringIds = Map<String, dynamic>.from(data);
          if (dataWithStringIds.containsKey('id')) {
            dataWithStringIds['id'] = _safeParseId(dataWithStringIds['id']);
          }

          final message = Message.fromJson(dataWithStringIds, currentUserId);
          return ApiResponse<Message>(
            data: message,
            error: null,
            statusCode: response.statusCode ?? 201,
            success: true,
          );
        } else {
          return ApiResponse<Message>(
            data: null,
            error: responseData['message'] ?? 'Failed to send message',
            statusCode: response.statusCode ?? 400,
            success: false,
          );
        }
      } else {
        return ApiResponse<Message>(
          data: null,
          error: responseData['message'] ?? 'Server error',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } on DioException catch (e) {
      print('❌ Dio error in sendMessage: $e');
      return ApiResponse<Message>(
        data: null,
        error: 'Network error: ${e.message}',
        statusCode: e.response?.statusCode ?? 0,
        success: false,
      );
    } catch (e) {
      print('❌ Unexpected error in sendMessage: $e');
      return ApiResponse<Message>(
        data: null,
        error: 'Unexpected error: $e',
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

      print('📤 POST /chats/$chatId/read');

      final body = {
        'message_ids': messageIds,
      };

      print('📦 Body: $body');

      final response = await _dio.post('/chats/$chatId/read', data: body);

      print('📡 Response status: ${response.statusCode}');

      final responseData = response.data as Map<String, dynamic>;

      if (response.statusCode == 200) {
        return ApiResponse<bool>(
          data: responseData['success'] == true,
          error: responseData['message'],
          statusCode: response.statusCode ?? 200,
          success: responseData['success'] == true,
        );
      } else {
        return ApiResponse<bool>(
          data: false,
          error: responseData['message'] ?? 'Server error',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } on DioException catch (e) {
      print('❌ Dio error in markAsRead: $e');
      return ApiResponse<bool>(
        data: false,
        error: 'Network error: ${e.message}',
        statusCode: e.response?.statusCode ?? 0,
        success: false,
      );
    } catch (e) {
      print('❌ Unexpected error in markAsRead: $e');
      return ApiResponse<bool>(
        data: false,
        error: 'Unexpected error: $e',
        statusCode: 0,
        success: false,
      );
    }
  }

  // 🎯 Удалить чат
  static Future<ApiResponse<bool>> deleteChat(String chatId) async {
    try {
      _initialize();

      print('📤 DELETE /chats/$chatId');

      final response = await _dio.delete('/chats/$chatId');

      print('📡 Response status: ${response.statusCode}');

      final responseData = response.data as Map<String, dynamic>;

      if (response.statusCode == 200) {
        return ApiResponse<bool>(
          data: responseData['success'] == true,
          error: responseData['message'],
          statusCode: response.statusCode ?? 200,
          success: responseData['success'] == true,
        );
      } else {
        return ApiResponse<bool>(
          data: false,
          error: responseData['message'] ?? 'Server error',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } on DioException catch (e) {
      print('❌ Dio error in deleteChat: $e');
      return ApiResponse<bool>(
        data: false,
        error: 'Network error: ${e.message}',
        statusCode: e.response?.statusCode ?? 0,
        success: false,
      );
    } catch (e) {
      print('❌ Unexpected error in deleteChat: $e');
      return ApiResponse<bool>(
        data: false,
        error: 'Unexpected error: $e',
        statusCode: 0,
        success: false,
      );
    }
  }
}