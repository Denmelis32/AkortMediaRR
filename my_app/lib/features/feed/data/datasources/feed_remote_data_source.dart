import 'dart:io';
import 'package:my_app/core/api/api_service_feed.dart';
import 'package:my_app/core/models/api_response.dart';
import 'package:my_app/core/models/feed_models/hashtag.dart';
import 'package:my_app/core/models/feed_models/notification.dart';
import 'package:my_app/features/feed/data/models/feed_post_model.dart';

import '../../domain/entities/feed_post.dart' as core;

typedef ProgressCallback = void Function(int current, int total);

abstract class FeedRemoteDataSource {
  // Основная лента
  Future<List<FeedPostModel>> getFeed({
    required int limit,
    required int offset,
    String category,
    String sortBy,
  });

  Future<FeedPostModel> getPostById(String postId);

  Future<FeedPostModel> createPost({
    required String content,
    String? title,
    List<File>? localImages,
    List<String>? existingImageUrls,
    List<String> hashtags,
    String visibility,
    ProgressCallback? onUploadProgress,
  });

  Future<FeedPostModel> updatePost({
    required String postId,
    String? title,
    String? content,
    List<String>? mediaUrls,
    List<String>? hashtags,
    String? visibility,
  });

  Future<void> deletePost(String postId);

  // Взаимодействия
  Future<void> toggleLike(String postId);

  Future<FeedPostModel> createRepost({
    required String originalPostId,
    String? comment,
    bool showOriginal,
    List<String>? hashtags,
  });

  Future<List<FeedPostModel>> getReposts(String postId);

  // Комментарии
  Future<List<Map<String, dynamic>>> getComments({
    required String postId,
    int limit,
    int offset,
    String? parentCommentId,
  });

  Future<Map<String, dynamic>> createComment({
    required String postId,
    required String content,
    String? parentCommentId,
  });

  Future<Map<String, dynamic>> toggleCommentLike({
    required String commentId,
    String action,
  });

  // ✅ ИСПРАВЛЕНО: Добавлен параметр postId
  Future<List<Map<String, dynamic>>> getCommentReplies({
    required String commentId,
    required String postId,
    int limit,
    int offset,
  });

  // Закладки
  Future<void> toggleBookmark({
    required String postId,
    String folder,
    String notes,
  });

  Future<List<FeedPostModel>> getBookmarks({String? folder});

  // Подписки
  Future<void> toggleFollow(String userId);

  Future<List<Map<String, dynamic>>> getFollowers({
    required String userId,
    required String mode,
  });

  // Хештеги
  Future<List<Hashtag>> getTrendingHashtags({String period});

  Future<List<FeedPostModel>> getPostsByHashtag(String hashtag);

  // Поиск
  Future<Map<String, dynamic>> search({
    required String query,
    required String type,
  });

  // Тренды
  Future<Map<String, dynamic>> getTrending({int limit, String period});

  // Уведомления
  Future<List<FeedNotification>> getNotifications({
    int limit,
    int offset,
    bool unreadOnly,
  });

  Future<int> getUnreadNotificationsCount();

  Future<void> markNotificationsAsRead({String? notificationId, bool markAll});
}

class FeedRemoteDataSourceImpl implements FeedRemoteDataSource {
  final ApiServiceFeed apiService;

  FeedRemoteDataSourceImpl({required this.apiService});

  // Вспомогательный метод для преобразования ApiResponse<FeedPost> в FeedPostModel
  FeedPostModel _convertToFeedPostModel(core.FeedPost post) {
    return FeedPostModel.fromCore(post);
  }

  // Вспомогательный метод для преобразования списка
  List<FeedPostModel> _convertToFeedPostModelList(List<core.FeedPost> posts) {
    return posts.map((post) => FeedPostModel.fromCore(post)).toList();
  }

  @override
  Future<List<FeedPostModel>> getFeed({
    required int limit,
    required int offset,
    String category = 'all',
    String sortBy = 'newest',
  }) async {
    final response = await apiService.getFeed(
      limit: limit,
      offset: offset,
      category: category,
      sortBy: sortBy,
    );

    if (!response.success || response.data == null) {
      throw Exception(response.error ?? 'Failed to get feed');
    }

    return _convertToFeedPostModelList(response.data!);
  }

