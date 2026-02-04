// lib/core/models/feed_models/feed_post.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:equatable/equatable.dart';
import '../../../../core/models/feed_models/hashtag.dart';

class FeedPost extends Equatable {
  final String id;
  final String userId;
  final String title;
  final String content;
  final String contentPreview;
  final List<String> mediaUrls;
  final List<File>? localImages;
  final bool isUploading;
  final double uploadProgress;
  final List<Map<String, dynamic>> uploadedImagesData;
  final int likesCount;
  final int commentsCount;
  final int repostsCount;
  final int viewsCount;
  final int bookmarksCount;
  final bool isRepost;
  final String? originalPostId;
  final String? repostComment;
  final bool? showOriginal;
  final Map<String, dynamic>? originalAuthor;
  final Map<String, dynamic>? originalPost;
  final String visibility;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String timeAgo;
  final List<Hashtag> hashtags;
  final Map<String, dynamic> author;
  final Map<String, dynamic> interactions;

  const FeedPost({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.contentPreview,
    required this.mediaUrls,
    this.localImages,
    this.isUploading = false,
    this.uploadProgress = 0.0,
    this.uploadedImagesData = const [],
    required this.likesCount,
    required this.commentsCount,
    required this.repostsCount,
    required this.viewsCount,
    required this.bookmarksCount,
    required this.isRepost,
    this.originalPostId,
    this.repostComment,
    this.showOriginal,
    this.originalAuthor,
    this.originalPost,
    required this.visibility,
    required this.createdAt,
    required this.updatedAt,
    required this.timeAgo,
    required this.hashtags,
    required this.author,
    required this.interactions,
  });

