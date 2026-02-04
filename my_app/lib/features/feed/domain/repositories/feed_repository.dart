import 'dart:io';
import 'package:my_app/features/feed/domain/entities/hashtag.dart';
import '../entities/feed_post.dart';
import '../entities/comment.dart';

typedef ProgressCallback = void Function(int current, int total);

abstract class FeedRepository {
  // Основная лента
  Future<List<FeedPost>> getFeed({
    required int limit,
    required int offset,
    String category,
    String sortBy,
    bool refresh,
  });

  Future<FeedPost> getPostById(String postId);

  Future<FeedPost> createPost({
    required String content,
    String? title,
    List<File>? localImages,
    List<String>? existingImageUrls,
    List<String> hashtags,
    String visibility,
    ProgressCallback? onUploadProgress,
  });

  Future<FeedPost> updatePost({
    required String postId,
    String? title,
    String? content,
    List<String>? mediaUrls,
    List<String>? hashtags,
    String? visibility,
  });

  Future<void> deletePost(String postId);

  // Взаимодействия с постами
  Future<void> toggleLike(String postId);

  Future<FeedPost> createRepost({
    required String originalPostId,
    String? comment,
    bool showOriginal,
    List<String>? hashtags,
  });

  Future<List<FeedPost>> getReposts(String postId);

  // КОММЕНТАРИИ
  Future<List<Comment>> getComments({
    required String postId,
    int limit,
    int offset,
    String? parentCommentId,
  });

  Future<Comment> createComment({
    required String postId,
    required String content,
    String? parentCommentId,
  });

  Future<Comment> toggleCommentLike({required String commentId, String action});

  Future<List<Comment>> getCommentReplies({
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

  Future<List<FeedPost>> getBookmarks({String? folder});

  // Подписки
  Future<void> toggleFollow(String userId);

  Future<List<Map<String, dynamic>>> getFollowers({
    required String userId,
    required String mode,
  });

  // Хештеги
  Future<List<Hashtag>> getTrendingHashtags({String period});

  Future<List<FeedPost>> getPostsByHashtag(String hashtag);

  // Поиск
  Future<Map<String, dynamic>> search({
    required String query,
    required String type,
  });

  // Тренды
  Future<Map<String, dynamic>> getTrending({int limit, String period});

  // Уведомления
  Future<List<Map<String, dynamic>>> getNotifications({
    int limit,
    int offset,
    bool unreadOnly,
  });

  Future<int> getUnreadNotificationsCount();

  Future<void> markNotificationsAsRead({String? notificationId, bool markAll});

  // Кэш
  Future<void> clearCache();
}
