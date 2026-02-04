import 'package:equatable/equatable.dart';

abstract class FeedEvent extends Equatable {
  const FeedEvent();
}

// Загрузка ленты
class LoadFeedEvent extends FeedEvent {
  final bool refresh;

  const LoadFeedEvent({this.refresh = false});

  @override
  List<Object?> get props => [refresh];
}

// Подгрузка дополнительных постов
class LoadMoreFeedEvent extends FeedEvent {
  @override
  List<Object?> get props => [];
}

// Создание поста
class CreatePostEvent extends FeedEvent {
  final String content;
  final String? title;
  final List<String>? existingImageUrls;
  final List<String> hashtags;

  const CreatePostEvent({
    required this.content,
    this.title,
    this.existingImageUrls,
    this.hashtags = const [],
  });

  @override
  List<Object?> get props => [content, title, existingImageUrls, hashtags];
}

// Обновление поста
class UpdatePostEvent extends FeedEvent {
  final String postId;
  final String? title;
  final String? content;
  final List<String>? mediaUrls;
  final List<String>? hashtags;
  final String? visibility;

  const UpdatePostEvent({
    required this.postId,
    this.title,
    this.content,
    this.mediaUrls,
    this.hashtags,
    this.visibility,
  });

  @override
  List<Object?> get props => [
    postId,
    title,
    content,
    mediaUrls,
    hashtags,
    visibility,
  ];
}

// Удаление поста
class DeletePostEvent extends FeedEvent {
  final String postId;

  const DeletePostEvent({required this.postId});

  @override
  List<Object?> get props => [postId];
}

// Лайк/анлайк поста
class ToggleLikeEvent extends FeedEvent {
  final String postId;

  const ToggleLikeEvent({required this.postId});

  @override
  List<Object?> get props => [postId];
}

// Добавление/удаление закладки
class ToggleBookmarkEvent extends FeedEvent {
  final String postId;

  const ToggleBookmarkEvent({required this.postId});

  @override
  List<Object?> get props => [postId];
}

// РЕПОСТЫ
// Создание репоста
class CreateRepostEvent extends FeedEvent {
  final String originalPostId;
  final String? comment;
  final bool showOriginal;
  final List<String>? hashtags;

  const CreateRepostEvent({
    required this.originalPostId,
    this.comment,
    this.showOriginal = true,
    this.hashtags,
  });

  @override
  List<Object?> get props => [originalPostId, comment, showOriginal, hashtags];
}

// Загрузка репостов конкретного поста
class LoadRepostsEvent extends FeedEvent {
  final String postId;
  final int limit;
  final int offset;

  const LoadRepostsEvent({
    required this.postId,
    this.limit = 20,
    this.offset = 0,
  });

  @override
  List<Object?> get props => [postId, limit, offset];
}

// Переключение видимости оригинала в репосте
class ToggleRepostVisibilityEvent extends FeedEvent {
  final String repostId;
  final bool showOriginal;

  const ToggleRepostVisibilityEvent({
    required this.repostId,
    required this.showOriginal,
  });

  @override
  List<Object?> get props => [repostId, showOriginal];
}

// КОММЕНТАРИИ
// Создание комментария
class CreateCommentEvent extends FeedEvent {
  final String postId;
  final String content;
  final String? parentCommentId;

  const CreateCommentEvent({
    required this.postId,
    required this.content,
    this.parentCommentId,
  });

  @override
  List<Object?> get props => [postId, content, parentCommentId];
}

// Загрузка комментариев для поста
class LoadCommentsEvent extends FeedEvent {
  final String postId;
  final bool refresh;

  const LoadCommentsEvent({required this.postId, this.refresh = false});

  @override
  List<Object?> get props => [postId, refresh];
}

// Подгрузка дополнительных комментариев
class LoadMoreCommentsEvent extends FeedEvent {
  final String postId;

  const LoadMoreCommentsEvent({required this.postId});

  @override
  List<Object?> get props => [postId];
}

// Лайк/анлайк комментария
class ToggleCommentLikeEvent extends FeedEvent {
  final String commentId;

  const ToggleCommentLikeEvent({required this.commentId});

  @override
  List<Object?> get props => [commentId];
}