  // 🔥 УПРОЩЕННАЯ ФАБРИКА ДЛЯ БОЛЕЕ НАДЕЖНОГО ПАРСИНГА
  factory FeedPost.fromJson(Map<String, dynamic> json) {
    print('🔄 [FeedPost] Parsing from JSON...');

    try {
      // Безопасные функции парсинга
      String safeString(dynamic value, [String defaultValue = '']) {
        if (value == null) return defaultValue;
        if (value is String) {
          try {
            return value.trim();
          } catch (e) {
            return defaultValue;
          }
        }
        return value.toString().trim();
      }

      int safeInt(dynamic value, [int defaultValue = 0]) {
        if (value == null) return defaultValue;
        if (value is int) return value;
        if (value is double) return value.toInt();
        if (value is String) {
          return int.tryParse(value) ?? defaultValue;
        }
        return defaultValue;
      }

      bool safeBool(dynamic value, [bool defaultValue = false]) {
        if (value == null) return defaultValue;
        if (value is bool) return value;
        if (value is String) {
          return value.toLowerCase() == 'true' || value == '1';
        }
        if (value is int) return value == 1;
        return defaultValue;
      }

      // 🔥 ИСПРАВЛЕННЫЙ ПАРСИНГ ДАТЫ
      DateTime parseDate(dynamic dateInput) {
        try {
          if (dateInput == null) return DateTime.now();

          if (dateInput is DateTime) return dateInput;

          if (dateInput is String) {
            String dateString = dateInput.trim();
            if (dateString.isEmpty) return DateTime.now();

            // Добавляем Z если нет часового пояса
            if (dateString.contains('T') && !dateString.endsWith('Z')) {
              dateString = '${dateString}Z';
            }

            return DateTime.parse(dateString);
          }

          if (dateInput is int) {
            if (dateInput > 1000000000000) {
              // Миллисекунды
              return DateTime.fromMillisecondsSinceEpoch(dateInput);
            } else {
              // Секунды
              return DateTime.fromMillisecondsSinceEpoch(dateInput * 1000);
            }
          }

          return DateTime.now();
        } catch (e) {
          print('⚠️ Date parsing error: $e for input: $dateInput');
          return DateTime.now();
        }
      }

      // 🔥 ИСПРАВЛЕННЫЙ ПАРСИНГ СПИСКА URL
      List<String> parseMediaUrls(dynamic mediaUrlsRaw) {
        final List<String> result = [];

        try {
          if (mediaUrlsRaw is List) {
            for (var item in mediaUrlsRaw) {
              if (item != null && item.toString().isNotEmpty) {
                final url = safeString(item);
                if (url.isNotEmpty && url != 'null') {
                  result.add(url);
                }
              }
            }
          } else if (mediaUrlsRaw is String) {
            final urls = mediaUrlsRaw.trim();
            if (urls.isNotEmpty && urls != 'null') {
              if (urls.startsWith('[') && urls.endsWith(']')) {
                try {
                  final decoded = jsonDecode(urls) as List;
                  for (var item in decoded) {
                    final url = safeString(item);
                    if (url.isNotEmpty) {
                      result.add(url);
                    }
                  }
                } catch (e) {
                  result.add(urls);
                }
              } else {
                result.add(urls);
              }
            }
          }
        } catch (e) {
          print('⚠️ Error parsing media URLs: $e');
        }

        return result;
      }

      // 🔥 УЛУЧШЕННЫЙ ПАРСИНГ АВТОРА
      Map<String, dynamic> parseAuthor(dynamic authorRaw) {
        final Map<String, dynamic> authorData = {
          'id': '',
          'username': 'Пользователь',
          'avatar_url': '',
          'first_name': '',
          'last_name': '',
        };

        try {
          if (authorRaw != null) {
            if (authorRaw is Map<String, dynamic>) {
              authorData.addAll(authorRaw);
            } else if (authorRaw is Map) {
              try {
                authorData.addAll(
                  Map<String, dynamic>.from(authorRaw.cast<String, dynamic>()),
                );
              } catch (e) {
                print('⚠️ Author map cast error: $e');
              }
            } else if (authorRaw is String) {
              try {
                if (authorRaw.trim().isNotEmpty) {
                  final decoded = jsonDecode(authorRaw);
                  if (decoded is Map) {
                    authorData.addAll(Map<String, dynamic>.from(decoded));
                  }
                }
              } catch (e) {
                print('⚠️ Author string decode error: $e');
              }
            }
          }
        } catch (e) {
          print('❌ Author parsing error: $e');
        }

        // Убеждаемся в наличии всех полей
        authorData['id'] = safeString(authorData['id']);
        authorData['username'] = safeString(
          authorData['username'],
          'Пользователь',
        );
        authorData['avatar_url'] = safeString(authorData['avatar_url']);
        authorData['first_name'] = safeString(authorData['first_name']);
        authorData['last_name'] = safeString(authorData['last_name']);

        return authorData;
      }

      // 🔥 УЛУЧШЕННЫЙ ПАРСИНГ INTERACTIONS
      Map<String, dynamic> parseInteractions(dynamic interactionsRaw) {
        final Map<String, dynamic> interactions = {
          'is_liked': false,
          'is_bookmarked': false,
          'is_following': false,
          'is_owner': false,
        };

        try {
          if (interactionsRaw != null && interactionsRaw is Map) {
            if (interactionsRaw is Map<String, dynamic>) {
              interactions.addAll(interactionsRaw);
            } else {
              try {
                interactions.addAll(
                  Map<String, dynamic>.from(
                    interactionsRaw.cast<String, dynamic>(),
                  ),
                );
              } catch (e) {
                print('⚠️ Interactions cast error: $e');
              }
            }
          }
        } catch (e) {
          print('❌ Interactions parsing error: $e');
        }

        // Конвертируем все в bool
        interactions['is_liked'] = safeBool(interactions['is_liked']);
        interactions['is_bookmarked'] = safeBool(interactions['is_bookmarked']);
        interactions['is_following'] = safeBool(interactions['is_following']);
        interactions['is_owner'] = safeBool(interactions['is_owner']);

        return interactions;
      }

      // 🔥 ПАРСИНГ HASHTAGS
      List<Hashtag> parseHashtags(dynamic hashtagsRaw) {
        final List<Hashtag> hashtags = [];

        try {
          if (hashtagsRaw != null) {
            if (hashtagsRaw is List) {
              for (var item in hashtagsRaw) {
                try {
                  if (item is Map) {
                    final map = item is Map<String, dynamic>
                        ? Map<String, dynamic>.from(item)
                        : Map<String, dynamic>.from(
                            item.cast<String, dynamic>(),
                          );
                    hashtags.add(Hashtag.fromJson(map));
                  } else if (item is String && item.isNotEmpty) {
                    hashtags.add(
                      Hashtag(
                        id: Hashtag.generateId(item),
                        name: safeString(item).replaceAll('#', ''),
                        postsCount: 0,
                        trendScore: 0,
                        lastUsedAt: DateTime.now(),
                        createdAt: DateTime.now(),
                      ),
                    );
                  }
                } catch (e) {
                  print('⚠️ Hashtag item parsing error: $e');
                }
              }
            } else if (hashtagsRaw is String) {
              final tags = hashtagsRaw
                  .split(',')
                  .map((t) => safeString(t).trim())
                  .where((t) => t.isNotEmpty && t != 'null')
                  .toList();

              for (var tag in tags) {
                hashtags.add(
                  Hashtag(
                    id: Hashtag.generateId(tag),
                    name: tag.replaceAll('#', ''),
                    postsCount: 0,
                    trendScore: 0,
                    lastUsedAt: DateTime.now(),
                    createdAt: DateTime.now(),
                  ),
                );
              }
            }
          }
        } catch (e) {
          print('❌ Hashtags parsing error: $e');
        }

        return hashtags;
      }

      // 🔥 ДЕТЕКЦИЯ РЕПОСТА
      bool detectIsRepost(Map<String, dynamic> json) {
        // Проверяем явный флаг
        if (json.containsKey('is_repost')) {
          return safeBool(json['is_repost']);
        }

        // Проверяем признаки репоста
        final hasOriginalPostId =
            json.containsKey('original_post_id') &&
            safeString(json['original_post_id']).isNotEmpty;

        final hasOriginalAuthor =
            json.containsKey('original_author') &&
            json['original_author'] != null;

        final hasRepostComment =
            json.containsKey('repost_comment') &&
            safeString(json['repost_comment']).isNotEmpty;

        return hasOriginalPostId || hasOriginalAuthor || hasRepostComment;
      }

      // 🔥 ПАРСИНГ ORIGINAL_AUTHOR
      Map<String, dynamic>? parseOriginalAuthor(dynamic originalAuthorRaw) {
        try {
          if (originalAuthorRaw == null) return null;

          Map<String, dynamic> authorData = {
            'id': '',
            'username': 'Пользователь',
            'avatar_url': '',
            'first_name': '',
            'last_name': '',
          };

          if (originalAuthorRaw is Map<String, dynamic>) {
            authorData.addAll(originalAuthorRaw);
          } else if (originalAuthorRaw is Map) {
            try {
              authorData.addAll(
                Map<String, dynamic>.from(
                  originalAuthorRaw.cast<String, dynamic>(),
                ),
              );
            } catch (e) {
              print('⚠️ Original author map cast error: $e');
              return null;
            }
          } else if (originalAuthorRaw is String) {
            try {
              if (originalAuthorRaw.trim().isNotEmpty) {
                final decoded = jsonDecode(originalAuthorRaw);
                if (decoded is Map) {
                  authorData.addAll(Map<String, dynamic>.from(decoded));
                }
              }
            } catch (e) {
              print('⚠️ Original author string decode error: $e');
              return null;
            }
          }

          return authorData;
        } catch (e) {
          print('❌ Original author parsing error: $e');
          return null;
        }
      }

      // 🔥 ПАРСИНГ ORIGINAL_POST
      Map<String, dynamic>? parseOriginalPost(dynamic originalPostRaw) {
        try {
          if (originalPostRaw == null) return null;

          Map<String, dynamic> postData = {
            'id': '',
            'user_id': '',
            'title': '',
            'content': '',
            'content_preview': '',
            'media_urls': [],
            'hashtags': [],
            'created_at': DateTime.now().toIso8601String(),
            'author': {},
          };

          if (originalPostRaw is Map<String, dynamic>) {
            postData.addAll(originalPostRaw);
          } else if (originalPostRaw is Map) {
            try {
              postData.addAll(
                Map<String, dynamic>.from(
                  originalPostRaw.cast<String, dynamic>(),
                ),
              );
            } catch (e) {
              print('⚠️ Original post map cast error: $e');
              return null;
            }
          } else if (originalPostRaw is String) {
            try {
              if (originalPostRaw.trim().isNotEmpty) {
                final decoded = jsonDecode(originalPostRaw);
                if (decoded is Map) {
                  postData.addAll(Map<String, dynamic>.from(decoded));
                }
              }
            } catch (e) {
              print('⚠️ Original post string decode error: $e');
              return null;
            }
          }

          return postData;
        } catch (e) {
          print('❌ Original post parsing error: $e');
          return null;
        }
      }

      // 🔥 ОСНОВНОЙ ПАРСИНГ
      final isRepost = detectIsRepost(json);
      final originalAuthorData = parseOriginalAuthor(json['original_author']);
      final originalPostData = parseOriginalPost(json['original_post']);

      final post = FeedPost(
        id: safeString(json['id']),
        userId: safeString(json['user_id']),
        title: safeString(json['title']),
        content: safeString(json['content']),
        contentPreview: safeString(json['content_preview'], ''),
        mediaUrls: parseMediaUrls(json['media_urls']),
        localImages: null,
        isUploading: safeBool(json['is_uploading'], false),
        uploadProgress: (json['upload_progress'] as num?)?.toDouble() ?? 0.0,
        uploadedImagesData: List<Map<String, dynamic>>.from(
          json['uploaded_images_data'] ?? [],
        ),
        likesCount: safeInt(json['likes_count'], 0),
        commentsCount: safeInt(json['comments_count'], 0),
        repostsCount: safeInt(json['reposts_count'], 0),
        viewsCount: safeInt(json['views_count'], 0),
        bookmarksCount: safeInt(json['bookmarks_count'], 0),
        isRepost: isRepost,
        originalPostId: safeString(json['original_post_id']),
        repostComment: safeString(json['repost_comment']),
        showOriginal: safeBool(json['show_original'], true),
        originalAuthor: originalAuthorData,
        originalPost: originalPostData,
        visibility: safeString(json['visibility'], 'public'),
        createdAt: parseDate(json['created_at']),
        updatedAt: parseDate(json['updated_at'] ?? json['created_at']),
        timeAgo: safeString(json['time_ago'], 'Недавно'),
        hashtags: parseHashtags(json['hashtags']),
        author: parseAuthor(json['author']),
        interactions: parseInteractions(json['interactions']),
      );

      print('✅ [FeedPost] Parsed successfully!');
      print('📊 ID: ${post.id}');
      print('📊 Author: ${post.authorUsername}');
      print('📊 Is repost: ${post.isRepost}');
      print('📊 Likes: ${post.likesCount}');
      print('📊 Comments: ${post.commentsCount}');

      return post;
    } catch (e) {
      print('❌❌❌ CRITICAL ERROR in FeedPost.fromJson: $e');
      print('❌ JSON data: $json');

      // Возвращаем минимальный объект в случае ошибки
      return FeedPost(
        id: 'error_${DateTime.now().millisecondsSinceEpoch}',
        userId: '',
        title: 'Ошибка загрузки',
        content: 'Не удалось загрузить пост',
        contentPreview: 'Ошибка загрузки',
        mediaUrls: [],
        likesCount: 0,
        commentsCount: 0,
        repostsCount: 0,
        viewsCount: 0,
        bookmarksCount: 0,
        isRepost: false,
        visibility: 'public',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        timeAgo: 'Только что',
        hashtags: [],
        author: {
          'id': '',
          'username': 'Система',
          'avatar_url': '',
          'first_name': '',
          'last_name': '',
        },
        interactions: {
          'is_liked': false,
          'is_bookmarked': false,
          'is_following': false,
          'is_owner': false,
        },
      );
    }
  }

