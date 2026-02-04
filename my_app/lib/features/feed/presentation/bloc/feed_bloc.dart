// lib/features/feed/presentation/bloc/feed_bloc.dart
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_app/features/feed/domain/usecases/get_feed.dart';
import 'package:my_app/features/feed/domain/usecases/create_post.dart';
import 'package:my_app/features/feed/domain/usecases/toggle_like.dart';
import 'package:my_app/features/feed/domain/usecases/toggle_bookmark.dart';
import 'package:my_app/features/feed/domain/usecases/create_repost.dart';
import 'package:my_app/features/feed/domain/usecases/get_trending_hashtags.dart';
import 'package:my_app/features/feed/domain/usecases/get_comments.dart';
import 'package:my_app/features/feed/domain/usecases/toggle_comment_like.dart';
import 'package:my_app/features/feed/domain/usecases/get_comment_replies.dart';
import 'package:my_app/features/feed/domain/usecases/create_comment.dart';
import '../../domain/entities/comment.dart';
import '../../domain/usecases/toggle_follow.dart';
import 'feed_event.dart';
import 'feed_state.dart';

class FeedBloc extends Bloc<FeedEvent, FeedState> {
  final GetFeed getFeed;
  final CreatePost createPost;
  final ToggleLike toggleLike;
  final ToggleBookmark toggleBookmark;
  final CreateRepost createRepost;
  final GetTrendingHashtags getTrendingHashtags;
  final GetComments getComments;
  final ToggleCommentLike toggleCommentLike;
  final GetCommentReplies getCommentReplies;
  final CreateComment createComment;
  final ToggleFollow toggleFollow;

  // 🔥 ИСПРАВЛЕНИЕ: Отдельные счетчики для разных категорий
  final Map<String, int> _categoryOffsets = {
    'all': 0,
    'subscriptions': 0,
    'bookmarks': 0,
    'recommendations': 0,
  };

  final int _limit = 20;
  final Map<String, int> _commentsOffset = {};
  final Map<String, int> _repliesOffset = {};

  // 🔥 ДОБАВЛЕНО: Текущая категория
  String _currentCategory = 'all';

  FeedBloc({
    required this.getFeed,
    required this.createPost,
    required this.toggleLike,
    required this.toggleBookmark,
    required this.createRepost,
    required this.getTrendingHashtags,
    required this.getComments,
    required this.toggleCommentLike,
    required this.getCommentReplies,
    required this.toggleFollow,
    required this.createComment,
  }) : super(const FeedState()) {
    on<LoadFeedEvent>(_onLoadFeed);
    on<LoadMoreFeedEvent>(_onLoadMoreFeed);
    on<CreatePostEvent>(_onCreatePost);
    on<ToggleLikeEvent>(_onToggleLike);
    on<ToggleBookmarkEvent>(_onToggleBookmark);
    on<CreateRepostEvent>(_onCreateRepost);
    on<CreateCommentEvent>(_onCreateComment);
    on<LoadCommentsEvent>(_onLoadComments);
    on<LoadMoreCommentsEvent>(_onLoadMoreComments);
    on<ToggleCommentLikeEvent>(_onToggleCommentLike);
    on<LoadCommentRepliesEvent>(_onLoadCommentReplies);
    on<GetTrendingHashtagsEvent>(_onGetTrendingHashtags);
    on<ToggleFollowEvent>(_onToggleFollow);
    on<LoadSubscriptionsEvent>(_onLoadSubscriptions);
    on<LoadBookmarksEvent>(_onLoadBookmarks);
    on<LoadRecommendationsEvent>(_onLoadRecommendations);
  }

