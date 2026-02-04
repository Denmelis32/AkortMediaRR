import 'dart:convert';
import 'dart:io';
import 'package:my_app/core/api/api_service_feed.dart';
import 'package:my_app/core/error/failures.dart';
import 'package:my_app/core/models/feed_models/hashtag.dart' as core_hashtag;
import 'package:my_app/core/models/feed_models/comment.dart' as core_comment;
import 'package:my_app/core/models/feed_models/notification.dart';
import 'package:my_app/core/utils/storage_manager.dart';
import 'package:my_app/features/feed/data/datasources/feed_local_data_source.dart';
import 'package:my_app/features/feed/data/datasources/feed_remote_data_source.dart';
import 'package:my_app/features/feed/data/models/feed_post_model.dart';
import 'package:my_app/features/feed/domain/entities/comment.dart'
    as entity_comment;
import 'package:my_app/features/feed/domain/entities/hashtag.dart'
    as entity_hashtag;
import 'package:my_app/features/feed/domain/entities/feed_post.dart'
    as entity_feed;
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

typedef ProgressCallback = void Function(int current, int total);

class FeedRepositoryImpl implements FeedRepository {
  final FeedRemoteDataSource remoteDataSource;
  final FeedLocalDataSource localDataSource;
  final StorageManager storageManager;

  FeedRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.storageManager,
  });

  // ========== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ДЛЯ isOwner ==========

  Future<String?> _getCurrentUserId() async {
    try {
      final currentUserId = await storageManager.getUserId();
      print('👤 FeedRepository: Current user ID: $currentUserId');
      return currentUserId;
    } catch (e) {
      print('⚠️ Error getting current user ID: $e');
      return null;
    }
  }

  entity_feed.FeedPost _updateEntityWithOwnerFlag(
    entity_feed.FeedPost entity,
    String? currentUserId,
  ) {
    try {
      // Проверяем, является ли текущий пользователь автором поста
      final authorId = entity.author['id']?.toString();
      final isOwner =
          currentUserId != null &&
          authorId != null &&
          currentUserId.toString() == authorId.toString();

      // Если флаг уже правильный, не обновляем
      if (entity.interactions['is_owner'] == isOwner) {
        return entity;
      }

      // Обновляем interactions
      final updatedInteractions = Map<String, dynamic>.from(
        entity.interactions,
      );
      updatedInteractions['is_owner'] = isOwner;

      print(
        '👑 Updated post ${entity.id}: isOwner = $isOwner (currentUserId: $currentUserId, authorId: $authorId)',
      );

      return entity.copyWith(interactions: updatedInteractions);
    } catch (e) {
      print('❌ Error updating owner flag: $e');
      return entity;
    }
  }

  // ========== ОСНОВНЫЕ МЕТОДЫ ==========

  @override
  Future<List<entity_feed.FeedPost>> getFeed({
    required int limit,
    required int offset,
    String category = 'all',
    String sortBy = 'newest',
    bool refresh = false,
  }) async {
    try {
      final currentUserId = await _getCurrentUserId();

      print('📥 REPOSITORY getFeed called:');
      print('   • limit: $limit');
      print('   • offset: $offset');
      print('   • category: $category');
      print('   • refresh: $refresh');

      // 🔥 ВАЖНОЕ ИСПРАВЛЕНИЕ: Всегда делаем запрос к серверу при подгрузке
      if (offset > 0) {
        print('🔁 Подгрузка постов (offset > 0). Запрашиваем у сервера...');

        final remotePosts = await remoteDataSource.getFeed(
          limit: limit,
          offset: offset,
          category: category,
          sortBy: sortBy,
        );

        final entities = remotePosts.map((model) {
          final entity = model.toEntity();
          return _updateEntityWithOwnerFlag(entity, currentUserId);
        }).toList();

        print('✅ Получено ${entities.length} постов с offset=$offset');
        return entities;
      }

      // Только для первой загрузки проверяем кэш
      if (!refresh) {
        final cachedFeed = await localDataSource.getCachedFeed();
        if (cachedFeed.isNotEmpty) {
          print(
            '📚 Используем кэшированную ленту: ${cachedFeed.length} постов',
          );
          return cachedFeed.map((model) {
            final entity = model.toEntity();
            return _updateEntityWithOwnerFlag(entity, currentUserId);
          }).toList();
        }
      }

      // Если refresh=true или кэш пустой, делаем запрос к серверу
      print('🌐 Запрашиваем ленту с сервера...');
      final remotePosts = await remoteDataSource.getFeed(
        limit: limit,
        offset: offset,
        category: category,
        sortBy: sortBy,
      );

      // Преобразуем в сущности
      final entities = remotePosts.map((model) {
        final entity = model.toEntity();
        return _updateEntityWithOwnerFlag(entity, currentUserId);
      }).toList();

      // Кэшируем только при первой загрузке
      if (offset == 0) {
        print('💾 Кэшируем ${remotePosts.length} постов');
        await localDataSource.cacheFeed(remotePosts);
      }

      print('✅ Всего получено: ${entities.length} постов');
      return entities;
    } catch (e) {
      print('❌ Ошибка в getFeed: $e');

      // При ошибке возвращаем кэш только для первой загрузки
      if (offset == 0) {
        final cachedFeed = await localDataSource.getCachedFeed();
        final currentUserId = await _getCurrentUserId();

        if (cachedFeed.isNotEmpty) {
          print('⚠️ Используем кэшированные данные из-за ошибки');
          return cachedFeed.map((model) {
            final entity = model.toEntity();
            return _updateEntityWithOwnerFlag(entity, currentUserId);
          }).toList();
        }
      }

      return [];
    }
  }

  @override
  Future<entity_feed.FeedPost> getPostById(String postId) async {
    try {
      final currentUserId = await _getCurrentUserId();
      print('🎯 Getting post by ID: $postId');

      final model = await remoteDataSource.getPostById(postId);
      final entity = model.toEntity();

      print(
        '📋 Post author ID: ${entity.author['id']}, current user ID: $currentUserId',
      );
      return _updateEntityWithOwnerFlag(entity, currentUserId);
    } catch (e) {
      print('❌ Error getting post by ID: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<entity_feed.FeedPost> createPost({
    required String content,
    String? title,
    List<File>? localImages,
    List<String>? existingImageUrls,
    List<String> hashtags = const [],
    String visibility = 'public',
    ProgressCallback? onUploadProgress,
  }) async {
    try {
      final currentUserId = await _getCurrentUserId();
      print('📝 Creating post as user: $currentUserId');

      final model = await remoteDataSource.createPost(
        content: content,
        title: title,
        localImages: localImages,
        existingImageUrls: existingImageUrls,
        hashtags: hashtags,
        visibility: visibility,
        onUploadProgress: onUploadProgress,
      );

      final entity = model.toEntity();
      // Пост, созданный текущим пользователем, должен иметь isOwner = true
      print('✅ Post created with ID: ${entity.id}');
      return _updateEntityWithOwnerFlag(entity, currentUserId);
    } catch (e) {
      print('❌ Error creating post: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<entity_feed.FeedPost> updatePost({
    required String postId,
    String? title,
    String? content,
    List<String>? mediaUrls,
    List<String>? hashtags,
    String? visibility,
  }) async {
    try {
      final currentUserId = await _getCurrentUserId();
      print('✏️ Updating post: $postId');

      final model = await remoteDataSource.updatePost(
        postId: postId,
        title: title,
        content: content,
        mediaUrls: mediaUrls,
        hashtags: hashtags,
        visibility: visibility,
      );

      final entity = model.toEntity();
      return _updateEntityWithOwnerFlag(entity, currentUserId);
    } catch (e) {
      print('❌ Error updating post: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> deletePost(String postId) async {
    try {
      print('🗑️ Deleting post: $postId');
      await remoteDataSource.deletePost(postId);
    } catch (e) {
      print('❌ Error deleting post: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> toggleLike(String postId) async {
    try {
      print('❤️ Toggling like for post: $postId');
      await remoteDataSource.toggleLike(postId);
    } catch (e) {
      print('❌ Error toggling like: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<entity_feed.FeedPost> createRepost({
    required String originalPostId,
    String? comment,
    bool showOriginal = true,
    List<String>? hashtags,
  }) async {
    try {
      final currentUserId = await _getCurrentUserId();
      print('🔄 Creating repost for post: $originalPostId');

      final model = await remoteDataSource.createRepost(
        originalPostId: originalPostId,
        comment: comment,
        showOriginal: showOriginal,
        hashtags: hashtags,
      );

      final entity = model.toEntity();
      // Репост, созданный текущим пользователем, должен иметь isOwner = true
      return _updateEntityWithOwnerFlag(entity, currentUserId);
    } catch (e) {
      print('❌ Error creating repost: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<List<entity_feed.FeedPost>> getReposts(String postId) async {
    try {
      final currentUserId = await _getCurrentUserId();
      print('📥 Getting reposts for post: $postId');

      final models = await remoteDataSource.getReposts(postId);

      return models.map((model) {
        final entity = model.toEntity();
        return _updateEntityWithOwnerFlag(entity, currentUserId);
      }).toList();
    } catch (e) {
      print('❌ Error getting reposts: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<List<entity_comment.Comment>> getComments({
    required String postId,
    int limit = 50,
    int offset = 0,
    String? parentCommentId,
  }) async {
    try {
      final currentUserId = await _getCurrentUserId();

      // Сначала проверяем локальный кэш (только для основных комментариев)
      if (parentCommentId == null) {
        final cachedComments = await localDataSource.getCachedComments(postId);
        if (cachedComments.isNotEmpty) {
          print('📚 Using cached comments for post $postId');
          return cachedComments
              .map(
                (coreComment) =>
                    _convertCoreCommentToEntity(coreComment, currentUserId),
              )
              .toList();
        }
      }

      // Получаем с сервера через ApiServiceFeed
      print('🌐 Fetching comments for post $postId from server...');
      final response = await ApiServiceFeed().getComments(
        postId: postId,
        limit: limit,
        offset: offset,
        parentCommentId: parentCommentId,
      );

      if (response.success && response.data != null) {
        List<Map<String, dynamic>> commentsData;

        if (response.data is List<Map<String, dynamic>>) {
          commentsData = response.data as List<Map<String, dynamic>>;
        } else if (response.data is List) {
          commentsData = (response.data as List).cast<Map<String, dynamic>>();
        } else {
          throw Exception('Invalid comments data format');
        }

        final coreComments = commentsData
            .map((json) => core_comment.Comment.fromJson(json))
            .toList();

        // Кэшируем только основные комментарии
        if (parentCommentId == null) {
          await localDataSource.cacheComments(postId, coreComments);
        }

        print('✅ Loaded ${coreComments.length} comments for post $postId');
        return coreComments
            .map(
              (coreComment) =>
                  _convertCoreCommentToEntity(coreComment, currentUserId),
            )
            .toList();
      }

      throw Exception(response.error ?? 'Failed to load comments');
    } catch (e) {
      print('❌ Error getting comments: $e');
      // При ошибке возвращаем кэш
      if (parentCommentId == null) {
        final currentUserId = await _getCurrentUserId();
        final cachedComments = await localDataSource.getCachedComments(postId);
        return cachedComments
            .map(
              (coreComment) =>
                  _convertCoreCommentToEntity(coreComment, currentUserId),
            )
            .toList();
      }
      return [];
    }
  }

  @override
  Future<entity_comment.Comment> createComment({
    required String postId,
    required String content,
    String? parentCommentId,
  }) async {
    try {
      final currentUserId = await _getCurrentUserId();
      print('💬 Creating comment for post $postId');

      final response = await ApiServiceFeed().createComment(
        postId: postId,
        content: content,
        parentCommentId: parentCommentId,
      );

      if (response.success && response.data != null) {
        Map<String, dynamic> commentData;

        if (response.data is Map<String, dynamic>) {
          commentData = response.data as Map<String, dynamic>;
        } else if (response.data is Map) {
          commentData = Map<String, dynamic>.from(response.data as Map);
        } else {
          throw Exception('Invalid comment data format');
        }

        final coreComment = core_comment.Comment.fromJson(commentData);
        final comment = _convertCoreCommentToEntity(coreComment, currentUserId);

        // Обновляем локальный кэш (только для основных комментариев)
        if (parentCommentId == null) {
          final currentComments = await localDataSource.getCachedComments(
            postId,
          );
          await localDataSource.cacheComments(postId, [
            coreComment,
            ...currentComments,
          ]);
        }

        print('✅ Comment created: ${comment.id}');
        return comment;
      }

      throw Exception(response.error ?? 'Failed to create comment');
    } catch (e) {
      print('❌ Error creating comment: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<entity_comment.Comment> toggleCommentLike({
    required String commentId,
    String action = 'toggle',
  }) async {
    try {
      final currentUserId = await _getCurrentUserId();
      print('🎯 Toggling comment like for $commentId');

      final response = await ApiServiceFeed().likeComment(
        commentId: commentId,
        action: action,
      );

      print('📥 Repository: API response success: ${response.success}');

      if (response.success) {
        Map<String, dynamic> commentData;

        if (response.data != null && response.data is Map) {
          final Map<String, dynamic> data =
              response.data as Map<String, dynamic>;

          print('📥 Repository: Response keys: ${data.keys.toList()}');

          // Обрабатываем новый формат ответа API
          if (data.containsKey('comment_id') &&
              data.containsKey('likes_count')) {
            // Формат: {"comment_id":"...", "liked":false, "likes_count":1, "action":"toggle"}
            commentData = {
              'id': data['comment_id'],
              'likes_count': data['likes_count'],
              'is_liked': data['liked'] ?? false,
              'action': data['action'] ?? 'toggle',
              'post_id': '',
              'user_id': '',
              'content': '',
              'created_at': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String(),
              'replies_count': 0,
              'is_owner': false,
              'author': {
                'id': '',
                'username': 'Пользователь',
                'avatar_url': '',
                'first_name': '',
                'last_name': '',
              },
            };
            print(
              '✅ Repository: Using new API format (comment_id + likes_count)',
            );
          }
          // Старый формат: полный объект комментария
          else if (data.containsKey('comment') && data['comment'] is Map) {
            commentData = Map<String, dynamic>.from(data['comment'] as Map);
            print('✅ Repository: Found comment in response.data[\'comment\']');
          } else if (data.containsKey('id') &&
              data.containsKey('likes_count')) {
            commentData = data;
            print(
              '✅ Repository: Using response.data as comment (has ID and likes_count)',
            );
          } else {
            print(
              '❌ Repository: Unknown response structure: ${data.keys.toList()}',
            );
            // Возвращаем базовый объект с обновленными счетчиками
            commentData = {
              'id': commentId,
              'likes_count': (data['likes_count'] as int?) ?? 0,
              'is_liked': (data['liked'] as bool?) ?? false,
              'post_id': '',
              'user_id': '',
              'content': '',
              'created_at': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String(),
              'replies_count': 0,
              'is_owner': false,
              'author': {
                'id': '',
                'username': 'Пользователь',
                'avatar_url': '',
                'first_name': '',
                'last_name': '',
              },
            };
          }
        } else {
          print('❌ Repository: Invalid response format: ${response.data}');
          // Возвращаем базовый объект
          commentData = {
            'id': commentId,
            'likes_count': 0,
            'is_liked': false,
            'post_id': '',
            'user_id': '',
            'content': '',
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
            'replies_count': 0,
            'is_owner': false,
            'author': {
              'id': '',
              'username': 'Пользователь',
              'avatar_url': '',
              'first_name': '',
              'last_name': '',
            },
          };
        }

        // Получаем существующий комментарий, чтобы сохранить остальные данные
        final existingComment = await _getExistingComment(commentId);
        if (existingComment != null) {
          commentData['post_id'] = existingComment.postId;
          commentData['user_id'] = existingComment.userId;
          commentData['content'] = existingComment.content;
          commentData['parent_comment_id'] = existingComment.parentCommentId;
          commentData['created_at'] = existingComment.createdAt
              .toIso8601String();
          commentData['updated_at'] = DateTime.now().toIso8601String();
          commentData['replies_count'] = existingComment.repliesCount;
          commentData['is_owner'] = existingComment.isOwner;
          commentData['author'] = existingComment.author;

          print('✅ Repository: Merged with existing comment data');
        } else {
          print('⚠️ Repository: No existing comment found for $commentId');
        }

        print(
          '🔍 Repository: Final comment data keys: ${commentData.keys.toList()}',
        );

        final coreComment = core_comment.Comment.fromJson(commentData);
        print(
          '✅ Repository: Core comment parsed: id=${coreComment.id}, likes=${coreComment.likesCount}, liked=${coreComment.isLiked}',
        );

        final updatedComment = _convertCoreCommentToEntity(
          coreComment,
          currentUserId,
        );
        print('✅ Repository: Entity comment created: ${updatedComment.id}');

        // Обновляем кэш
        await _updateCachedComment(updatedComment);

        return updatedComment;
      }

      print('❌ Repository: API call failed: ${response.error}');
      throw Exception(response.error ?? 'Failed to toggle comment like');
    } catch (e, stackTrace) {
      print('❌ Repository: Error in toggleCommentLike: $e');
      print('❌ Stack trace: $stackTrace');
      throw ServerFailure(e.toString());
    }
  }

  // Вспомогательный метод: получение существующего комментария из кэша
  Future<core_comment.Comment?> _getExistingComment(String commentId) async {
    try {
      // Используем новый метод для получения всех ID постов с комментариями
      final postIds = await localDataSource.getAllCachedCommentPostIds();

      if (postIds.isEmpty) {
        // Альтернатива: получить ID из кэшированной ленты
        final feedPosts = await localDataSource.getCachedFeed();
        postIds.addAll(feedPosts.map((post) => post.id));
      }

      print('🔍 Searching for comment $commentId in ${postIds.length} posts');

      for (final postId in postIds) {
        final cachedComments = await localDataSource.getCachedComments(postId);
        for (final comment in cachedComments) {
          if (comment.id == commentId) {
            print('✅ Found existing comment for $commentId in post $postId');
            return comment;
          }
        }
      }

      print('⚠️ No existing comment found for $commentId');
      return null;
    } catch (e) {
      print('⚠️ Error getting existing comment: $e');
      return null;
    }
  }

  @override
  Future<List<entity_comment.Comment>> getCommentReplies({
    required String commentId,
    required String postId,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final currentUserId = await _getCurrentUserId();
      print(
        '📥 Repository: Getting replies for comment $commentId, post: $postId, offset: $offset',
      );

      final response = await ApiServiceFeed().getCommentReplies(
        commentId: commentId,
        postId: postId,
        limit: limit,
        offset: offset,
      );

      if (response.success && response.data != null) {
        List<Map<String, dynamic>> repliesData;

        if (response.data is List<Map<String, dynamic>>) {
          repliesData = response.data as List<Map<String, dynamic>>;
        } else if (response.data is List) {
          repliesData = (response.data as List).cast<Map<String, dynamic>>();
        } else {
          print(
            '❌ Repository: Invalid replies data format: ${response.data.runtimeType}',
          );
          throw Exception('Invalid replies data format');
        }

        final coreReplies = repliesData
            .map((json) => core_comment.Comment.fromJson(json))
            .toList();

        print(
          '✅ Repository: Got ${coreReplies.length} replies for comment $commentId',
        );

        return coreReplies
            .map(
              (coreReply) =>
                  _convertCoreCommentToEntity(coreReply, currentUserId),
            )
            .toList();
      }

      print('❌ Repository: Failed to get comment replies: ${response.error}');
      throw Exception(response.error ?? 'Failed to get comment replies');
    } catch (e) {
      print('❌ Repository: Error getting comment replies: $e');
      return [];
    }
  }

  @override
  Future<void> toggleBookmark({
    required String postId,
    String folder = 'general',
    String notes = '',
  }) async {
    try {
      print('🔖 Toggling bookmark for post: $postId');
      await remoteDataSource.toggleBookmark(
        postId: postId,
        folder: folder,
        notes: notes,
      );
    } catch (e) {
      print('❌ Error toggling bookmark: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<List<entity_feed.FeedPost>> getBookmarks({String? folder}) async {
    try {
      final currentUserId = await _getCurrentUserId();

      // Сначала проверяем локальный кэш
      final cachedBookmarks = await localDataSource.getCachedBookmarks();
      if (cachedBookmarks.isNotEmpty) {
        print('📚 Using cached bookmarks: ${cachedBookmarks.length} items');
        return cachedBookmarks.map((model) {
          final entity = model.toEntity();
          return _updateEntityWithOwnerFlag(entity, currentUserId);
        }).toList();
      }

      // Получаем с сервера
      print('🌐 Fetching bookmarks from server...');
      final models = await remoteDataSource.getBookmarks(folder: folder);

      // Кэшируем
      await localDataSource.cacheBookmarks(models);

      return models.map((model) {
        final entity = model.toEntity();
        return _updateEntityWithOwnerFlag(entity, currentUserId);
      }).toList();
    } catch (e) {
      print('❌ Error getting bookmarks: $e');
      // Возвращаем кэшированные данные при ошибке
      final currentUserId = await _getCurrentUserId();
      final cachedBookmarks = await localDataSource.getCachedBookmarks();
      return cachedBookmarks.map((model) {
        final entity = model.toEntity();
        return _updateEntityWithOwnerFlag(entity, currentUserId);
      }).toList();
    }
  }

  @override
  Future<void> toggleFollow(String userId) async {
    try {
      print('👥 Toggling follow for user: $userId');
      await remoteDataSource.toggleFollow(userId);
    } catch (e) {
      print('❌ Error toggling follow: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getFollowers({
    required String userId,
    required String mode,
  }) async {
    try {
      print('📋 Getting $mode for user: $userId');
      return await remoteDataSource.getFollowers(userId: userId, mode: mode);
    } catch (e) {
      print('❌ Error getting followers: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<List<entity_hashtag.Hashtag>> getTrendingHashtags({
    String period = 'daily',
  }) async {
    try {
      // Сначала проверяем локальный кэш
      final cachedHashtags = await localDataSource.getCachedTrendingHashtags();
      if (cachedHashtags.isNotEmpty) {
        print('📚 Using cached hashtags: ${cachedHashtags.length} items');
        return cachedHashtags
            .map((hashtag) => _convertCoreHashtagToEntity(hashtag))
            .toList();
      }

      // Получаем с сервера
      print('🌐 Fetching trending hashtags from server...');
      final remoteHashtags = await remoteDataSource.getTrendingHashtags(
        period: period,
      );

      // Кэшируем
      await localDataSource.cacheTrendingHashtags(remoteHashtags);

      return remoteHashtags
          .map((hashtag) => _convertCoreHashtagToEntity(hashtag))
          .toList();
    } catch (e) {
      print('❌ Error getting trending hashtags: $e');
      // Возвращаем кэшированные данные при ошибке
      final cachedHashtags = await localDataSource.getCachedTrendingHashtags();
      return cachedHashtags
          .map((hashtag) => _convertCoreHashtagToEntity(hashtag))
          .toList();
    }
  }

  @override
  Future<List<entity_feed.FeedPost>> getPostsByHashtag(String hashtag) async {
    try {
      final currentUserId = await _getCurrentUserId();
      print('🏷️ Getting posts by hashtag: #$hashtag');

      final models = await remoteDataSource.getPostsByHashtag(hashtag);

      return models.map((model) {
        final entity = model.toEntity();
        return _updateEntityWithOwnerFlag(entity, currentUserId);
      }).toList();
    } catch (e) {
      print('❌ Error getting posts by hashtag: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<Map<String, dynamic>> search({
    required String query,
    required String type,
  }) async {
    try {
      print('🔍 Searching for "$query" (type: $type)');
      return await remoteDataSource.search(query: query, type: type);
    } catch (e) {
      print('❌ Error searching: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<Map<String, dynamic>> getTrending({
    int limit = 10,
    String period = 'daily',
  }) async {
    try {
      print('📈 Getting trending content');
      return await remoteDataSource.getTrending(limit: limit, period: period);
    } catch (e) {
      print('❌ Error getting trending: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getNotifications({
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
  }) async {
    try {
      print('🔔 Getting notifications');
      final notifications = await remoteDataSource.getNotifications(
        limit: limit,
        offset: offset,
        unreadOnly: unreadOnly,
      );

      return notifications
          .map((notification) => notification.toJson())
          .toList();
    } catch (e) {
      print('❌ Error getting notifications: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<int> getUnreadNotificationsCount() async {
    try {
      print('🔢 Getting unread notifications count');
      return await remoteDataSource.getUnreadNotificationsCount();
    } catch (e) {
      print('❌ Error getting unread notifications count: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> markNotificationsAsRead({
    String? notificationId,
    bool markAll = false,
  }) async {
    try {
      print('📝 Marking notifications as read');
      await remoteDataSource.markNotificationsAsRead(
        notificationId: notificationId,
        markAll: markAll,
      );
    } catch (e) {
      print('❌ Error marking notifications as read: $e');
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> clearCache() async {
    try {
      print('🧹 Clearing cache');
      await localDataSource.clearCache();
    } catch (e) {
      print('❌ Error clearing cache: $e');
      throw CacheFailure(e.toString());
    }
  }

  // ========== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ДЛЯ КОНВЕРТАЦИИ ==========

  entity_hashtag.Hashtag _convertCoreHashtagToEntity(
    core_hashtag.Hashtag hashtag,
  ) {
    return entity_hashtag.Hashtag(
      id: hashtag.id,
      name: hashtag.name,
      normalizedName: hashtag.normalizedName,
      postsCount: hashtag.postsCount,
      trendScore: hashtag.trendScore,
      lastUsedAt: hashtag.lastUsedAt,
      createdAt: hashtag.createdAt,
      metadata: hashtag.metadata,
    );
  }

  // ✅ ОБНОВЛЕННЫЙ МЕТОД: Конвертация комментария с проверкой isOwner
  entity_comment.Comment _convertCoreCommentToEntity(
    core_comment.Comment coreComment,
    String? currentUserId,
  ) {
    // Определяем, является ли текущий пользователь автором комментария
    final authorId = coreComment.author['id']?.toString();
    final isOwner =
        currentUserId != null &&
        authorId != null &&
        currentUserId.toString() == authorId.toString();

    print(
      '💬 Comment ${coreComment.id}: isOwner = $isOwner (currentUserId: $currentUserId, authorId: $authorId)',
    );

    return entity_comment.Comment(
      id: coreComment.id,
      postId: coreComment.postId,
      userId: coreComment.userId,
      content: coreComment.content,
      parentCommentId: coreComment.parentCommentId,
      createdAt: coreComment.createdAt,
      updatedAt: coreComment.updatedAt,
      likesCount: coreComment.likesCount,
      repliesCount: coreComment.repliesCount,
      isLiked: coreComment.isLiked,
      isOwner: isOwner,
      // ✅ Устанавливаем правильный флаг
      author: {
        'id': coreComment.author['id']?.toString() ?? '',
        'username':
            coreComment.author['username']?.toString() ?? 'Пользователь',
        'avatar_url': coreComment.author['avatar_url']?.toString() ?? '',
        'first_name': coreComment.author['first_name']?.toString() ?? '',
        'last_name': coreComment.author['last_name']?.toString() ?? '',
      },
    );
  }

  // Вспомогательный метод: Обновление кэшированного комментария
  Future<void> _updateCachedComment(
    entity_comment.Comment updatedComment,
  ) async {
    try {
      final postId = updatedComment.postId;
      if (postId.isEmpty) {
        print('⚠️ Cannot update cache: postId is empty');
        return;
      }

      final cachedComments = await localDataSource.getCachedComments(postId);

      if (cachedComments.isEmpty) {
        print('⚠️ No cached comments for post $postId');
        return;
      }

      // Находим и обновляем комментарий
      final updatedCoreComments = cachedComments.map((coreComment) {
        if (coreComment.id == updatedComment.id) {
          return core_comment.Comment(
            id: updatedComment.id,
            postId: updatedComment.postId,
            userId: updatedComment.userId,
            content: updatedComment.content,
            parentCommentId: updatedComment.parentCommentId,
            createdAt: updatedComment.createdAt,
            updatedAt: updatedComment.updatedAt,
            likesCount: updatedComment.likesCount,
            repliesCount: updatedComment.repliesCount,
            isLiked: updatedComment.isLiked,
            isOwner: updatedComment.isOwner,
            author: {
              'id': updatedComment.author['id'] ?? '',
              'username': updatedComment.author['username'] ?? 'Пользователь',
              'avatar_url': updatedComment.author['avatar_url'] ?? '',
              'first_name': updatedComment.author['first_name'] ?? '',
              'last_name': updatedComment.author['last_name'] ?? '',
            },
          );
        }
        return coreComment;
      }).toList();

      await localDataSource.cacheComments(postId, updatedCoreComments);
      print('✅ Updated comment ${updatedComment.id} in cache for post $postId');
    } catch (e) {
      print('❌ Error updating cached comment: $e');
    }
  }
}