  // 🔥 НОВЫЕ МЕТОДЫ ДЛЯ УПРАВЛЕНИЯ ЛАЙКАМИ И КОММЕНТАРИЯМИ

  // Обновить счетчик лайков
  FeedPost updateLikes({required bool liked}) {
    return copyWith(
      likesCount: liked ? likesCount + 1 : max(0, likesCount - 1),
      interactions: {...interactions, 'is_liked': liked},
    );
  }

  // Обновить счетчик комментариев
  FeedPost updateCommentsCount({int delta = 1}) {
    return copyWith(commentsCount: max(0, commentsCount + delta));
  }

  // Обновить счетчик репостов
  FeedPost updateRepostsCount({int delta = 1}) {
    return copyWith(repostsCount: max(0, repostsCount + delta));
  }

  // Обновить счетчик просмотров
  FeedPost updateViewsCount({int delta = 1}) {
    return copyWith(viewsCount: max(0, viewsCount + delta));
  }

  // Обновить закладку
  FeedPost updateBookmark({required bool bookmarked}) {
    return copyWith(
      bookmarksCount: bookmarked
          ? bookmarksCount + 1
          : max(0, bookmarksCount - 1),
      interactions: {...interactions, 'is_bookmarked': bookmarked},
    );
  }

  // Обновить подписку
  FeedPost updateFollowing({required bool following}) {
    return copyWith(interactions: {...interactions, 'is_following': following});
  }

