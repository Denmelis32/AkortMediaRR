// lib/core/api/api_service_feed.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:my_app/core/api/api_service_auth.dart';
import 'package:my_app/core/models/api_response.dart';
import '../models/feed_models/hashtag.dart';
import '../models/feed_models/notification.dart';
import '../models/chat_models/user_profile.dart';
import '../../features/feed/domain/entities/feed_post.dart';
import '../utils/screen_constants.dart';

class ApiServiceFeed {
  static final ApiServiceFeed _instance = ApiServiceFeed._internal();

  factory ApiServiceFeed() => _instance;

  ApiServiceFeed._internal() {
    _init();
  }

  late Dio _dio;
  final ApiServiceAuth _authApi = ApiServiceAuth();

  static const String _baseUrl =
      'https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net';
  static const Duration _timeout = Duration(seconds: kIsWeb ? 30 : 60);

  // Константы для загрузки изображений
  static const int _maxImageSizeMB = 10;
  static const int _maxImageSizeBytes = _maxImageSizeMB * 1024 * 1024;
  static final List<String> _allowedImageTypes = [
    'image/jpeg',
    'image/png',
    'image/gif',
    'image/webp',
  ];

  void _init() {
    print('🔧 Initializing ApiServiceFeed with baseUrl: $_baseUrl');

    final baseOptions = BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: _timeout,
      receiveTimeout: _timeout,
      // Добавьте receiveTimeout
      sendTimeout: _timeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      validateStatus: (status) {
        return status != null && status < 500;
      },
    );

    _dio = Dio(baseOptions);

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          print('\n📤 === FEED API REQUEST ===');
          print('🚀 ${options.method} ${options.baseUrl}${options.path}');

          if (options.data != null && options.data is Map) {
            final data = Map<String, dynamic>.from(options.data as Map);
            if (data.containsKey('images') && data['images'] is List) {
              final images = data['images'] as List;
              print('📸 Images count: ${images.length}');
            }
            print(
              '📦 Body: ${json.encode(data).substring(0, min(500, json.encode(data).length))}',
            );
          }
          print('📤 =======================\n');