  @override
  Future<FeedPostModel> getPostById(String postId) async {
    final response = await apiService.getPostById(postId: postId);

    if (!response.success || response.data == null) {
      throw Exception(response.error ?? 'Failed to get post');
    }

    return _convertToFeedPostModel(response.data!);
  }

  @override
  Future<FeedPostModel> createPost({
    required String content,
    String? title,
    List<File>? localImages,
    List<String>? existingImageUrls,
    List<String> hashtags = const [],
    String visibility = 'public',
    ProgressCallback? onUploadProgress,
  }) async {
    final response = await apiService.createPost(
      content: content,
      title: title,
      localImages: localImages,
      existingImageUrls: existingImageUrls,
      hashtags: hashtags,
      visibility: visibility,
      onUploadProgress: onUploadProgress,
    );

    if (!response.success || response.data == null) {
      throw Exception(response.error ?? 'Failed to create post');
    }

    return _convertToFeedPostModel(response.data!);
  }

  @override
  Future<FeedPostModel> updatePost({
    required String postId,
    String? title,
    String? content,
    List<String>? mediaUrls,
    List<String>? hashtags,
    String? visibility,
  }) async {
    final response = await apiService.updatePost(
      postId: postId,
      title: title,
      content: content,
      mediaUrls: mediaUrls,
      hashtags: hashtags,
      visibility: visibility,
    );

    if (!response.success || response.data == null) {
      throw Exception(response.error ?? 'Failed to update post');
    }

    return _convertToFeedPostModel(response.data!);
  }

  @override
  Future<void> deletePost(String postId) async {
    final response = await apiService.deletePost(postId: postId);
    if (!response.success) {
      throw Exception(response.error ?? 'Failed to delete post');
    }
  }

  @override
  Future<void> toggleLike(String postId) async {
    final response = await apiService.likePost(postId: postId);
    if (!response.success) {
      throw Exception(response.error ?? 'Failed to toggle like');
    }
  }

  @override
  Future<FeedPostModel> createRepost({
    required String originalPostId,
    String? comment,
    bool showOriginal = true,
    List<String>? hashtags,
  }) async {
    final response = await apiService.createRepost(
      originalPostId: originalPostId,
      comment: comment,
      showOriginal: showOriginal,
      hashtags: hashtags,
    );

    if (!response.success || response.data == null) {
      throw Exception(response.error ?? 'Failed to create repost');
    }

    return _convertToFeedPostModel(response.data!);
  }

  @override
  Future<List<FeedPostModel>> getReposts(String postId) async {
    final response = await apiService.getReposts(postId: postId);

    if (!response.success || response.data == null) {
      throw Exception(response.error ?? 'Failed to get reposts');
    }

    return _convertToFeedPostModelList(response.data!);
  }

  @override
  Future<List<Map<String, dynamic>>> getComments({
    required String postId,
    int limit = 50,
    int offset = 0,
    String? parentCommentId,
  }) async {
    final response = await apiService.getComments(
      postId: postId,
      limit: limit,
      offset: offset,
      parentCommentId: parentCommentId,
    );

    if (response.success && response.data != null) {
      return response.data!;
    } else {
      throw Exception(response.error ?? 'Failed to load comments');
    }
  }

  @override
  Future<Map<String, dynamic>> createComment({
    required String postId,
    required String content,
    String? parentCommentId,
  }) async {
    final response = await apiService.createComment(
      postId: postId,
      content: content,
      parentCommentId: parentCommentId,
    );

    if (response.success && response.data != null) {
      return response.data!;
    } else {
      throw Exception(response.error ?? 'Failed to create comment');
    }
  }