  // Проверить, является ли пользователь владельцем
  bool isUserOwner(String userId) {
    return this.userId == userId || interactions['is_owner'] == true;
  }

  // Проверить, можно ли редактировать пост
  bool get canEdit => interactions['is_owner'] == true;

  // Проверить, можно ли удалить пост
  bool get canDelete => interactions['is_owner'] == true;

  // 🔥 МЕТОДЫ ДЛЯ РАБОТЫ С КОНТЕНТОМ

  // Получить обрезанный контент для превью
  String get shortContent {
    const maxLength = 200;
    if (content.length <= maxLength) return content;
    return '${content.substring(0, maxLength)}...';
  }

  // Проверить, есть ли изображения
  bool get hasImages => mediaUrls.isNotEmpty;

  // Проверить, есть ли видео
  bool get hasVideos {
    return mediaUrls.any(
      (url) =>
          url.toLowerCase().contains('.mp4') ||
          url.toLowerCase().contains('.mov') ||
          url.toLowerCase().contains('.avi'),
    );
  }

  // 🔥 МЕТОДЫ ДЛЯ РАБОТЫ С ХЕШТЕГАМИ

  // Добавить хештег
  FeedPost addHashtag(Hashtag hashtag) {
    final newHashtags = List<Hashtag>.from(hashtags);
    if (!newHashtags.any((h) => h.name == hashtag.name)) {
      newHashtags.add(hashtag);
    }
    return copyWith(hashtags: newHashtags);
  }