          final token = await _authApi.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
            print('🔑 Adding auth token to feed request');
          } else {
            print('⚠️ No auth token found for feed request');
          }

          handler.next(options);
        },
        onResponse: (response, handler) {
          print('\n✅ === FEED API RESPONSE ===');
          print('📄 Status: ${response.statusCode}');

          if (response.data != null) {
            try {
              final jsonString = json.encode(response.data);

              final parsedData = json.decode(
                jsonString,
                reviver: (key, value) {
                  // ✅ STRING ID SUPPORT
                  if (value is num && value > 9007199254740991) {
                    print(
                      '🔄 Converting large number to String: $key = $value',
                    );
                    return value.toString();
                  }

                  if (key == 'id' ||
                      key == 'user_id' ||
                      key == 'post_id' ||
                      key == 'comment_id' ||
                      key == 'like_id' ||
                      key == 'bookmark_id' ||
                      key == 'original_post_id' ||
                      key == 'parent_comment_id' ||
                      key == 'notification_id' ||
                      key == 'hashtag_id' ||
                      key == 'follower_id' ||
                      key == 'following_id') {
                    if (value != null) {
                      return value.toString();
                    }
                  }

                  return value;
                },
              );

              print('📄 Data parsed successfully');
              response.data = parsedData;
            } catch (e) {
              print('❌ Error parsing feed response: $e');
            }
          }
          print('✅ ============================\n');
          handler.next(response);
        },
        onError: (error, handler) {
          print('\n❌ === FEED API ERROR ===');
          print('🔴 Type: ${error.type}');
          print('🔴 Message: ${error.message}');

          if (error.response != null) {
            print('🔴 Response Status: ${error.response!.statusCode}');

            if (error.response!.statusCode! >= 400 &&
                error.response!.statusCode! < 500) {
              handler.resolve(error.response!);
              return;
            }
          }

          handler.next(error);
        },
      ),
    );
  }

  // ================ ФУНКЦИИ ДЛЯ РАБОТЫ С ИЗОБРАЖЕНИЯМИ ================

  Future<String?> _convertImageToBase64(File imageFile) async {
    try {
      final length = await imageFile.length();
      if (length > _maxImageSizeBytes) {
        throw Exception('Размер изображения превышает $_maxImageSizeMB МБ');
      }

      final bytes = await imageFile.readAsBytes();

      String mimeType = 'image/jpeg';
      final extension = imageFile.path.split('.').last.toLowerCase();
      if (extension == 'png') {
        mimeType = 'image/png';
      } else if (extension == 'gif') {
        mimeType = 'image/gif';
      } else if (extension == 'webp') {
        mimeType = 'image/webp';
      }

      if (!_allowedImageTypes.contains(mimeType)) {
        throw Exception('Неподдерживаемый формат изображения: $extension');
      }

      final base64Image = base64Encode(bytes);
      return 'data:$mimeType;base64,$base64Image';
    } catch (e) {
      print('❌ Error converting image to base64: $e');
      throw Exception('Ошибка обработки изображения: ${e.toString()}');
    }
  }

  Future<Map<String, dynamic>> uploadSingleImage(dynamic imageSource) async {
    try {
      String? imageData;
      String filename;

      if (imageSource is File) {
        final base64Image = await _convertImageToBase64(imageSource);
        imageData = base64Image;
        filename = imageSource.path.split('/').last;
      } else if (imageSource is String && imageSource.startsWith('http')) {
        return {
          'success': true,
          'data': {
            'url': imageSource,
            'filename': imageSource.split('/').last,
            'type': 'url',
            'size': 0,
          },
        };
      } else {
        throw Exception('Неподдерживаемый тип изображения');
      }

      final response = await sendRequest(
        method: 'POST',
        endpoint: '/feed/upload-image',
        data: {'image': imageData, 'filename': filename},
      );

      if (response['success'] == true && response['data'] != null) {
        return {
          'success': true,
          'data': response['data'] as Map<String, dynamic>,
        };
      } else {
        return {
          'success': false,
          'error': response['error'] ?? 'Ошибка загрузки изображения',
        };
      }
    } catch (e) {
      print('❌ Image upload error: $e');
      return {'success': false, 'error': 'Ошибка загрузки: ${e.toString()}'};
    }
  }

  Future<List<Map<String, dynamic>>> uploadMultipleImages(
    List<File> imageFiles,
  ) async {
    final results = <Map<String, dynamic>>[];

    for (int i = 0; i < imageFiles.length; i++) {
      try {
        print('📤 Uploading image ${i + 1}/${imageFiles.length}');
        final result = await uploadSingleImage(imageFiles[i]);
        results.add(result);
      } catch (e) {
        results.add({
          'success': false,
          'error': 'Ошибка загрузки изображения ${i + 1}: ${e.toString()}',
          'index': i,
        });
      }
    }

    return results;
  }

  // ================ ОСНОВНОЙ МЕТОД SENDREQUEST ================

  Future<Map<String, dynamic>> sendRequest({
    required String method,
    required String endpoint,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParams,
  }) async {
    try {
      print('🎯 Sending $method request to $endpoint');

      if (_dio == null) {
        _init();
      }

      String path = endpoint.startsWith('/') ? endpoint : '/$endpoint';

      final response = await _dio.request(
        path,
        data: data,
        queryParameters: queryParams,
        options: Options(method: method),
      );

      print('📥 Response status: ${response.statusCode}');

      final responseData = response.data;

      if (responseData is Map<String, dynamic>) {
        final result = Map<String, dynamic>.from(responseData);
        result['statusCode'] = response.statusCode;
        return result;
      } else if (responseData != null) {
        return {'data': responseData, 'statusCode': response.statusCode};
      } else {
        return {
          'success': true,
          'message': 'Request successful',
          'statusCode': response.statusCode,
        };
      }
    } on DioException catch (e) {
      print('💥 Dio error: ${e.message}');

      Map<String, dynamic> errorResponse = {
        'success': false,
        'error': 'Network error',
        'statusCode': e.response?.statusCode ?? 500,
      };

      if (e.response?.data != null) {
        if (e.response!.data is Map) {
          errorResponse.addAll(e.response!.data as Map<String, dynamic>);
        } else {
          errorResponse['message'] = e.response!.data.toString();
        }
      }

      return errorResponse;
    } catch (e) {
      print('💥 Request failed: $e');
      return {'success': false, 'error': e.toString(), 'statusCode': 500};
    }
  }

  // ================ ПОСТЫ (ПОЛНЫЙ КОМПЛЕКТ) ================

  // 1. Получить ленту
  Future<ApiResponse<List<FeedPost>>> getFeed({
    int limit = 20,
    int offset = 0,
    String category = 'all',
    String sortBy = 'newest',
  }) async {
    final response = await sendRequest(
      method: 'GET',
      endpoint: '/feed',
      queryParams: {
        'limit': limit,
        'offset': offset,
        'category': category,
        'sort_by': sortBy,
      },
    );

    return _parseFeedResponse(response);
  }

  // 2. Получить конкретный пост
  Future<ApiResponse<FeedPost>> getPostById({required String postId}) async {
    try {
      print('🎯 Getting post by ID: $postId');

      final response = await sendRequest(
        method: 'GET',
        endpoint: '/feed/posts/$postId',
      );

      return _parsePostResponse(response);
    } catch (e) {
      print('❌ Error getting post by ID: $e');
      return ApiResponse<FeedPost>(
        data: null,
        error: e.toString(),
        statusCode: 500,
        success: false,
        message: 'Ошибка получения поста',
      );
    }
  }

  // 3. Создать пост
  Future<ApiResponse<FeedPost>> createPost({
    required String content,
    String? title,
    List<File>? localImages,
    List<String>? existingImageUrls,
    List<String> hashtags = const [],
    String visibility = 'public',
    ProgressCallback? onUploadProgress,
  }) async {
    try {
      List<String> allImageUrls = [...?existingImageUrls];
      List<Map<String, dynamic>> uploadedImagesData = [];

      if (localImages != null && localImages.isNotEmpty) {
        print('📤 Uploading ${localImages.length} local images...');

        if (ScreenConstants.isWeb) {
          print(
            '⚠️ На вебе локальные файлы не поддерживаются, используйте URL изображений',
          );
          return ApiResponse<FeedPost>(
            data: null,
            error:
                'На вебе загрузка локальных файлов не поддерживается. Используйте URL изображений.',
            statusCode: 400,
            success: false,
            message: 'Используйте URL изображений',
          );
        }

        onUploadProgress?.call(0, localImages.length);

        for (int i = 0; i < localImages.length; i++) {
          final imageFile = localImages[i];
          onUploadProgress?.call(i, localImages.length);

          try {
            final uploadResult = await uploadSingleImage(imageFile);

            if (uploadResult['success'] == true &&
                uploadResult['data'] != null) {
              final imageData = uploadResult['data'] as Map<String, dynamic>;
              allImageUrls.add(imageData['url'] as String);
              uploadedImagesData.add(imageData);
              print(
                '✅ Local image ${i + 1}/${localImages.length} uploaded: ${imageData['url']}',
              );
            } else {
              print(
                '❌ Failed to upload local image ${i + 1}: ${uploadResult['error']}',
              );
              throw Exception(
                'Ошибка загрузки изображения ${i + 1}: ${uploadResult['error']}',
              );
            }
          } catch (e) {
            print('❌ Error uploading local image ${i + 1}: $e');
            throw Exception(
              'Ошибка загрузки изображения ${i + 1}: ${e.toString()}',
            );
          }
        }

        onUploadProgress?.call(localImages.length, localImages.length);
      }

      print('🎯 Creating post with ${allImageUrls.length} images...');

      final response = await sendRequest(
        method: 'POST',
        endpoint: '/feed',
        data: {
          'content': content,
          if (title != null) 'title': title,
          'media_urls': allImageUrls,
          'hashtags': hashtags,
          'visibility': visibility,
        },
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'] as Map<String, dynamic>;
        final postData = data['post'] as Map<String, dynamic>;

        if (uploadedImagesData.isNotEmpty) {
          postData['uploaded_images_data'] = uploadedImagesData;
        }

        final post = FeedPost.fromJson(postData);

        return ApiResponse<FeedPost>(
          data: post,
          error: null,
          statusCode: response['statusCode'] ?? 201,
          success: true,
          message: response['message']?.toString(),
        );
      }

      return ApiResponse<FeedPost>(
        data: null,
        error: response['error']?.toString() ?? 'Failed to create post',
        statusCode: response['statusCode'] ?? 500,
        success: false,
        message: response['message']?.toString(),
      );
    } catch (e) {
      print('❌ Create post error: $e');
      return ApiResponse<FeedPost>(
        data: null,
        error: e.toString(),
        statusCode: 500,
        success: false,
        message: 'Ошибка создания поста',
      );
    }
  }

  // 4. Обновить пост
  Future<ApiResponse<FeedPost>> updatePost({
    required String postId,
    String? title,
    String? content,
    List<String>? mediaUrls,
    List<String>? hashtags,
    String? visibility,
  }) async {
    try {
      print('🎯 Updating post: $postId');

      final response = await sendRequest(
        method: 'PUT',
        endpoint: '/feed/posts/$postId',
        data: {
          if (title != null) 'title': title,
          if (content != null) 'content': content,
          if (mediaUrls != null) 'media_urls': mediaUrls,
          if (hashtags != null) 'hashtags': hashtags,
          if (visibility != null) 'visibility': visibility,
        },
      );

      return _parsePostResponse(response);
    } catch (e) {
      print('❌ Error updating post: $e');
      return ApiResponse<FeedPost>(
        data: null,
        error: e.toString(),
        statusCode: 500,
        success: false,
        message: 'Ошибка обновления поста',
      );
    }
  }

  // 5. Удалить пост
  Future<ApiResponse<Map<String, dynamic>>> deletePost({
    required String postId,
  }) async {
    try {
      print('🎯 Deleting post: $postId');

      final response = await sendRequest(
        method: 'DELETE',
        endpoint: '/feed/posts/$postId',
      );

      return _parseGenericResponse(response);
    } catch (e) {
      print('❌ Error deleting post: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: e.toString(),
        statusCode: 500,
        success: false,
        message: 'Ошибка удаления поста',
      );
    }
  }

  // 6. Лайк/анлайк поста
  // 6. Лайк/анлайк поста
  Future<ApiResponse<Map<String, dynamic>>> likePost({
    required String postId,
    String action = 'toggle',
  }) async {
    try {
      print('🎯 Liking/unliking post: $postId, action: $action');

      final response = await sendRequest(
        method: 'POST',
        endpoint: '/feed/like',
        data: {
          'post_id': postId,
          // Используем post_id с подчеркиванием, а не camelCase
          'action': action,
        },
      );

      print('📥 Like response: ${response['success']}');

      if (response['success'] == true) {
        print('✅ Like toggled successfully');

        return ApiResponse<Map<String, dynamic>>(
          data: response,
          success: true,
          message: response['message']?.toString(),
          statusCode: response['statusCode'] ?? 200,
        );
      }

      print('❌ Like failed: ${response['error']}');

      // Обрабатываем возможные ошибки сервера
      if (response['error'] != null &&
          response['error'].toString().contains('Unknown name: \$post_id')) {
        print(
          '⚠️ Server expects different parameter name. Trying alternative...',
        );

        // Попробуем с другим именем параметра
        final altResponse = await sendRequest(
          method: 'POST',
          endpoint: '/feed/like',
          data: {
            'postId': postId, // camelCase
            'action': action,
          },
        );

        if (altResponse['success'] == true) {
          print('✅ Like toggled successfully with camelCase parameter');
          return ApiResponse<Map<String, dynamic>>(
            data: altResponse,
            success: true,
            message: altResponse['message']?.toString(),
            statusCode: altResponse['statusCode'] ?? 200,
          );
        }
      }

      return ApiResponse<Map<String, dynamic>>(
        data: null,
        success: false,
        error: response['error']?.toString() ?? 'Failed to toggle like',
        message: response['message']?.toString(),
        statusCode: response['statusCode'] ?? 500,
      );
    } catch (e) {
      print('❌ Error in likePost: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        success: false,
        error: e.toString(),
        message: 'Ошибка лайка поста',
        statusCode: 500,
      );
    }
  }

  // ================ РЕПОСТЫ (ПОЛНЫЙ КОМПЛЕКТ) ================

  // 7. Создать репост
  Future<ApiResponse<FeedPost>> createRepost({
    required String originalPostId,
    String? comment,
    bool showOriginal = true,
    List<String>? hashtags,
  }) async {
    try {
      print('🎯 Creating repost for post $originalPostId');

      final response = await sendRequest(
        method: 'POST',
        endpoint: '/feed/repost',
        data: {
          'original_post_id': originalPostId,
          if (comment != null && comment.isNotEmpty) 'comment': comment,
          'show_original': showOriginal,
          if (hashtags != null && hashtags.isNotEmpty) 'hashtags': hashtags,
        },
      );

      print('📥 Repost response status: ${response['success']}');

      if (response['success'] == true) {
        dynamic postData;

        if (response.containsKey('data')) {
          final data = response['data'];
          if (data is Map && data.containsKey('post')) {
            postData = data['post'];
            print('✅ Found post in response[\'data\'][\'post\']');
          } else if (data is Map) {
            postData = data;
            print('✅ Using response[\'data\'] as post data');
          }
        } else if (response.containsKey('post')) {
          postData = response['post'];
          print('✅ Found post in response[\'post\']');
        }

        if (postData != null) {
          Map<String, dynamic> postDataMap;
          if (postData is Map<String, dynamic>) {
            postDataMap = postData;
          } else if (postData is Map) {
            postDataMap = Map<String, dynamic>.from(
              postData.cast<String, dynamic>(),
            );
          } else {
            throw Exception('Неправильный формат данных поста');
          }

          print('📋 Post data keys: ${postDataMap.keys.toList()}');

          final cleanedPostDataMap = _cleanUtf8Data(postDataMap);
          final post = FeedPost.fromJson(cleanedPostDataMap);

          print('✅ Repost created successfully!');
          print('✅ ID: ${post.id}');
          print('✅ Is repost: ${post.isRepost}');

          return ApiResponse<FeedPost>(
            data: post,
            success: true,
            message: response['message']?.toString(),
            statusCode: response['statusCode'] ?? 200,
          );
        } else {
          print('❌ No post data found in response');
          throw Exception('Не удалось получить данные поста из ответа сервера');
        }
      } else {
        print('❌ Repost failed: ${response['error']}');
        return ApiResponse<FeedPost>(
          data: null,
          success: false,
          error: response['error']?.toString() ?? 'Unknown error',
          message: response['message']?.toString(),
          statusCode: response['statusCode'] ?? 500,
        );
      }
    } catch (e) {
      print('❌ Error creating repost: $e');
      return ApiResponse<FeedPost>(
        data: null,
        success: false,
        error: e.toString(),
        message: 'Ошибка создания репоста',
        statusCode: 500,
      );
    }
  }

  // 8. Получить репосты поста
  Future<ApiResponse<List<FeedPost>>> getReposts({
    required String postId,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('🎯 Getting reposts for post: $postId');

      final response = await sendRequest(
        method: 'GET',
        endpoint: '/feed/reposts',
        queryParams: {'post_id': postId, 'limit': limit, 'offset': offset},
      );

      return _parseFeedResponse(response);
    } catch (e) {
      print('❌ Error getting reposts: $e');
      return ApiResponse<List<FeedPost>>(
        data: [],
        error: e.toString(),
        statusCode: 500,
        success: false,
        message: 'Ошибка получения репостов',
      );
    }
  }

  // ================ КОММЕНТАРИИ (ПОЛНЫЙ КОМПЛЕКТ) ================

  // 9. Получить комментарии поста
  Future<ApiResponse<List<Map<String, dynamic>>>> getComments({
    required String postId,
    int limit = 50,
    int offset = 0,
    String? parentCommentId,
  }) async {
    final response = await sendRequest(
      method: 'GET',
      endpoint: '/feed/comments',
      queryParams: {
        'post_id': postId,
        'limit': limit,
        'offset': offset,
        if (parentCommentId != null) 'parent_comment_id': parentCommentId,
      },
    );

    return _parseListResponse(response, 'comments');
  }

  // 10. Создать комментарий
  Future<ApiResponse<Map<String, dynamic>>> createComment({
    required String postId,
    required String content,
    String? parentCommentId,
  }) async {
    final response = await sendRequest(
      method: 'POST',
      endpoint: '/feed/comments',
      data: {
        'post_id': postId,
        'content': content,
        if (parentCommentId != null) 'parent_comment_id': parentCommentId,
      },
    );

    if (response['success'] == true && response['data'] != null) {
      final data = response['data'] as Map<String, dynamic>;
      final commentData = data['comment'] as Map<String, dynamic>;

      return ApiResponse<Map<String, dynamic>>(
        data: commentData,
        error: null,
        statusCode: response['statusCode'] ?? 201,
        success: true,
        message: response['message']?.toString(),
      );
    }

    return ApiResponse<Map<String, dynamic>>(
      data: null,
      error: response['error']?.toString() ?? 'Failed to create comment',
      statusCode: response['statusCode'] ?? 500,
      success: false,
      message: response['message']?.toString(),
    );
  }

  // 11. Получить ответы на комментарий
  // 11. Получить ответы на комментарий
  Future<ApiResponse<List<Map<String, dynamic>>>> getCommentReplies({
    required String commentId,
    required String postId, // ✅ ДОБАВИЛИ postId
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('🎯 Getting replies for comment: $commentId in post: $postId');

      final response = await sendRequest(
        method: 'GET',
        endpoint: '/feed/comments',
        queryParams: {
          'parent_comment_id': commentId,
          'post_id': postId, // ✅ ДОБАВИЛИ post_id
          'limit': limit,
          'offset': offset,
        },
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'] as Map<String, dynamic>;
        final commentsData = data['comments'] as List<dynamic>? ?? [];

        final comments = commentsData
            .map((json) => json as Map<String, dynamic>)
            .toList();

        return ApiResponse<List<Map<String, dynamic>>>(
          data: comments,
          success: true,
          message: response['message']?.toString(),
          statusCode: response['statusCode'] ?? 200,
        );
      }

      return ApiResponse<List<Map<String, dynamic>>>(
        data: [],
        success: false,
        error: response['error']?.toString() ?? 'Failed to get replies',
        message: response['message']?.toString(),
        statusCode: response['statusCode'] ?? 500,
      );
    } catch (e) {
      print('❌ Error getting comment replies: $e');
      return ApiResponse<List<Map<String, dynamic>>>(
        data: [],
        success: false,
        error: e.toString(),
        message: 'Ошибка получения ответов',
        statusCode: 500,
      );
    }
  }

  // 12. Лайк/анлайк комментария
  Future<ApiResponse<Map<String, dynamic>>> likeComment({
    required String commentId,
    String action = 'toggle',
  }) async {
    try {
      print('🎯 Liking/unliking comment: $commentId');

      final response = await sendRequest(
        method: 'POST',
        endpoint: '/feed/comments/like',
        data: {'comment_id': commentId, 'action': action},
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'] as Map<String, dynamic>;

        return ApiResponse<Map<String, dynamic>>(
          data: data,
          success: true,
          message: response['message']?.toString(),
          statusCode: response['statusCode'] ?? 200,
        );
      }

      return ApiResponse<Map<String, dynamic>>(
        data: null,
        success: false,
        error: response['error']?.toString() ?? 'Failed to like comment',
        message: response['message']?.toString(),
        statusCode: response['statusCode'] ?? 500,
      );
    } catch (e) {
      print('❌ Error liking comment: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        success: false,
        error: e.toString(),
        message: 'Ошибка лайка комментария',
        statusCode: 500,
      );
    }
  }

  // ================ ЗАКЛАДКИ (ПОЛНЫЙ КОМПЛЕКТ) ================

  // 13. Добавить/удалить закладку
  Future<ApiResponse<Map<String, dynamic>>> toggleBookmark({
    required String postId,
    String action = 'toggle',
    String folder = 'general',
    String notes = '',
  }) async {
    final response = await sendRequest(
      method: 'POST',
      endpoint: '/feed/bookmark',
      data: {
        'post_id': postId,
        'action': action,
        'folder': folder,
        'notes': notes,
      },
    );

    return _parseGenericResponse(response);
  }

  // 14. Получить закладки пользователя
  Future<ApiResponse<List<FeedPost>>> getBookmarks({
    String? folder,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      print('🎯 Getting bookmarks');

      final response = await sendRequest(
        method: 'GET',
        endpoint: '/feed/bookmarks',
        queryParams: {
          if (folder != null) 'folder': folder,
          'limit': limit,
          'offset': offset,
        },
      );

      return _parseFeedResponse(response);
    } catch (e) {
      print('❌ Error getting bookmarks: $e');
      return ApiResponse<List<FeedPost>>(
        data: [],
        error: e.toString(),
        statusCode: 500,
        success: false,
        message: 'Ошибка получения закладок',
      );
    }
  }

  // ================ ПОДПИСКИ (ПОЛНЫЙ КОМПЛЕКТ) ================

  // 15. Подписаться/отписаться
  Future<ApiResponse<Map<String, dynamic>>> toggleFollow({
    required String userId, // ✅ Исправлено: targetUserId -> userId
    String action = 'toggle',
  }) async {
    try {
      print('🎯 Following/unfollowing user: $userId');

      final response = await sendRequest(
        method: 'POST',
        endpoint: '/feed/follow',
        data: {
          'user_id': userId, // ✅ Правильный параметр
          'action': action,
        },
      );

      return _parseGenericResponse(response);
    } catch (e) {
      print('❌ Error toggling follow: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: e.toString(),
        statusCode: 500,
        success: false,
        message: 'Ошибка подписки/отписки',
      );
    }
  }

  // 16. Получить подписчиков/подписки
  Future<ApiResponse<List<Map<String, dynamic>>>> getFollowers({
    required String userId,
    String mode = 'followers',
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('🎯 Getting $mode for user: $userId');

      final response = await sendRequest(
        method: 'GET',
        endpoint: '/feed/followers',
        queryParams: {
          'user_id': userId,
          'mode': mode,
          'limit': limit,
          'offset': offset,
        },
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'] as Map<String, dynamic>;
        final usersData = data['users'] as List<dynamic>? ?? [];

        final users = usersData
            .map((json) => json as Map<String, dynamic>)
            .toList();

        return ApiResponse<List<Map<String, dynamic>>>(
          data: users,
          error: null,
          statusCode: response['statusCode'] ?? 200,
          success: true,
          message: response['message']?.toString(),
          total: (data['pagination']?['total'] as int?) ?? users.length,
          meta: data['pagination'],
        );
      }

      return ApiResponse<List<Map<String, dynamic>>>(
        data: [],
        error: response['error']?.toString() ?? 'Failed to get followers',
        statusCode: response['statusCode'] ?? 500,
        success: false,
        message: response['message']?.toString(),
      );
    } catch (e) {
      print('❌ Error getting followers: $e');
      return ApiResponse<List<Map<String, dynamic>>>(
        data: [],
        error: e.toString(),
        statusCode: 500,
        success: false,
        message: 'Ошибка получения подписчиков',
      );
    }
  }

  // ================ УВЕДОМЛЕНИЯ (ПОЛНЫЙ КОМПЛЕКТ) ================

  // ================ УВЕДОМЛЕНИЯ (ПОЛНЫЙ КОМПЛЕКТ) ================

  // 17. Получить уведомления (УЛУЧШЕННАЯ ВЕРСИЯ)
  Future<ApiResponse<List<FeedNotification>>> getNotifications({
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
  }) async {
    try {
      print(
        '📡 Requesting notifications: limit=$limit, offset=$offset, unreadOnly=$unreadOnly',
      );

      final response = await sendRequest(
        method: 'GET',
        endpoint: '/feed/notifications',
        queryParams: {
          'limit': limit.toString(),
          'offset': offset.toString(),
          'unread_only': unreadOnly.toString(),
        },
      );

      print('📥 Notifications API response status: ${response['success']}');

      // 🔥 ЛОГИРОВАНИЕ ОТВЕТА ДЛЯ ДЕБАГА
      print('📄 Response structure:');
      if (response['data'] != null && response['data'] is Map) {
        final data = response['data'] as Map<String, dynamic>;
        print('📊 Data keys: ${data.keys.toList()}');
        if (data.containsKey('notifications') &&
            data['notifications'] is List) {
          final notifications = data['notifications'] as List;
          print('📋 Found ${notifications.length} notifications');
          if (notifications.isNotEmpty) {
            print(
              '🔍 First notification keys: ${(notifications.first as Map).keys.toList()}',
            );
          }
        }
      }

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'] as Map<String, dynamic>;
        final notificationsData = data['notifications'] as List<dynamic>? ?? [];

        print('📊 Parsing ${notificationsData.length} notifications...');

        final notifications = <FeedNotification>[];
        for (var json in notificationsData) {
          try {
            if (json is Map<String, dynamic>) {
              print('🔍 Notification raw: $json');

              // 🔥 ДОБАВЛЯЕМ ДОПОЛНИТЕЛЬНУЮ ОБРАБОТКУ
              final processedJson = Map<String, dynamic>.from(json);

              // Если есть from_user_id, но нет from_user, создаем минимальный объект
              if (processedJson.containsKey('from_user_id') &&
                  !processedJson.containsKey('from_user')) {
                processedJson['from_user'] = {
                  'id': processedJson['from_user_id'],
                  'username': 'Пользователь',
                  'avatar_url': '',
                  'first_name': '',
                  'last_name': '',
                };
              }

              final notification = FeedNotification.fromJson(processedJson);
              if (notification.id.isNotEmpty) {
                notifications.add(notification);
                print(
                  '✅ Parsed notification: ${notification.id} - ${notification.message}',
                );
              } else {
                print('⚠️ Notification has empty ID');
              }
            } else {
              print('⚠️ Notification data is not a Map');
            }
          } catch (e) {
            print('❌ Error parsing notification: $e');
            print('❌ Notification data type: ${json.runtimeType}');
            if (json is Map) {
              print('❌ Notification data keys: ${json.keys.toList()}');
            }
          }
        }

        print('✅ Successfully parsed ${notifications.length} notifications');

        // 🔥 ПАРСИМ UNREAD COUNT
        int unreadCount = 0;
        if (data.containsKey('unread_count')) {
          unreadCount = (data['unread_count'] as int?) ?? 0;
          print('📊 Unread count from API: $unreadCount');
        } else {
          // Если нет в ответе, считаем сами
          unreadCount = notifications.where((n) => !n.isRead).length;
        }

        return ApiResponse<List<FeedNotification>>(
          data: notifications,
          error: null,
          statusCode: response['statusCode'] ?? 200,
          success: true,
          message: response['message']?.toString(),
          total: (data['pagination']?['total'] as int?) ?? notifications.length,
          meta: {
            ...?data['pagination'] as Map<String, dynamic>?,
            'unread_count': unreadCount,
          },
        );
      } else {
        print('❌ Failed to get notifications: ${response['error']}');
        print('❌ Full response: $response');

        return ApiResponse<List<FeedNotification>>(
          data: [],
          error: response['error']?.toString() ?? 'Failed to get notifications',
          statusCode: response['statusCode'] ?? 500,
          success: false,
          message: response['message']?.toString(),
        );
      }
    } catch (e) {
      print('❌ Exception in getNotifications: $e');
      print('❌ Stack trace: ${e.toString()}');

      return ApiResponse<List<FeedNotification>>(
        data: [],
        error: e.toString(),
        statusCode: 500,
        success: false,
        message: 'Ошибка получения уведомлений',
      );
    }
  }

  // 18. Получить количество непрочитанных уведомлений
  Future<ApiResponse<int>> getUnreadNotificationsCount() async {
    try {
      print('📡 Getting unread notifications count...');

      // 🔥 Используем существующий endpoint с минимальным лимитом
      final response = await sendRequest(
        method: 'GET',
        endpoint: '/feed/notifications',
        queryParams: {'limit': '1', 'offset': '0', 'unread_only': 'false'},
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'] as Map<String, dynamic>;

        // Вариант 1: Если API возвращает unread_count отдельно
        if (data.containsKey('unread_count')) {
          final unreadCount = (data['unread_count'] as int?) ?? 0;
          print('📊 Unread count from API: $unreadCount');

          return ApiResponse<int>(
            data: unreadCount,
            success: true,
            statusCode: response['statusCode'] ?? 200,
            message: response['message']?.toString(),
          );
        }

        // Вариант 2: Запрашиваем все уведомления и считаем
        final fullResponse = await getNotifications();
        if (fullResponse.success && fullResponse.data != null) {
          final unreadCount = fullResponse.data!.where((n) => !n.isRead).length;

          return ApiResponse<int>(
            data: unreadCount,
            success: true,
            statusCode: fullResponse.statusCode,
            message: 'Calculated from notifications',
          );
        }
      }

      print('❌ Failed to get unread count: ${response['error']}');
      return ApiResponse<int>(
        data: 0,
        success: false,
        error: response['error']?.toString() ?? 'Failed to get unread count',
        statusCode: response['statusCode'] ?? 500,
      );
    } catch (e) {
      print('❌ Error getting unread count: $e');
      return ApiResponse<int>(
        data: 0,
        success: false,
        error: e.toString(),
        statusCode: 500,
      );
    }
  }

  // 19. Отметить уведомления прочитанными (ОСНОВНОЙ МЕТОД)
  Future<ApiResponse<Map<String, dynamic>>> markNotificationsAsRead({
    String? notificationId,
    bool markAll = false,
  }) async {
    try {
      print('📝 Marking notifications as read: ${notificationId ?? 'ALL'}');

      final Map<String, dynamic> requestData = {'mark_all': markAll};

      if (notificationId != null && notificationId.isNotEmpty) {
        requestData['notification_id'] = notificationId;
      }

      final response = await sendRequest(
        method: 'POST',
        endpoint: '/feed/notifications/read',
        data: requestData,
      );

      if (response['success'] == true) {
        print('✅ Notifications marked as read successfully');

        return ApiResponse<Map<String, dynamic>>(
          data: response,
          success: true,
          message:
              response['message']?.toString() ??
              'Уведомления отмечены как прочитанные',
          statusCode: response['statusCode'] ?? 200,
        );
      }

      print('❌ Failed to mark notifications as read: ${response['error']}');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        success: false,
        error:
            response['error']?.toString() ??
            'Failed to mark notifications as read',
        message: response['message']?.toString(),
        statusCode: response['statusCode'] ?? 500,
      );
    } catch (e) {
      print('❌ Error marking notifications as read: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: null,
        success: false,
        error: e.toString(),
        message: 'Ошибка отметки уведомлений как прочитанных',
        statusCode: 500,
      );
    }
  }

  // 20. Отметить одно уведомление прочитанным (УДОБНЫЙ ВРАППЕР)
  Future<ApiResponse<Map<String, dynamic>>> markSingleNotificationAsRead(
    String notificationId,
  ) async {
    return markNotificationsAsRead(
      notificationId: notificationId,
      markAll: false,
    );
  }

  // 21. Отметить все уведомления прочитанными (УДОБНЫЙ ВРАППЕР)
  Future<ApiResponse<Map<String, dynamic>>> markAllNotificationsAsRead() async {
    return markNotificationsAsRead(notificationId: null, markAll: true);
  }

  // 22. Получить уведомления по типу (ФИЛЬТРАЦИЯ НА КЛИЕНТЕ)
  Future<ApiResponse<List<FeedNotification>>> getNotificationsByType({
    required String
    type, // 'like', 'comment', 'comment_reply', 'repost', 'follow'
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
  }) async {
    try {
      print('📡 Getting notifications by type: $type');

      final response = await getNotifications(
        limit: limit,
        offset: offset,
        unreadOnly: unreadOnly,
      );

      if (response.success && response.data != null) {
        final filteredNotifications = response.data!
            .where((notification) => notification.type == type)
            .toList();

        return ApiResponse<List<FeedNotification>>(
          data: filteredNotifications,
          success: true,
          message:
              'Found ${filteredNotifications.length} notifications of type $type',
          statusCode: response.statusCode,
          total: filteredNotifications.length,
          meta: response.meta,
        );
      }

      return response;
    } catch (e) {
      print('❌ Error getting notifications by type: $e');
      return ApiResponse<List<FeedNotification>>(
        data: [],
        success: false,
        error: e.toString(),
        message: 'Ошибка получения уведомлений по типу',
        statusCode: 500,
      );
    }
  }

  // 23. Получить только лайки (УДОБНЫЙ ВРАППЕР)
  Future<ApiResponse<List<FeedNotification>>> getLikeNotifications({
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
  }) async {
    return getNotificationsByType(
      type: 'like',
      limit: limit,
      offset: offset,
      unreadOnly: unreadOnly,
    );
  }

  // 24. Получить только комментарии (УДОБНЫЙ ВРАППЕР)
  Future<ApiResponse<List<FeedNotification>>> getCommentNotifications({
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
  }) async {
    return getNotificationsByType(
      type: 'comment',
      limit: limit,
      offset: offset,
      unreadOnly: unreadOnly,
    );
  }

  // 25. Получить только ответы на комментарии (УДОБНЫЙ ВРАППЕР)
  Future<ApiResponse<List<FeedNotification>>> getCommentReplyNotifications({
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
  }) async {
    return getNotificationsByType(
      type: 'comment_reply',
      limit: limit,
      offset: offset,
      unreadOnly: unreadOnly,
    );
  }

  // 26. Получить только репосты (УДОБНЫЙ ВРАППЕР)
  Future<ApiResponse<List<FeedNotification>>> getRepostNotifications({
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
  }) async {
    return getNotificationsByType(
      type: 'repost',
      limit: limit,
      offset: offset,
      unreadOnly: unreadOnly,
    );
  }

  // 27. Получить только подписки (УДОБНЫЙ ВРАППЕР)
  Future<ApiResponse<List<FeedNotification>>> getFollowNotifications({
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
  }) async {
    return getNotificationsByType(
      type: 'follow',
      limit: limit,
      offset: offset,
      unreadOnly: unreadOnly,
    );
  }

  // 28. Получить статистику по уведомлениям
  Future<ApiResponse<Map<String, dynamic>>> getNotificationsStats() async {
    try {
      print('📊 Getting notifications statistics...');

      final response = await getNotifications(
        limit: 1000,
      ); // Большой лимит для статистики

      if (response.success && response.data != null) {
        final notifications = response.data!;

        final total = notifications.length;
        final unread = notifications.where((n) => !n.isRead).length;

        // Статистика по типам
        final typeStats = <String, Map<String, int>>{};
        for (final type in [
          'like',
          'comment',
          'comment_reply',
          'repost',
          'follow',
        ]) {
          final typeNotifications = notifications
              .where((n) => n.type == type)
              .toList();
          final typeUnread = typeNotifications.where((n) => !n.isRead).length;

          typeStats[type] = {
            'total': typeNotifications.length,
            'unread': typeUnread,
          };
        }

        // По дням (последние 7 дней)
        final now = DateTime.now();
        final dailyStats = <String, int>{};
        for (int i = 0; i < 7; i++) {
          final date = now.subtract(Duration(days: i));
          final dateKey = '${date.year}-${date.month}-${date.day}';

          final dayNotifications = notifications.where((n) {
            final notifDate = n.createdAt;
            return notifDate.year == date.year &&
                notifDate.month == date.month &&
                notifDate.day == date.day;
          }).length;

          dailyStats[dateKey] = dayNotifications;
        }

        final stats = {
          'total': total,
          'unread': unread,
          'read': total - unread,
          'unread_percentage': total > 0 ? (unread / total * 100).round() : 0,
          'by_type': typeStats,
          'by_day': dailyStats,
          'last_updated': DateTime.now().toIso8601String(),
        };

        print('📊 Notifications stats: Total=$total, Unread=$unread');

        return ApiResponse<Map<String, dynamic>>(
          data: stats,
          success: true,
          message: 'Statistics loaded',
          statusCode: 200,
        );
      }

      return ApiResponse<Map<String, dynamic>>(
        data: {
          'total': 0,
          'unread': 0,
          'read': 0,
          'unread_percentage': 0,
          'by_type': {},
          'by_day': {},
          'last_updated': DateTime.now().toIso8601String(),
        },
        success: false,
        error: response.error,
        message: 'Failed to load notifications for statistics',
        statusCode: response.statusCode,
      );
    } catch (e) {
      print('❌ Error getting notifications stats: $e');
      return ApiResponse<Map<String, dynamic>>(
        data: {
          'total': 0,
          'unread': 0,
          'read': 0,
          'unread_percentage': 0,
          'by_type': {},
          'by_day': {},
          'last_updated': DateTime.now().toIso8601String(),
        },
        success: false,
        error: e.toString(),
        message: 'Ошибка получения статистики уведомлений',
        statusCode: 500,
      );
    }
  }

  // 29. Проверить новые уведомления (для WebSocket/polling)
  Future<ApiResponse<List<FeedNotification>>> checkNewNotifications({
    required DateTime lastCheck,
  }) async {
    try {
      print('🔄 Checking for new notifications since $lastCheck');

      final response = await getNotifications();

      if (response.success && response.data != null) {
        final newNotifications = response.data!
            .where((notification) => notification.createdAt.isAfter(lastCheck))
            .toList();

        print('🔔 Found ${newNotifications.length} new notifications');

        return ApiResponse<List<FeedNotification>>(
          data: newNotifications,
          success: true,
          message: 'Found ${newNotifications.length} new notifications',
          statusCode: 200,
          total: newNotifications.length,
        );
      }

      return ApiResponse<List<FeedNotification>>(
        data: [],
        success: false,
        error: response.error,
        message: 'Failed to check for new notifications',
        statusCode: response.statusCode,
      );
    } catch (e) {
      print('❌ Error checking new notifications: $e');
      return ApiResponse<List<FeedNotification>>(
        data: [],
        success: false,
        error: e.toString(),
        message: 'Ошибка проверки новых уведомлений',
        statusCode: 500,
      );
    }
  }

  // 30. Удобный враппер для тестирования
  Future<void> testNotificationsAPI() async {
    print('🧪 ===== TESTING NOTIFICATIONS API =====');

    try {
      // Тест 1: Получить уведомления
      print('\n🧪 Test 1: Getting notifications...');
      final notifications = await getNotifications(limit: 5);

      if (notifications.success) {
        print(
          '✅ Test 1 PASSED: Got ${notifications.data?.length ?? 0} notifications',
        );
      } else {
        print('❌ Test 1 FAILED: ${notifications.error}');
      }

      // Тест 2: Получить количество непрочитанных
      print('\n🧪 Test 2: Getting unread count...');
      final unreadCount = await getUnreadNotificationsCount();

      if (unreadCount.success) {
        print('✅ Test 2 PASSED: Unread count = ${unreadCount.data}');
      } else {
        print('❌ Test 2 FAILED: ${unreadCount.error}');
      }

      // Тест 3: Если есть уведомления, пометить одно как прочитанное
      if (notifications.success &&
          notifications.data != null &&
          notifications.data!.isNotEmpty) {
        print('\n🧪 Test 3: Marking first notification as read...');
        final firstNotification = notifications.data!.first;

        final markRead = await markSingleNotificationAsRead(
          firstNotification.id,
        );

        if (markRead.success) {
          print('✅ Test 3 PASSED: Notification marked as read');
        } else {
          print('❌ Test 3 FAILED: ${markRead.error}');
        }
      }

      // Тест 4: Получить статистику
      print('\n🧪 Test 4: Getting notifications statistics...');
      final stats = await getNotificationsStats();

      if (stats.success) {
        print('✅ Test 4 PASSED: Stats loaded');
        print('📊 Total: ${stats.data?['total']}');
        print('📊 Unread: ${stats.data?['unread']}');
      } else {
        print('❌ Test 4 FAILED: ${stats.error}');
      }

      print('\n🧪 ===== ALL TESTS COMPLETED =====');
    } catch (e) {
      print('❌ Test suite FAILED with exception: $e');
    }
  }

  // ================ ХЕШТЕГИ И ПОИСК ================

  // 20. Получить трендовые хештеги
  Future<ApiResponse<List<Hashtag>>> getTrendingHashtags({
    String period = 'daily',
  }) async {
    try {
      final response = await sendRequest(
        method: 'GET',
        endpoint: '/feed/trending',
        queryParams: {'period': period},
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'] as Map<String, dynamic>;
        final hashtagsData = data['trending_hashtags'] as List<dynamic>? ?? [];

        final hashtags = hashtagsData.map((x) => Hashtag.fromJson(x)).toList();

        return ApiResponse<List<Hashtag>>(
          data: hashtags,
          success: true,
          message: response['message']?.toString(),
          statusCode: response['statusCode'] ?? 200,
        );
      } else {
        return ApiResponse<List<Hashtag>>(
          data: [],
          success: false,
          error: response['error']?.toString(),
          message: response['message']?.toString(),
          statusCode: response['statusCode'] ?? 500,
        );
      }
    } catch (e) {
      print('❌ Error getting trending hashtags: $e');
      return ApiResponse<List<Hashtag>>(
        data: [],
        success: false,
        error: e.toString(),
        message: 'Ошибка получения популярных хештегов',
        statusCode: 500,
      );
    }
  }

  // 21. Получить посты по хештегу
  Future<ApiResponse<List<FeedPost>>> getPostsByHashtag({
    required String hashtag,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await sendRequest(
        method: 'GET',
        endpoint: '/feed/hashtag/$hashtag',
        queryParams: {'limit': limit.toString(), 'offset': offset.toString()},
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'] as Map<String, dynamic>;
        final postsData = data['posts'] as List<dynamic>? ?? [];

        final posts = postsData.map((x) => FeedPost.fromJson(x)).toList();

        return ApiResponse<List<FeedPost>>(
          data: posts,
          success: true,
          message: response['message']?.toString(),
          statusCode: response['statusCode'] ?? 200,
        );
      } else {
        return ApiResponse<List<FeedPost>>(
          data: [],
          success: false,
          error: response['error']?.toString(),
          message: response['message']?.toString(),
          statusCode: response['statusCode'] ?? 500,
        );
      }
    } catch (e) {
      print('❌ Error getting posts by hashtag: $e');
      return ApiResponse<List<FeedPost>>(
        data: [],
        success: false,
        error: e.toString(),
        message: 'Ошибка получения постов по хештегу',
        statusCode: 500,
      );
    }
  }

  // 22. Поиск
  Future<ApiResponse<Map<String, dynamic>>> search({
    required String query,
    String type = 'posts',
    int limit = 20,
    int offset = 0,
  }) async {
    final response = await sendRequest(
      method: 'GET',
      endpoint: '/feed/search',
      queryParams: {'q': query, 'type': type, 'limit': limit, 'offset': offset},
    );

    return _parseSearchResponse(response);
  }

  // ================ ПРОФИЛЬ ================

  // 23. Получить профиль пользователя
  Future<ApiResponse<UserProfile>> getUserProfile({
    required String userId,
  }) async {
    final response = await sendRequest(
      method: 'GET',
      endpoint: '/feed/profile',
      queryParams: {'user_id': userId},
    );

    if (response['success'] == true && response['data'] != null) {
      final data = response['data'] as Map<String, dynamic>;
      final profileData = data['user'] ?? data;

      final profile = UserProfile.fromJson(profileData);

      return ApiResponse<UserProfile>(
        data: profile,
        error: null,
        statusCode: response['statusCode'] ?? 200,
        success: true,
        message: response['message']?.toString(),
      );
    }

    return ApiResponse<UserProfile>(
      data: UserProfile.empty,
      error: response['error']?.toString() ?? 'Failed to get user profile',
      statusCode: response['statusCode'] ?? 500,
      success: false,
      message: response['message']?.toString(),
    );
  }

  // ================ ТРЕНДЫ ================

  // 24. Получить тренды
  Future<ApiResponse<Map<String, dynamic>>> getTrending({
    int limit = 10,
    String period = 'daily',
  }) async {
    final response = await sendRequest(
      method: 'GET',
      endpoint: '/feed/trending',
      queryParams: {'limit': limit, 'period': period},
    );

    return _parseTrendingResponse(response);
  }

  // ================ ИНФОРМАЦИЯ О API ================

  // 25. Получить информацию об API
  Future<ApiResponse<Map<String, dynamic>>> getApiInfo() async {
    final response = await sendRequest(method: 'GET', endpoint: '/');

    return _parseGenericResponse(response);
  }

  // ================ ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ================

  Map<String, dynamic> _cleanUtf8Data(Map<String, dynamic> data) {
    final cleanedData = <String, dynamic>{};

    data.forEach((key, value) {
      if (value is String) {
        try {
          final bytes = utf8.encode(value);
          final fixed = utf8.decode(bytes, allowMalformed: true);
          final cleaned = fixed.replaceAll(RegExp(r'�'), '').trim();
          cleanedData[key] = cleaned;
        } catch (e) {
          print('⚠️ UTF-8 clean error for key $key: $e');
          cleanedData[key] = value;
        }
      } else if (value is Map<String, dynamic>) {
        cleanedData[key] = _cleanUtf8Data(value);
      } else if (value is Map) {
        cleanedData[key] = _cleanUtf8Data(
          Map<String, dynamic>.from(value.cast<String, dynamic>()),
        );
      } else if (value is List) {
        cleanedData[key] = value.map((item) {
          if (item is String) {
            try {
              final bytes = utf8.encode(item);
              final fixed = utf8.decode(bytes, allowMalformed: true);
              return fixed.replaceAll(RegExp(r'�'), '').trim();
            } catch (e) {
              return item;
            }
          } else if (item is Map<String, dynamic>) {
            return _cleanUtf8Data(item);
          } else if (item is Map) {
            return _cleanUtf8Data(
              Map<String, dynamic>.from(item.cast<String, dynamic>()),
            );
          }
          return item;
        }).toList();
      } else {
        cleanedData[key] = value;
      }
    });

    return cleanedData;
  }

  ApiResponse<List<FeedPost>> _parseFeedResponse(
    Map<String, dynamic> response,
  ) {
    if (response['success'] == true && response['data'] != null) {
      final data = response['data'] as Map<String, dynamic>;
      final postsData = data['posts'] as List<dynamic>? ?? [];

      final posts = postsData.map((json) => FeedPost.fromJson(json)).toList();

      return ApiResponse<List<FeedPost>>(
        data: posts,
        error: null,
        statusCode: response['statusCode'] ?? 200,
        success: true,
        message: response['message']?.toString(),
        total: (data['pagination']?['total'] as int?) ?? posts.length,
        meta: data['pagination'],
      );
    }

    return ApiResponse<List<FeedPost>>(
      data: [],
      error: response['error']?.toString() ?? 'Failed to get feed',
      statusCode: response['statusCode'] ?? 500,
      success: false,
      message: response['message']?.toString(),
    );
  }

  ApiResponse<FeedPost> _parsePostResponse(Map<String, dynamic> response) {
    if (response['success'] == true && response['data'] != null) {
      final data = response['data'] as Map<String, dynamic>;
      final postData = data['post'] ?? data;

      final post = FeedPost.fromJson(postData);

      return ApiResponse<FeedPost>(
        data: post,
        error: null,
        statusCode: response['statusCode'] ?? 200,
        success: true,
        message: response['message']?.toString(),
      );
    }

    return ApiResponse<FeedPost>(
      data: null,
      error: response['error']?.toString() ?? 'Failed to get post',
      statusCode: response['statusCode'] ?? 500,
      success: false,
      message: response['message']?.toString(),
    );
  }

  ApiResponse<List<Map<String, dynamic>>> _parseListResponse(
    Map<String, dynamic> response,
    String key,
  ) {
    if (response['success'] == true && response['data'] != null) {
      final data = response['data'] as Map<String, dynamic>;
      final itemsData = data[key] as List<dynamic>? ?? [];

      final items = itemsData
          .map((json) => json as Map<String, dynamic>)
          .toList();

      return ApiResponse<List<Map<String, dynamic>>>(
        data: items,
        error: null,
        statusCode: response['statusCode'] ?? 200,
        success: true,
        message: response['message']?.toString(),
        total: (data['pagination']?['total'] as int?) ?? items.length,
        meta: data['pagination'],
      );
    }

    return ApiResponse<List<Map<String, dynamic>>>(
      data: [],
      error: response['error']?.toString() ?? 'Failed to get $key',
      statusCode: response['statusCode'] ?? 500,
      success: false,
      message: response['message']?.toString(),
    );
  }

  ApiResponse<Map<String, dynamic>> _parseGenericResponse(
    Map<String, dynamic> response,
  ) {
    if (response['success'] == true) {
      return ApiResponse<Map<String, dynamic>>(
        data: response,
        error: null,
        statusCode: response['statusCode'] ?? 200,
        success: true,
        message: response['message']?.toString(),
      );
    }

    return ApiResponse<Map<String, dynamic>>(
      data: null,
      error: response['error']?.toString() ?? 'Request failed',
      statusCode: response['statusCode'] ?? 500,
      success: false,
      message: response['message']?.toString(),
    );
  }

  ApiResponse<Map<String, dynamic>> _parseSearchResponse(
    Map<String, dynamic> response,
  ) {
    if (response['success'] == true && response['data'] != null) {
      final data = response['data'] as Map<String, dynamic>;

      final postsData = data['posts'] as List<dynamic>? ?? [];
      final usersData = data['users'] as List<dynamic>? ?? [];
      final hashtagsData = data['hashtags'] as List<dynamic>? ?? [];

      final posts = postsData.map((json) => FeedPost.fromJson(json)).toList();
      final users = usersData
          .map((json) => json as Map<String, dynamic>)
          .toList();
      final hashtags = hashtagsData
          .map((json) => Hashtag.fromJson(json))
          .toList();

      return ApiResponse<Map<String, dynamic>>(
        data: {
          'posts': posts,
          'users': users,
          'hashtags': hashtags,
          'total':
              data['total'] ?? (posts.length + users.length + hashtags.length),
        },
        error: null,
        statusCode: response['statusCode'] ?? 200,
        success: true,
        message: response['message']?.toString(),
      );
    }

    return ApiResponse<Map<String, dynamic>>(
      data: null,
      error: response['error']?.toString() ?? 'Search failed',
      statusCode: response['statusCode'] ?? 500,
      success: false,
      message: response['message']?.toString(),
    );
  }

  ApiResponse<Map<String, dynamic>> _parseTrendingResponse(
    Map<String, dynamic> response,
  ) {
    if (response['success'] == true && response['data'] != null) {
      final data = response['data'] as Map<String, dynamic>;

      final trendingHashtags =
          (data['trending_hashtags'] as List<dynamic>?)
              ?.map((json) => Hashtag.fromJson(json))
              .toList() ??
          [];

      final trendingPosts =
          (data['trending_posts'] as List<dynamic>?)
              ?.map((json) => FeedPost.fromJson(json))
              .toList() ??
          [];

      final trendingUsers = (data['trending_users'] as List<dynamic>?) ?? [];

      return ApiResponse<Map<String, dynamic>>(
        data: {
          'trending_hashtags': trendingHashtags,
          'trending_posts': trendingPosts,
          'trending_users': trendingUsers,
          'period': data['period'],
          'limit': data['limit'],
        },
        error: null,
        statusCode: response['statusCode'] ?? 200,
        success: true,
        message: response['message']?.toString(),
      );
    }

    return ApiResponse<Map<String, dynamic>>(
      data: null,
      error: response['error']?.toString() ?? 'Failed to get trending',
      statusCode: response['statusCode'] ?? 500,
      success: false,
      message: response['message']?.toString(),
    );
  }
}
