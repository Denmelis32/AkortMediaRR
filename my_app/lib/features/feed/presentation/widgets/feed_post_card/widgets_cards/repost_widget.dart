import 'package:flutter/material.dart';
import 'package:my_app/features/feed/domain/entities/feed_post.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_app/features/feed/presentation/bloc/feed_bloc.dart';
import 'package:my_app/features/feed/presentation/bloc/feed_event.dart';
import 'package:my_app/features/feed/presentation/widgets/feed_post_card/widgets_cards/comments_bottom_sheet.dart';
import 'package:my_app/features/feed/presentation/widgets/feed_post_card/widgets_cards/media_viewer.dart';
import 'package:my_app/features/feed/presentation/widgets/feed_post_card/widgets_cards/repost_dialog.dart';

class RepostWidget extends StatelessWidget {
  final FeedPost post;
  final VoidCallback? onTap;
  final bool showOriginalMedia;
  final Function(String)? onHashtagTap;
  final Function(String, int)? onImageTap;
  final bool showActionButtons;
  final VoidCallback? onShowPostMenu;

  const RepostWidget({
    Key? key,
    required this.post,
    this.onTap,
    this.showOriginalMedia = true,
    this.onHashtagTap,
    this.onImageTap,
    this.showActionButtons = false,
    this.onShowPostMenu,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isQuoteRepost =
        post.isRepost && (post.repostComment?.isNotEmpty == true);
    final hasOriginalContent = post.originalPostContent?.isNotEmpty == true;
    final hasOriginalMedia = post.originalPostMediaUrls.isNotEmpty;
    final hasOriginalHashtags = post.originalPostHashtagNames.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Аватар и информация автора репоста
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: NetworkImage(_getSafeAvatar(post)),
                  child: _getSafeAvatar(post).contains('placeholder')
                      ? Icon(
                          Icons.person,
                          size: 20,
                          color: Colors.grey.shade400,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getSafeAuthorName(post),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _getSafeTimeAgo(post),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (onShowPostMenu != null)
                            IconButton(
                              icon: const Icon(
                                Icons.more_horiz,
                                size: 20,
                                color: Colors.grey,
                              ),
                              onPressed: onShowPostMenu,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ],
            ),

            // Информация о репосте
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 12, left: 32),
              child: Row(
                children: [
                  Icon(
                    isQuoteRepost ? Icons.format_quote : Icons.repeat,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 6),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: isQuoteRepost
                              ? 'процитировал(а)'
                              : 'репостнул(а)',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),

            // Комментарий пользователя (только для цитаты)
            if (isQuoteRepost && post.repostComment?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(bottom: 12, left: 32),
                child: Text(
                  post.repostComment!,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: Colors.black87,
                  ),
                ),
              ),

            // Оригинальный пост
            if (post.showOriginal == true && hasOriginalContent)
              Padding(
                padding: const EdgeInsets.only(left: 32),
                child: _buildOriginalPost(),
              ),

            // Кнопки действий (если нужно)
            if (showActionButtons)
              Padding(
                padding: const EdgeInsets.only(left: 32, top: 12),
                child: _buildActionButtons(context),
              ),
          ],
        ),
      ),
    );
  }

  // Безопасное получение данных
  String _getSafeAuthorName(FeedPost post) {
    try {
      return post.authorUsername.isNotEmpty
          ? post.authorUsername
          : 'Пользователь';
    } catch (e) {
      return 'Пользователь';
    }
  }

  String _getSafeAvatar(FeedPost post) {
    try {
      return post.authorAvatar.isNotEmpty
          ? post.authorAvatar
          : 'https://via.placeholder.com/150';
    } catch (e) {
      return 'https://via.placeholder.com/150';
    }
  }

  String _getSafeTimeAgo(FeedPost post) {
    try {
      return post.timeAgo.isNotEmpty ? post.timeAgo : 'Недавно';
    } catch (e) {
      return 'Недавно';
    }
  }

  // Оригинальный пост
  Widget _buildOriginalPost() {
    final hasMedia = post.originalPostMediaUrls.isNotEmpty;
    final hasHashtags = post.originalPostHashtagNames.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Шапка оригинального поста
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                // Аватар автора
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: post.originalAuthorAvatar != null
                      ? NetworkImage(post.originalAuthorAvatar!)
                      : null,
                  child: post.originalAuthorAvatar == null
                      ? Icon(
                          Icons.person,
                          size: 16,
                          color: Colors.grey.shade400,
                        )
                      : null,
                ),
                const SizedBox(width: 8),
                // Информация об авторе
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.originalAuthorUsername ?? 'Автор',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      if (post.originalPostCreatedAt != null)
                        Text(
                          _formatDate(post.originalPostCreatedAt!),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Контент оригинала
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Текст оригинала
                if (post.originalPostContent?.isNotEmpty == true)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      post.originalPostContent!,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.5,
                        color: Colors.black87,
                      ),
                    ),
                  ),

                // Медиа оригинала (фото)
                if (showOriginalMedia && hasMedia) _buildOriginalMedia(),

                // Хештеги оригинала
                if (hasHashtags)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildOriginalHashtags(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Медиа оригинального поста
  Widget _buildOriginalMedia() {
    final mediaUrls = post.originalPostMediaUrls;
    if (mediaUrls.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
          child: Stack(
            children: [
              Image.network(
                mediaUrls.first,
                fit: BoxFit.cover,
                width: double.infinity,
                height: 180,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    height: 180,
                    color: Colors.grey.shade100,
                    child: Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                            : null,
                        color: Colors.blue,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 180,
                    color: Colors.grey.shade100,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image,
                            color: Colors.grey,
                            size: 32,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Не удалось загрузить',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (onImageTap != null)
                Positioned(
                  bottom: 6,
                  right: 6,
                  child: GestureDetector(
                    onTap: () => onImageTap?.call(mediaUrls.first, 0),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.fullscreen,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Хештеги оригинального поста
  Widget _buildOriginalHashtags() {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: post.originalPostHashtagNames.map((hashtag) {
        return GestureDetector(
          onTap: () => onHashtagTap?.call(hashtag),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.blue.withOpacity(0.2)),
            ),
            child: Text(
              '#$hashtag',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.blue,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // Кнопки действий
  Widget _buildActionButtons(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildActionButtonWithCounter(
          icon: post.isLiked ? Icons.favorite : Icons.favorite_border,
          activeIcon: Icons.favorite,
          isActive: post.isLiked,
          count: post.likesCount,
          onTap: () {
            context.read<FeedBloc>().add(ToggleLikeEvent(postId: post.id));
          },
          activeColor: Colors.red,
          iconSize: 20,
        ),

        _buildActionButtonWithCounter(
          icon: Icons.comment_outlined,
          activeIcon: Icons.comment,
          isActive: post.commentsCount > 0,
          count: post.commentsCount,
          onTap: () {
            _showCommentsSheet(context);
          },
          activeColor: Colors.blue,
          iconSize: 20,
        ),

        _buildActionButtonWithCounter(
          icon: Icons.repeat,
          activeIcon: Icons.repeat,
          isActive: post.repostsCount > 0,
          count: post.repostsCount,
          onTap: () {
            showDialog(
              context: context,
              builder: (context) => RepostDialog(
                postId: post.id,
                originalContent: post.isRepost
                    ? post.originalPostContent
                    : post.content,
                originalAuthor: post.isRepost
                    ? post.originalAuthorUsername
                    : _getSafeAuthorName(post),
                originalAvatar: post.isRepost
                    ? post.originalAuthorAvatar
                    : _getSafeAvatar(post),
                originalHashtags: post.isRepost
                    ? post.originalPostHashtagNames
                    : post.hashtagNames,
                isQuoteRepost: false,
              ),
            );
          },
          activeColor: Colors.green,
          iconSize: 20,
        ),

        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              context.read<FeedBloc>().add(
                ToggleBookmarkEvent(postId: post.id),
              );
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                post.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                size: 20,
                color: post.isBookmarked ? Colors.blue : Colors.grey.shade600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtonWithCounter({
    required IconData icon,
    required IconData activeIcon,
    required bool isActive,
    required int count,
    required VoidCallback onTap,
    required Color activeColor,
    double iconSize = 20,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActive ? activeIcon : icon,
                size: iconSize,
                color: isActive ? activeColor : Colors.grey.shade600,
              ),
              const SizedBox(width: 4),
              if (count > 0)
                Text(
                  _formatCount(count),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isActive ? activeColor : Colors.grey.shade700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatCount(int count) {
    try {
      if (count >= 1000000) {
        return '${(count / 1000000).toStringAsFixed(1)}M';
      } else if (count >= 1000) {
        return '${(count / 1000).toStringAsFixed(1)}K';
      }
      return count.toString();
    } catch (e) {
      return count.toString();
    }
  }

  void _showCommentsSheet(BuildContext context) {
    try {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => CommentsBottomSheet(postId: post.id),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось открыть комментарии: ${e.toString()}'),
        ),
      );
    }
  }

  String _formatDate(DateTime date) {
    try {
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays > 365) {
        return '${(difference.inDays / 365).floor()}г назад';
      } else if (difference.inDays > 30) {
        return '${(difference.inDays / 30).floor()}мес назад';
      } else if (difference.inDays > 0) {
        return '${difference.inDays}д назад';
      } else if (difference.inHours > 0) {
        return '${difference.inHours}ч назад';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes}мин назад';
      } else {
        return 'Только что';
      }
    } catch (e) {
      return 'Недавно';
    }
  }
}