  // Удалить хештег
  FeedPost removeHashtag(String hashtagName) {
    final newHashtags = hashtags.where((h) => h.name != hashtagName).toList();
    return copyWith(hashtags: newHashtags);
  }

  // Очистить все хештеги
  FeedPost clearHashtags() {
    return copyWith(hashtags: []);
  }

  // Проверить, содержит ли пост хештег
  bool containsHashtag(String hashtagName) {
    return hashtags.any((h) => h.name == hashtagName);
  }

  // 🔥 МЕТОДЫ ДЛЯ РАБОТЫ С РЕПОСТАМИ

  // Создать репост на основе этого поста
  FeedPost createRepost({
    required String userId,
    required String authorUsername,
    String? comment,
  }) {
    return FeedPost(
      id: 'repost_${DateTime.now().millisecondsSinceEpoch}',
      userId: userId,
      title: '',
      content: comment ?? '',
      contentPreview: comment?.substring(0, min(100, comment.length)) ?? '',
      mediaUrls: [],
      likesCount: 0,
      commentsCount: 0,
      repostsCount: 0,
      viewsCount: 0,
      bookmarksCount: 0,
      isRepost: true,
      originalPostId: id,
      repostComment: comment,
      showOriginal: true,
      originalAuthor: author,
      originalPost: toJson(),
      visibility: visibility,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      timeAgo: 'Только что',
      hashtags: [],
      author: {
        'id': userId,
        'username': authorUsername,
        'avatar_url': '',
        'first_name': '',
        'last_name': '',
      },
      interactions: {
        'is_liked': false,
        'is_bookmarked': false,
        'is_following': false,
        'is_owner': true,
      },
    );
  }