  // 🔥 ИСПРАВЛЕНИЕ: Универсальный метод загрузки
  Future<void> _loadCategory(
    String category,
    bool refresh,
    Emitter<FeedState> emit,
    bool isLoadingMore,
  ) async {
    try {
      print(
        '📥 Загрузка категории: $category, refresh: $refresh, offset: ${_categoryOffsets[category]}',
      );

      // Обновляем текущую категорию
      _currentCategory = category;

      if (refresh || !isLoadingMore) {
        _categoryOffsets[category] = 0;
      }

      final currentOffset = _categoryOffsets[category] ?? 0;

      if (!isLoadingMore) {
        emit(
          state.copyWith(isLoading: true, isRefreshing: refresh, error: null),
        );
      } else {
        emit(state.copyWith(isLoadingMore: true, error: null));
      }

      // 🔥 ИСПРАВЛЕНИЕ: Используем правильные параметры для каждой категории
      final posts = await getFeed(
        limit: _limit,
        offset: currentOffset,
        category: _getApiCategory(category),
        sortBy: _getSortBy(category),
        refresh: refresh,
      );

      print('✅ Получено постов: ${posts.length}');

      // 🔥 ИСПРАВЛЕНИЕ: Обновляем offset только если получили посты
      if (posts.isNotEmpty) {
        _categoryOffsets[category] = currentOffset + posts.length;
      }

      // 🔥 ИСПРАВЛЕНИЕ: Правильное обновление состояния
      if (refresh || !isLoadingMore) {
        // Первая загрузка или обновление
        emit(
          state.copyWith(
            posts: posts,
            isLoading: false,
            isRefreshing: false,
            isLoadingMore: false,
            error: null,
          ),
        );
      } else {
        // Подгрузка дополнительных постов
        emit(
          state.copyWith(
            posts: [...state.posts, ...posts],
            isLoadingMore: false,
            error: null,
          ),
        );
      }
    } catch (e) {
      print('❌ Ошибка загрузки категории $category: $e');
      emit(
        state.copyWith(
          isLoading: false,
          isRefreshing: false,
          isLoadingMore: false,
          error: 'Ошибка загрузки: ${e.toString()}',
        ),
      );
    }
  }

  // 🔥 ВСПОМОГАТЕЛЬНЫЙ МЕТОД: Преобразование UI категории в API категорию
  String _getApiCategory(String uiCategory) {
    switch (uiCategory) {
      case 'subscriptions':
        return 'following';
      case 'bookmarks':
        return 'bookmarked';
      case 'recommendations':
        return 'recommended';
      default:
        return 'all';
    }
  }

  // 🔥 ВСПОМОГАТЕЛЬНЫЙ МЕТОД: Сортировка для каждой категории
  String _getSortBy(String category) {
    switch (category) {
      case 'recommendations':
        return 'recommended';
      default:
        return 'newest';
    }
  }

  Future<void> _onLoadFeed(LoadFeedEvent event, Emitter<FeedState> emit) async {
    await _loadCategory('all', event.refresh, emit, false);
  }

  Future<void> _onLoadMoreFeed(
    LoadMoreFeedEvent event,
    Emitter<FeedState> emit,
  ) async {
    await _loadCategory(_currentCategory, false, emit, true);
  }

  // 🔥 НОВЫЕ МЕТОДЫ ДЛЯ КАТЕГОРИЙ
  Future<void> _onLoadSubscriptions(
    LoadSubscriptionsEvent event,
    Emitter<FeedState> emit,
  ) async {
    await _loadCategory('subscriptions', event.refresh, emit, false);
  }

  Future<void> _onLoadBookmarks(
    LoadBookmarksEvent event,
    Emitter<FeedState> emit,
  ) async {
    await _loadCategory('bookmarks', false, emit, false);
  }

  Future<void> _onLoadRecommendations(
    LoadRecommendationsEvent event,
    Emitter<FeedState> emit,
  ) async {
    await _loadCategory('recommendations', event.refresh, emit, false);
  }

