import 'package:equatable/equatable.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/entities/hashtag.dart';
import '../../domain/entities/comment.dart';

class FeedState extends Equatable {
  final List<FeedPost> posts;
  final bool isLoading;
  final bool isRefreshing;
  final bool isLoadingMore;
  final String? error;
  final String? successMessage;

  // Хештеги
  final List<Hashtag> trendingHashtags;
  final Map<String, List<FeedPost>> postsByHashtag;

  // Комментарии по postId
  final Map<String, List<Comment>> commentsByPostId;
  final Map<String, bool> loadingComments;
  final Map<String, bool> loadingCommentReplies;
  final Map<String, List<Comment>> repliesByCommentId;
  final Map<String, bool> postingComment;

  // РЕПОСТЫ
  final Map<String, List<FeedPost>> repostsByPostId;
  final Map<String, bool> loadingReposts;

  // Закладки
  final List<FeedPost> bookmarks;
  final bool loadingBookmarks;

  // Подписки
  final Map<String, bool> followingUsers;

  // Поиск
  final Map<String, dynamic> searchResults;
  final bool searching;

  // Уведомления
  final List<Map<String, dynamic>> notifications;
  final int unreadNotificationsCount;
  final bool loadingNotifications;

  const FeedState({
    this.posts = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.error,
    this.successMessage,

    this.trendingHashtags = const [],
    this.postsByHashtag = const {},

    this.commentsByPostId = const {},
    this.loadingComments = const {},
    this.loadingCommentReplies = const {},
    this.repliesByCommentId = const {},
    this.postingComment = const {},

    this.repostsByPostId = const {},
    this.loadingReposts = const {},

    this.bookmarks = const [],
    this.loadingBookmarks = false,

    this.followingUsers = const {},

    this.searchResults = const {},
    this.searching = false,

    this.notifications = const [],
    this.unreadNotificationsCount = 0,
    this.loadingNotifications = false,
  });

  // Геттер для получения комментариев конкретного поста
  List<Comment> getCommentsForPost(String postId) {
    return commentsByPostId[postId] ?? [];
  }

  // Геттер для получения ответов на конкретный комментарий
  List<Comment> getRepliesForComment(String commentId) {
    return repliesByCommentId[commentId] ?? [];
  }

  // Геттер для получения репостов конкретного поста
  List<FeedPost> getRepostsForPost(String postId) {
    return repostsByPostId[postId] ?? [];
  }

  // Проверка загрузки комментариев для поста
  bool isCommentsLoading(String postId) {
    return loadingComments[postId] ?? false;
  }

  // Проверка загрузки ответов для комментария
  bool isCommentRepliesLoading(String commentId) {
    return loadingCommentReplies[commentId] ?? false;
  }

  // Проверка загрузки репостов для поста
  bool isRepostsLoading(String postId) {
    return loadingReposts[postId] ?? false;
  }

  // Проверка создания комментария
  bool isPostingComment(String postId) {
    return postingComment[postId] ?? false;
  }

  // Проверка, подписан ли пользователь на другого
  bool isFollowing(String userId) {
    return followingUsers[userId] ?? false;
  }

  @override
  List<Object?> get props => [
    posts,
    isLoading,
    isRefreshing,
    isLoadingMore,
    error,
    successMessage,
    trendingHashtags,
    postsByHashtag,
    commentsByPostId,
    loadingComments,
    loadingCommentReplies,
    repliesByCommentId,
    postingComment,
    repostsByPostId,
    loadingReposts,
    bookmarks,
    loadingBookmarks,
    followingUsers,
    searchResults,
    searching,
    notifications,
    unreadNotificationsCount,
    loadingNotifications,
  ];

  FeedState copyWith({
    List<FeedPost>? posts,
    bool? isLoading,
    bool? isRefreshing,
    bool? isLoadingMore,
    String? error,
    String? successMessage,

    List<Hashtag>? trendingHashtags,
    Map<String, List<FeedPost>>? postsByHashtag,

    Map<String, List<Comment>>? commentsByPostId,
    Map<String, bool>? loadingComments,
    Map<String, bool>? loadingCommentReplies,
    Map<String, List<Comment>>? repliesByCommentId,
    Map<String, bool>? postingComment,

    Map<String, List<FeedPost>>? repostsByPostId,
    Map<String, bool>? loadingReposts,

    List<FeedPost>? bookmarks,
    bool? loadingBookmarks,

    Map<String, bool>? followingUsers,

    Map<String, dynamic>? searchResults,
    bool? searching,

    List<Map<String, dynamic>>? notifications,
    int? unreadNotificationsCount,
    bool? loadingNotifications,
  }) {
    return FeedState(
      posts: posts ?? this.posts,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
      successMessage: successMessage,

      trendingHashtags: trendingHashtags ?? this.trendingHashtags,
      postsByHashtag: postsByHashtag ?? this.postsByHashtag,

      commentsByPostId: commentsByPostId ?? this.commentsByPostId,
      loadingComments: loadingComments ?? this.loadingComments,
      loadingCommentReplies:
          loadingCommentReplies ?? this.loadingCommentReplies,
      repliesByCommentId: repliesByCommentId ?? this.repliesByCommentId,
      postingComment: postingComment ?? this.postingComment,

      repostsByPostId: repostsByPostId ?? this.repostsByPostId,
      loadingReposts: loadingReposts ?? this.loadingReposts,

      bookmarks: bookmarks ?? this.bookmarks,
      loadingBookmarks: loadingBookmarks ?? this.loadingBookmarks,

      followingUsers: followingUsers ?? this.followingUsers,

      searchResults: searchResults ?? this.searchResults,
      searching: searching ?? this.searching,

      notifications: notifications ?? this.notifications,
      unreadNotificationsCount:
          unreadNotificationsCount ?? this.unreadNotificationsCount,
      loadingNotifications: loadingNotifications ?? this.loadingNotifications,
    );
  }
}
