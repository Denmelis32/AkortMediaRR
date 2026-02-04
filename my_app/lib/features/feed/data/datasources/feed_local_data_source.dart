// Обновляем lib/features/feed/data/datasources/feed_local_data_source.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_app/features/feed/data/models/feed_post_model.dart';
import 'package:my_app/core/models/feed_models/hashtag.dart' as core;
import 'package:my_app/core/models/feed_models/comment.dart' as core_comment;

abstract class FeedLocalDataSource {
  Future<List<FeedPostModel>> getCachedFeed();

  Future<void> cacheFeed(List<FeedPostModel> posts);

  Future<List<core_comment.Comment>> getCachedComments(String postId);

  Future<void> cacheComments(
    String postId,
    List<core_comment.Comment> comments,
  );

  Future<List<core.Hashtag>> getCachedTrendingHashtags();

  Future<void> cacheTrendingHashtags(List<core.Hashtag> hashtags);

  Future<List<FeedPostModel>> getCachedBookmarks();

  Future<void> cacheBookmarks(List<FeedPostModel> bookmarks);

  // ✅ ДОБАВЛЕНЫ НОВЫЕ МЕТОДЫ
  Future<List<String>> getAllCachedPostIds();

  Future<List<String>> getAllCachedCommentPostIds();

  Future<void> clearCache();
}

class FeedLocalDataSourceImpl implements FeedLocalDataSource {
  static const String _cachedFeedKey = 'cached_feed_posts';
  static const String _cachedCommentsPrefix = 'cached_comments_';
  static const String _cachedHashtagsKey = 'cached_trending_hashtags';
  static const String _cachedBookmarksKey = 'cached_bookmarks';

  @override
  Future<List<FeedPostModel>> getCachedFeed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_cachedFeedKey);

      if (cachedJson == null) return [];

      final decoded = json.decode(cachedJson);
      if (decoded is List) {
        return decoded.map((item) => FeedPostModel.fromJson(item)).toList();
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  @override
  Future<void> cacheFeed(List<FeedPostModel> posts) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = json.encode(
        posts.map((post) => post.toJson()).toList(),
      );

      await prefs.setString(_cachedFeedKey, jsonString);
    } catch (e) {
      // Игнорируем ошибки кэширования
    }
  }

  @override
  Future<List<core_comment.Comment>> getCachedComments(String postId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_cachedCommentsPrefix$postId';
      final cachedJson = prefs.getString(key);

      if (cachedJson == null) return [];

      final decoded = json.decode(cachedJson);
      if (decoded is List) {
        return decoded
            .map((item) => core_comment.Comment.fromJson(item))
            .toList();
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  @override
  Future<void> cacheComments(
    String postId,
    List<core_comment.Comment> comments,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_cachedCommentsPrefix$postId';
      final jsonString = json.encode(
        comments.map((comment) => comment.toJson()).toList(),
      );

      await prefs.setString(key, jsonString);
    } catch (e) {
      // Игнорируем ошибки кэширования
    }
  }

  @override
  Future<List<core.Hashtag>> getCachedTrendingHashtags() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_cachedHashtagsKey);

      if (cachedJson == null) return [];

      final decoded = json.decode(cachedJson);
      if (decoded is List) {
        return decoded.map((item) => core.Hashtag.fromJson(item)).toList();
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  @override
  Future<void> cacheTrendingHashtags(List<core.Hashtag> hashtags) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = json.encode(
        hashtags.map((tag) => tag.toJson()).toList(),
      );

      await prefs.setString(_cachedHashtagsKey, jsonString);
    } catch (e) {
      // Игнорируем ошибки кэширования
    }
  }

  @override
  Future<List<FeedPostModel>> getCachedBookmarks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_cachedBookmarksKey);

      if (cachedJson == null) return [];

      final decoded = json.decode(cachedJson);
      if (decoded is List) {
        return decoded.map((item) => FeedPostModel.fromJson(item)).toList();
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  @override
  Future<void> cacheBookmarks(List<FeedPostModel> bookmarks) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = json.encode(
        bookmarks.map((post) => post.toJson()).toList(),
      );

      await prefs.setString(_cachedBookmarksKey, jsonString);
    } catch (e) {
      // Игнорируем ошибки кэширования
    }
  }

  @override
  Future<List<String>> getAllCachedPostIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_cachedFeedKey);

      if (cachedJson == null) return [];

      final decoded = json.decode(cachedJson);
      if (decoded is List) {
        return decoded
            .map((item) {
              try {
                if (item is Map<String, dynamic>) {
                  return (item['id'] ?? '').toString();
                }
                return '';
              } catch (e) {
                return '';
              }
            })
            .where((id) => id.isNotEmpty)
            .toList();
      }

      return [];
    } catch (e) {
      print('⚠️ Error getting cached post IDs: $e');
      return [];
    }
  }

  @override
  Future<List<String>> getAllCachedCommentPostIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final allKeys = prefs.getKeys();

      final postIds = allKeys
          .where((key) => key.startsWith(_cachedCommentsPrefix))
          .map((key) => key.replaceFirst(_cachedCommentsPrefix, ''))
          .where((postId) => postId.isNotEmpty)
          .toList();

      return postIds;
    } catch (e) {
      print('⚠️ Error getting comment post IDs: $e');
      return [];
    }
  }

  @override
  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove(_cachedFeedKey);

      final allKeys = prefs.getKeys();
      for (final key in allKeys) {
        if (key.startsWith(_cachedCommentsPrefix)) {
          await prefs.remove(key);
        }
      }

      await prefs.remove(_cachedHashtagsKey);
      await prefs.remove(_cachedBookmarksKey);
    } catch (e) {
      // Игнорируем ошибки очистки
    }
  }
}