  Future<void> _onToggleFollow(
    ToggleFollowEvent event,
    Emitter<FeedState> emit,
  ) async {
    try {
      print('👥 BLoC: Toggling follow for user: ${event.userId}');

      final result = await toggleFollow(event.userId);

      result.fold(
        (failure) {
          print('❌ BLoC: Toggle follow failed: $failure');
          emit(state.copyWith(error: 'Ошибка подписки: ${failure.toString()}'));
        },
        (_) {
          // Обновляем состояние подписки
          final updatedFollowingUsers = Map<String, bool>.from(
            state.followingUsers,
          );
          final currentFollowState =
              updatedFollowingUsers[event.userId] ?? false;
          updatedFollowingUsers[event.userId] = !currentFollowState;

          // Обновляем посты, чтобы изменить isFollowing у автора
          final updatedPosts = state.posts.map((post) {
            if (post.userId == event.userId) {
              return post.updateFollowing(following: !currentFollowState);
            }
            return post;
          }).toList();

          print(
            '✅ BLoC: Follow toggled successfully. New state: ${!currentFollowState}',
          );

          emit(
            state.copyWith(
              posts: updatedPosts,
              followingUsers: updatedFollowingUsers,
              successMessage: !currentFollowState
                  ? 'Вы подписались'
                  : 'Вы отписались',
              error: null,
            ),
          );

          // Очищаем сообщение через 3 секунды
          Future.delayed(const Duration(seconds: 3), () {
            if (!isClosed) {
              emit(state.copyWith(successMessage: null));
            }
          });
        },
      );
    } catch (e) {
      print('❌ BLoC: Error in toggle follow: $e');
      emit(state.copyWith(error: 'Ошибка подписки/отписки: ${e.toString()}'));
    }
  }

  Future<void> _onCreatePost(
    CreatePostEvent event,
    Emitter<FeedState> emit,
  ) async {
    try {
      final newPost = await createPost(
        content: event.content,
        title: event.title,
        existingImageUrls: event.existingImageUrls ?? [],
        hashtags: event.hashtags,
        visibility: 'public',
      );

      // 🔥 ИСПРАВЛЕНИЕ: Сбрасываем offset при создании нового поста
      _categoryOffsets['all'] = 0;

      emit(
        state.copyWith(
          posts: [newPost, ...state.posts],
          successMessage: 'Пост успешно создан!',
          error: null,
        ),
      );

      await Future.delayed(const Duration(seconds: 3));
      emit(state.copyWith(successMessage: null));
    } catch (e) {
      emit(state.copyWith(error: 'Ошибка создания поста: ${e.toString()}'));
    }
  }

  Future<void> _onToggleLike(
    ToggleLikeEvent event,
    Emitter<FeedState> emit,
  ) async {
    try {
      await toggleLike(event.postId);

      final updatedPosts = state.posts.map((post) {
        if (post.id == event.postId) {
          final newLikedState = !post.isLiked;
          return post.updateLikes(liked: newLikedState);
        }
        return post;
      }).toList();

      emit(state.copyWith(posts: updatedPosts, error: null));
    } catch (e) {
      emit(state.copyWith(error: 'Ошибка лайка: ${e.toString()}'));
    }
  }

  Future<void> _onToggleBookmark(
    ToggleBookmarkEvent event,
    Emitter<FeedState> emit,
  ) async {
    try {
      await toggleBookmark(postId: event.postId);

      final updatedPosts = state.posts.map((post) {
        if (post.id == event.postId) {
          final newBookmarkedState = !post.isBookmarked;
          return post.updateBookmark(bookmarked: newBookmarkedState);
        }
        return post;
      }).toList();

      emit(state.copyWith(posts: updatedPosts, error: null));
    } catch (e) {
      emit(state.copyWith(error: 'Ошибка закладки: ${e.toString()}'));
    }
  }