  @override
  Future<Map<String, dynamic>> toggleCommentLike({
    required String commentId,
    String action = 'toggle',
  }) async {
    final response = await apiService.likeComment(
      commentId: commentId,
      action: action,
    );

    if (response.success && response.data != null) {
      return response.data!;
    } else {
      throw Exception(response.error ?? 'Failed to toggle comment like');
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getCommentReplies({
    required String commentId,
    required String postId,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await apiService.getCommentReplies(
        commentId: commentId,
        postId: postId,
        limit: limit,
        offset: offset,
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

        return commentsData; // ✅ Возвращаем List<Map<String, dynamic>>
      }

      throw Exception(response.error ?? 'Failed to get comment replies');
    } catch (e) {
      print('❌ Error getting comment replies: $e');
      rethrow;
    }
  }

  @override
  Future<void> toggleBookmark({
    required String postId,
    String folder = 'general',
    String notes = '',
  }) async {
    final response = await apiService.toggleBookmark(
      postId: postId,
      folder: folder,
      notes: notes,
    );

    if (!response.success) {
      throw Exception(response.error ?? 'Failed to toggle bookmark');
    }
  }

  @override
  Future<List<FeedPostModel>> getBookmarks({String? folder}) async {
    final response = await apiService.getBookmarks(folder: folder);

    if (!response.success || response.data == null) {
      throw Exception(response.error ?? 'Failed to get bookmarks');
    }

    return _convertToFeedPostModelList(response.data!);
  }

  @override
  Future<void> toggleFollow(String userId) async {
    final response = await apiService.toggleFollow(userId: userId);
    if (!response.success) {
      throw Exception(response.error ?? 'Failed to toggle follow');
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getFollowers({
    required String userId,
    required String mode,
  }) async {
    final response = await apiService.getFollowers(userId: userId, mode: mode);

    if (response.success && response.data != null) {
      return response.data!;
    } else {
      throw Exception(response.error ?? 'Failed to load followers');
    }
  }

  @override
  Future<List<Hashtag>> getTrendingHashtags({String period = 'daily'}) async {
    final response = await apiService.getTrendingHashtags(period: period);

    if (response.success && response.data != null) {
      return response.data!;
    } else {
      throw Exception(response.error ?? 'Failed to load trending hashtags');
    }
  }

  @override
  Future<List<FeedPostModel>> getPostsByHashtag(String hashtag) async {
    final response = await apiService.getPostsByHashtag(hashtag: hashtag);

    if (!response.success || response.data == null) {
      throw Exception(response.error ?? 'Failed to get posts by hashtag');
    }

    return _convertToFeedPostModelList(response.data!);
  }

  @override
  Future<Map<String, dynamic>> search({
    required String query,
    required String type,
  }) async {
    final response = await apiService.search(query: query, type: type);

    if (response.success && response.data != null) {
      return response.data!;
    } else {
      throw Exception(response.error ?? 'Failed to search');
    }
  }

  @override
  Future<Map<String, dynamic>> getTrending({
    int limit = 10,
    String period = 'daily',
  }) async {
    final response = await apiService.getTrending(limit: limit, period: period);

    if (response.success && response.data != null) {
      return response.data!;
    } else {
      throw Exception(response.error ?? 'Failed to load trending');
    }
  }

  // Уведомления
  @override
  Future<List<FeedNotification>> getNotifications({
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
  }) async {
    final response = await apiService.getNotifications(
      limit: limit,
      offset: offset,
      unreadOnly: unreadOnly,
    );

    if (response.success && response.data != null) {
      return response.data!;
    } else {
      throw Exception(response.error ?? 'Failed to get notifications');
    }
  }

  @override
  Future<int> getUnreadNotificationsCount() async {
    final response = await apiService.getUnreadNotificationsCount();

    if (response.success && response.data != null) {
      return response.data!;
    } else {
      throw Exception(
        response.error ?? 'Failed to get unread notifications count',
      );
    }
  }

  @override
  Future<void> markNotificationsAsRead({
    String? notificationId,
    bool markAll = false,
  }) async {
    final response = await apiService.markNotificationsAsRead(
      notificationId: notificationId,
      markAll: markAll,
    );

    if (!response.success) {
      throw Exception(response.error ?? 'Failed to mark notifications as read');
    }
  }
}