  // 🔥 СЕРИАЛИЗАЦИЯ И КОПИРОВАНИЕ

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'content': content,
      'content_preview': contentPreview,
      'media_urls': mediaUrls,
      'is_uploading': isUploading,
      'upload_progress': uploadProgress,
      'uploaded_images_data': uploadedImagesData,
      'likes_count': likesCount,
      'comments_count': commentsCount,
      'reposts_count': repostsCount,
      'views_count': viewsCount,
      'bookmarks_count': bookmarksCount,
      'is_repost': isRepost,
      'original_post_id': originalPostId,
      'repost_comment': repostComment,
      'show_original': showOriginal,
      'original_author': originalAuthor,
      'original_post': originalPost,
      'visibility': visibility,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'time_ago': timeAgo,
      'hashtags': hashtags.map((tag) => tag.toJson()).toList(),
      'author': author,
      'interactions': interactions,
    };
  }

  FeedPost copyWith({
    String? id,
    String? userId,
    String? title,
    String? content,
    String? contentPreview,
    List<String>? mediaUrls,
    List<File>? localImages,
    bool? isUploading,
    double? uploadProgress,
    List<Map<String, dynamic>>? uploadedImagesData,
    int? likesCount,
    int? commentsCount,
    int? repostsCount,
    int? viewsCount,
    int? bookmarksCount,
    bool? isRepost,
    String? originalPostId,
    String? repostComment,
    bool? showOriginal,
    Map<String, dynamic>? originalAuthor,
    Map<String, dynamic>? originalPost,
    String? visibility,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? timeAgo,
    List<Hashtag>? hashtags,
    Map<String, dynamic>? author,
    Map<String, dynamic>? interactions,
  }) {
    return FeedPost(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      content: content ?? this.content,
      contentPreview: contentPreview ?? this.contentPreview,
      mediaUrls: mediaUrls ?? this.mediaUrls,
      localImages: localImages ?? this.localImages,
      isUploading: isUploading ?? this.isUploading,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      uploadedImagesData: uploadedImagesData ?? this.uploadedImagesData,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      repostsCount: repostsCount ?? this.repostsCount,
      viewsCount: viewsCount ?? this.viewsCount,
      bookmarksCount: bookmarksCount ?? this.bookmarksCount,
      isRepost: isRepost ?? this.isRepost,
      originalPostId: originalPostId ?? this.originalPostId,
      repostComment: repostComment ?? this.repostComment,
      showOriginal: showOriginal ?? this.showOriginal,
      originalAuthor: originalAuthor ?? this.originalAuthor,
      originalPost: originalPost ?? this.originalPost,
      visibility: visibility ?? this.visibility,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      timeAgo: timeAgo ?? this.timeAgo,
      hashtags: hashtags ?? this.hashtags,
      author: author ?? this.author,
      interactions: interactions ?? this.interactions,
    );
  }

  // 🔥 ГЕТТЕРЫ ДЛЯ УДОБСТВА

  List<String> get hashtagNames => hashtags.map((tag) => tag.name).toList();

  bool get isLiked => interactions['is_liked'] == true;

  bool get isBookmarked => interactions['is_bookmarked'] == true;

  bool get isOwner => interactions['is_owner'] == true;

  bool get isFollowing => interactions['is_following'] == true;

  String get authorUsername => author['username']?.toString() ?? 'Пользователь';

  String get authorAvatar => author['avatar_url']?.toString() ?? '';

  String get authorFullName {
    final firstName = author['first_name']?.toString() ?? '';
    final lastName = author['last_name']?.toString() ?? '';
    if (firstName.isNotEmpty && lastName.isNotEmpty) {
      return '$firstName $lastName';
    } else if (firstName.isNotEmpty) {
      return firstName;
    } else if (lastName.isNotEmpty) {
      return lastName;
    }
    return authorUsername;
  }

  // 🔥 ГЕТТЕРЫ ДЛЯ ОРИГИНАЛЬНЫХ ДАННЫХ (РЕПОСТЫ)
  String? get originalAuthorUsername => originalAuthor?['username']?.toString();

  String? get originalAuthorAvatar => originalAuthor?['avatar_url']?.toString();

  String? get originalAuthorFullName {
    if (originalAuthor == null) return null;
    final firstName = originalAuthor!['first_name']?.toString() ?? '';
    final lastName = originalAuthor!['last_name']?.toString() ?? '';
    final username = originalAuthor!['username']?.toString() ?? '';

    if (firstName.isNotEmpty && lastName.isNotEmpty) {
      return '$firstName $lastName';
    } else if (firstName.isNotEmpty) {
      return firstName;
    } else if (lastName.isNotEmpty) {
      return lastName;
    }
    return username;
  }

  String? get originalPostTitle => originalPost?['title']?.toString();

  String? get originalPostContent => originalPost?['content']?.toString();

  String? get originalPostContentPreview {
    return originalPost?['content_preview']?.toString() ?? originalPostContent;
  }

  List<String> get originalPostMediaUrls {
    try {
      if (originalPost?['media_urls'] == null) return [];
      if (originalPost!['media_urls'] is List) {
        return List<String>.from(originalPost!['media_urls']);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  List<String> get originalPostHashtagNames {
    try {
      if (originalPost?['hashtags'] == null) return [];
      if (originalPost!['hashtags'] is List) {
        final hashtags = originalPost!['hashtags'] as List;
        return hashtags
            .map((tag) {
              if (tag is String) return tag;
              if (tag is Map) return tag['name']?.toString() ?? '';
              return '';
            })
            .where((name) => name.isNotEmpty)
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  DateTime? get originalPostCreatedAt {
    try {
      if (originalPost?['created_at'] == null) return null;
      final dateString = originalPost!['created_at'].toString();
      return DateTime.parse(dateString);
    } catch (e) {
      return null;
    }
  }

  bool get hasOriginalPostData {
    return originalPost != null &&
        (originalPost!.containsKey('content') ||
            originalPost!.containsKey('title') ||
            originalPost!.containsKey('media_urls'));
  }

  bool get isCompleteRepost {
    return isRepost &&
        originalPostId != null &&
        originalPostId!.isNotEmpty &&
        (hasOriginalPostData || originalAuthor != null);
  }

  String get displayContent {
    if (isRepost && repostComment?.isNotEmpty == true) {
      return repostComment!;
    }
    return content;
  }

  String get displayTitle {
    if (isRepost && repostComment?.isNotEmpty == true) {
      return '';
    }
    return title;
  }

  // 🔥 УПРАВЛЕНИЕ ИЗОБРАЖЕНИЯМИ
  FeedPost addLocalImage(File image) {
    final newLocalImages = localImages?.toList() ?? [];
    newLocalImages.add(image);
    return copyWith(localImages: newLocalImages);
  }

  FeedPost removeLocalImage(int index) {
    final newLocalImages = localImages?.toList() ?? [];
    if (index >= 0 && index < newLocalImages.length) {
      newLocalImages.removeAt(index);
    }
    return copyWith(localImages: newLocalImages);
  }

  FeedPost clearLocalImages() {
    return copyWith(localImages: []);
  }

  FeedPost updateUploadProgress(double progress) {
    return copyWith(uploadProgress: progress);
  }

  FeedPost setUploading(bool uploading) {
    return copyWith(isUploading: uploading);
  }

  FeedPost addUploadedImageData(Map<String, dynamic> imageData) {
    final newData = List<Map<String, dynamic>>.from(uploadedImagesData);
    newData.add(imageData);
    return copyWith(uploadedImagesData: newData);
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    title,
    content,
    createdAt,
    likesCount,
    commentsCount,
    localImages,
    isUploading,
    uploadProgress,
    isRepost,
    hashtags,
    originalPost,
    originalAuthor,
  ];

  @override
  String toString() {
    return 'FeedPost{id: $id, title: $title, author: $authorUsername, likes: $likesCount, comments: $commentsCount, isRepost: $isRepost}';
  }

  // 🔥 СТАТИЧЕСКИЕ МЕТОДЫ

  static FeedPost empty(String userId, String username) {
    return FeedPost(
      id: '',
      userId: userId,
      title: '',
      content: '',
      contentPreview: '',
      mediaUrls: [],
      likesCount: 0,
      commentsCount: 0,
      repostsCount: 0,
      viewsCount: 0,
      bookmarksCount: 0,
      isRepost: false,
      visibility: 'public',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      timeAgo: 'Только что',
      hashtags: [],
      author: {
        'id': userId,
        'username': username,
        'avatar_url': '',
        'first_name': '',
        'last_name': '',
      },
      interactions: {
        'is_liked': false,
        'is_bookmarked': false,
        'is_following': false,
        'is_owner': true,
      },
    );
  }

  // В файле feed_post.dart
  static FeedPost emptySimple() {
    return FeedPost(
      id: '',
      userId: '',
      title: '',
      content: '',
      contentPreview: '',
      mediaUrls: [],
      likesCount: 0,
      commentsCount: 0,
      repostsCount: 0,
      viewsCount: 0,
      bookmarksCount: 0,
      isRepost: false,
      visibility: 'public',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      timeAgo: 'Только что',
      hashtags: [],
      author: {
        'id': '',
        'username': 'Пользователь',
        'avatar_url': '',
        'first_name': '',
        'last_name': '',
      },
      interactions: {
        'is_liked': false,
        'is_bookmarked': false,
        'is_following': false,
        'is_owner': false,
      },
    );
  }

  static FeedPost fromMap(Map<String, dynamic> map) {
    return FeedPost.fromJson(map);
  }
}