  Future<void> _onCreateRepost(
    CreateRepostEvent event,
    Emitter<FeedState> emit,
  ) async {
    try {
      emit(state.copyWith(isLoading: true, error: null));

      final result = await createRepost(
        originalPostId: event.originalPostId,
        comment: event.comment,
        showOriginal: true,
        hashtags: [],
      );

      result.fold(
        (failure) {
          emit(state.copyWith(isLoading: false, error: failure.toString()));
        },
        (repost) {
          // Обновляем оригинальный пост (увеличиваем счетчик репостов)
          final updatedPosts = state.posts.map((post) {
            if (post.id == event.originalPostId) {
              return post.updateRepostsCount(delta: 1);
            }
            return post;
          }).toList();

          // Добавляем репост в начало ленты
          emit(
            state.copyWith(
              posts: [repost, ...updatedPosts],
              isLoading: false,
              successMessage: event.comment == null
                  ? 'Пост репостнут!'
                  : 'Цитата опубликована!',
              error: null,
            ),
          );

          _clearSuccessMessage(emit);
        },
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          error: 'Ошибка репоста: ${e.toString()}',
        ),
      );
    }
  }

  Future<void> _onCreateComment(
    CreateCommentEvent event,
    Emitter<FeedState> emit,
  ) async {
    try {
      final updatedPostingComment = Map<String, bool>.from(
        state.postingComment,
      );
      updatedPostingComment[event.postId] = true;

      emit(state.copyWith(postingComment: updatedPostingComment, error: null));

      final newComment = await createComment(
        postId: event.postId,
        content: event.content,
        parentCommentId: event.parentCommentId,
      );

      final updatedCommentsByPostId = Map<String, List<Comment>>.from(
        state.commentsByPostId,
      );

      if (event.parentCommentId == null) {
        final existingComments = updatedCommentsByPostId[event.postId] ?? [];
        updatedCommentsByPostId[event.postId] = [
          newComment,
          ...existingComments,
        ];
      } else {
        final updatedRepliesByCommentId = Map<String, List<Comment>>.from(
          state.repliesByCommentId,
        );
        final existingReplies =
            updatedRepliesByCommentId[event.parentCommentId!] ?? [];
        updatedRepliesByCommentId[event.parentCommentId!] = [
          newComment,
          ...existingReplies,
        ];

        final updatedComments = (updatedCommentsByPostId[event.postId] ?? [])
            .map((comment) {
              if (comment.id == event.parentCommentId) {
                return comment.incrementReplies();
              }
              return comment;
            })
            .toList();
        updatedCommentsByPostId[event.postId] = updatedComments;

        emit(state.copyWith(repliesByCommentId: updatedRepliesByCommentId));
      }

      final updatedPosts = state.posts.map((post) {
        if (post.id == event.postId) {
          return post.updateCommentsCount(delta: 1);
        }
        return post;
      }).toList();

      updatedPostingComment[event.postId] = false;

      emit(
        state.copyWith(
          posts: updatedPosts,
          commentsByPostId: updatedCommentsByPostId,
          postingComment: updatedPostingComment,
          successMessage: 'Комментарий успешно добавлен!',
          error: null,
        ),
      );

      await Future.delayed(const Duration(seconds: 3));
      emit(state.copyWith(successMessage: null));
    } catch (e) {
      final updatedPostingComment = Map<String, bool>.from(
        state.postingComment,
      );
      updatedPostingComment[event.postId] = false;

      emit(
        state.copyWith(
          postingComment: updatedPostingComment,
          error: 'Ошибка создания комментария: ${e.toString()}',
        ),
      );
    }
  }

  Future<void> _onLoadComments(
    LoadCommentsEvent event,
    Emitter<FeedState> emit,
  ) async {
    try {
      if (state.isCommentsLoading(event.postId)) {
        print(
          '⚠️ Comments already loading for post ${event.postId}, skipping...',
        );
        return;
      }

      final existingComments = state.getCommentsForPost(event.postId);
      if (!event.refresh && existingComments.isNotEmpty) {
        print(
          '📊 Using existing comments for post ${event.postId}, count: ${existingComments.length}',
        );
        return;
      }

      final updatedLoadingComments = Map<String, bool>.from(
        state.loadingComments,
      );
      updatedLoadingComments[event.postId] = true;

      emit(
        state.copyWith(loadingComments: updatedLoadingComments, error: null),
      );

      final currentOffset = event.refresh
          ? 0
          : (_commentsOffset[event.postId] ?? 0);

      final comments = await getComments(
        postId: event.postId,
        limit: _limit,
        offset: currentOffset,
        parentCommentId: null,
      );

      _commentsOffset[event.postId] = currentOffset + comments.length;

      final updatedCommentsByPostId = Map<String, List<Comment>>.from(
        state.commentsByPostId,
      );

      if (event.refresh) {
        updatedCommentsByPostId[event.postId] = comments;
        print(
          '🔄 LoadComments: Refreshed comments for post ${event.postId}, count: ${comments.length}',
        );
      } else if (!updatedCommentsByPostId.containsKey(event.postId)) {
        updatedCommentsByPostId[event.postId] = comments;
        print(
          '📥 LoadComments: First load for post ${event.postId}, count: ${comments.length}',
        );
      } else {
        final existingComments = updatedCommentsByPostId[event.postId] ?? [];
        final existingIds = existingComments.map((c) => c.id).toSet();
        final newComments = comments
            .where((c) => !existingIds.contains(c.id))
            .toList();

        updatedCommentsByPostId[event.postId] = [
          ...existingComments,
          ...newComments,
        ];
        print(
          '➕ LoadComments: Added ${newComments.length} new comments to post ${event.postId}, total: ${updatedCommentsByPostId[event.postId]!.length}',
        );
      }

      updatedLoadingComments[event.postId] = false;

      emit(
        state.copyWith(
          commentsByPostId: updatedCommentsByPostId,
          loadingComments: updatedLoadingComments,
          error: null,
        ),
      );
    } catch (e) {
      final updatedLoadingComments = Map<String, bool>.from(
        state.loadingComments,
      );
      updatedLoadingComments[event.postId] = false;

      emit(
        state.copyWith(
          loadingComments: updatedLoadingComments,
          error: 'Ошибка загрузки комментариев: ${e.toString()}',
        ),
      );
    }
  }

  Future<void> _onLoadMoreComments(
    LoadMoreCommentsEvent event,
    Emitter<FeedState> emit,
  ) async {
    try {
      final currentOffset = _commentsOffset[event.postId] ?? 0;

      final comments = await getComments(
        postId: event.postId,
        limit: _limit,
        offset: currentOffset,
        parentCommentId: null,
      );

      _commentsOffset[event.postId] = currentOffset + comments.length;

      final updatedCommentsByPostId = Map<String, List<Comment>>.from(
        state.commentsByPostId,
      );
      final existingComments = updatedCommentsByPostId[event.postId] ?? [];

      final existingIds = existingComments.map((c) => c.id).toSet();
      final newComments = comments
          .where((c) => !existingIds.contains(c.id))
          .toList();

      updatedCommentsByPostId[event.postId] = [
        ...existingComments,
        ...newComments,
      ];

      emit(
        state.copyWith(commentsByPostId: updatedCommentsByPostId, error: null),
      );
    } catch (e) {
      emit(
        state.copyWith(error: 'Ошибка подгрузки комментариев: ${e.toString()}'),
      );
    }
  }

  Future<void> _onToggleCommentLike(
    ToggleCommentLikeEvent event,
    Emitter<FeedState> emit,
  ) async {
    try {
      print('🎯 BLoC: Toggling comment like for ${event.commentId}');

      final updatedComment = await toggleCommentLike(
        commentId: event.commentId,
        action: 'toggle',
      );

      print(
        '✅ BLoC: Received updated comment: ${updatedComment.id}, liked: ${updatedComment.isLiked}, likes: ${updatedComment.likesCount}',
      );

      final updatedCommentsByPostId = Map<String, List<Comment>>.from(
        state.commentsByPostId,
      );

      bool foundAndUpdated = false;

      for (final postId in updatedCommentsByPostId.keys) {
        final comments = updatedCommentsByPostId[postId] ?? [];
        final updatedComments = comments.map((comment) {
          if (comment.id == event.commentId) {
            foundAndUpdated = true;
            print('🔄 BLoC: Updated comment in post $postId');
            return updatedComment;
          }
          return comment;
        }).toList();
        updatedCommentsByPostId[postId] = updatedComments;
      }

      if (!foundAndUpdated) {
        print(
          '⚠️ BLoC: Comment ${event.commentId} not found in commentsByPostId',
        );
      }

      final updatedRepliesByCommentId = Map<String, List<Comment>>.from(
        state.repliesByCommentId,
      );

      for (final parentCommentId in updatedRepliesByCommentId.keys) {
        final replies = updatedRepliesByCommentId[parentCommentId] ?? [];
        final updatedReplies = replies.map((reply) {
          if (reply.id == event.commentId) {
            print('🔄 BLoC: Updated reply in parent comment $parentCommentId');
            return updatedComment;
          }
          return reply;
        }).toList();
        updatedRepliesByCommentId[parentCommentId] = updatedReplies;
      }

      emit(
        state.copyWith(
          commentsByPostId: updatedCommentsByPostId,
          repliesByCommentId: updatedRepliesByCommentId,
          error: null,
        ),
      );

      print('✅ BLoC: State updated successfully');
    } catch (e) {
      print('❌ BLoC: Error toggling comment like: $e');
      emit(state.copyWith(error: 'Ошибка лайка комментария: ${e.toString()}'));
    }
  }

  Future<void> _onLoadCommentReplies(
    LoadCommentRepliesEvent event,
    Emitter<FeedState> emit,
  ) async {
    try {
      if (state.isCommentRepliesLoading(event.commentId)) {
        print(
          '⚠️ Comment replies already loading for ${event.commentId}, skipping...',
        );
        return;
      }

      final updatedLoadingCommentReplies = Map<String, bool>.from(
        state.loadingCommentReplies,
      );
      updatedLoadingCommentReplies[event.commentId] = true;

      emit(
        state.copyWith(
          loadingCommentReplies: updatedLoadingCommentReplies,
          error: null,
        ),
      );

      final currentOffset = event.refresh
          ? 0
          : (_repliesOffset[event.commentId] ?? 0);

      final replies = await getCommentReplies(
        commentId: event.commentId,
        postId: event.postId,
        limit: _limit,
        offset: currentOffset,
      );

      _repliesOffset[event.commentId] = currentOffset + replies.length;

      final updatedRepliesByCommentId = Map<String, List<Comment>>.from(
        state.repliesByCommentId,
      );

      if (event.refresh ||
          !updatedRepliesByCommentId.containsKey(event.commentId)) {
        updatedRepliesByCommentId[event.commentId] = replies;
        print(
          '🔄 LoadCommentReplies: ${event.refresh ? 'Refreshed' : 'Loaded'} replies for comment ${event.commentId}, count: ${replies.length}',
        );
      } else {
        final existingReplies =
            updatedRepliesByCommentId[event.commentId] ?? [];
        final existingIds = existingReplies.map((r) => r.id).toSet();
        final newReplies = replies
            .where((r) => !existingIds.contains(r.id))
            .toList();

        updatedRepliesByCommentId[event.commentId] = [
          ...existingReplies,
          ...newReplies,
        ];
        print(
          '➕ LoadCommentReplies: Added ${newReplies.length} new replies to comment ${event.commentId}, total: ${updatedRepliesByCommentId[event.commentId]!.length}',
        );
      }

      updatedLoadingCommentReplies[event.commentId] = false;

      emit(
        state.copyWith(
          repliesByCommentId: updatedRepliesByCommentId,
          loadingCommentReplies: updatedLoadingCommentReplies,
          error: null,
        ),
      );
    } catch (e) {
      final updatedLoadingCommentReplies = Map<String, bool>.from(
        state.loadingCommentReplies,
      );
      updatedLoadingCommentReplies[event.commentId] = false;

      emit(
        state.copyWith(
          loadingCommentReplies: updatedLoadingCommentReplies,
          error: 'Ошибка загрузки ответов: ${e.toString()}',
        ),
      );
    }
  }

  void _clearSuccessMessage(Emitter<FeedState> emit) {
    Future.delayed(const Duration(seconds: 3), () {
      if (!isClosed) {
        emit(state.copyWith(successMessage: null));
      }
    });
  }

  Future<void> _onGetTrendingHashtags(
    GetTrendingHashtagsEvent event,
    Emitter<FeedState> emit,
  ) async {
    try {
      final hashtags = await getTrendingHashtags(period: 'daily');

      emit(state.copyWith(trendingHashtags: hashtags, error: null));
    } catch (e) {
      emit(state.copyWith(error: 'Ошибка загрузки хештегов: ${e.toString()}'));
    }
  }
}