// Загрузка ответов на комментарий
class LoadCommentRepliesEvent extends FeedEvent {
  final String commentId;
  final String postId;
  final bool refresh;

  const LoadCommentRepliesEvent({
    required this.commentId,
    required this.postId,
    this.refresh = false,
  });

  @override
  List<Object?> get props => [commentId, refresh];
}

// ПОДПИСКИ
// Загрузка постов от подписок
class LoadSubscriptionsEvent extends FeedEvent {
  final bool refresh;

  const LoadSubscriptionsEvent({this.refresh = false});

  @override
  List<Object?> get props => [refresh];
}

// Загрузка рекомендаций
class LoadRecommendationsEvent extends FeedEvent {
  final bool refresh;

  const LoadRecommendationsEvent({this.refresh = false});

  @override
  List<Object?> get props => [refresh];
}

// Переключение подписки на пользователя
class ToggleFollowEvent extends FeedEvent {
  final String userId;

  const ToggleFollowEvent({required this.userId});

  @override
  List<Object?> get props => [userId];
}

// Загрузка подписок пользователя
class LoadUserSubscriptionsEvent extends FeedEvent {
  final String userId;

  const LoadUserSubscriptionsEvent({required this.userId});

  @override
  List<Object?> get props => [userId];
}

// Загрузка подписчиков пользователя
class LoadUserFollowersEvent extends FeedEvent {
  final String userId;

  const LoadUserFollowersEvent({required this.userId});

  @override
  List<Object?> get props => [userId];
}

// ХЕШТЕГИ
// Получение трендовых хештегов
class GetTrendingHashtagsEvent extends FeedEvent {
  const GetTrendingHashtagsEvent();

  @override
  List<Object?> get props => [];
}

// Получение постов по хештегу
class GetPostsByHashtagEvent extends FeedEvent {
  final String hashtag;

  const GetPostsByHashtagEvent({required this.hashtag});

  @override
  List<Object?> get props => [hashtag];
}

// ЗАКЛАДКИ
// Получение закладок пользователя
class LoadBookmarksEvent extends FeedEvent {
  final String? folder;

  const LoadBookmarksEvent({this.folder});

  @override
  List<Object?> get props => [folder];
}

// ПОИСК
class SearchEvent extends FeedEvent {
  final String query;
  final String type;

  const SearchEvent({required this.query, this.type = 'posts'});

  @override
  List<Object?> get props => [query, type];
}

// УВЕДОМЛЕНИЯ
class LoadNotificationsEvent extends FeedEvent {
  final bool unreadOnly;

  const LoadNotificationsEvent({this.unreadOnly = false});

  @override
  List<Object?> get props => [unreadOnly];
}

class MarkNotificationsReadEvent extends FeedEvent {
  final String? notificationId;
  final bool markAll;

  const MarkNotificationsReadEvent({this.notificationId, this.markAll = false});

  @override
  List<Object?> get props => [notificationId, markAll];
}

// Очистка состояния
class ClearFeedStateEvent extends FeedEvent {
  @override
  List<Object?> get props => [];
}

// Категории и фильтры
class ChangeFeedCategoryEvent extends FeedEvent {
  final String category;

  const ChangeFeedCategoryEvent({required this.category});

  @override
  List<Object?> get props => [category];
}

// Сортировка подписок
class SortSubscriptionsEvent extends FeedEvent {
  final String sortBy; // 'recent', 'popular', 'alphabetical'

  const SortSubscriptionsEvent({required this.sortBy});

  @override
  List<Object?> get props => [sortBy];
}

// Фильтрация подписок
class FilterSubscriptionsEvent extends FeedEvent {
  final String filter; // 'all', 'active', 'inactive'

  const FilterSubscriptionsEvent({required this.filter});

  @override
  List<Object?> get props => [filter];
}

// Обновление рекомендаций
class UpdateRecommendationsEvent extends FeedEvent {
  final String interactionType; // 'like', 'view', 'save', 'share'
  final String itemId;

  const UpdateRecommendationsEvent({
    required this.interactionType,
    required this.itemId,
  });

  @override
  List<Object?> get props => [interactionType, itemId];
}
