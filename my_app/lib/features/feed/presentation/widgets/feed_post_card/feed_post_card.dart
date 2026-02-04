import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_app/features/feed/domain/entities/feed_post.dart';
import 'package:my_app/features/feed/presentation/bloc/feed_bloc.dart';
import 'package:my_app/features/feed/presentation/bloc/feed_event.dart';
import 'package:my_app/features/feed/presentation/widgets/feed_post_card/widgets_cards/comments_bottom_sheet.dart';
import 'package:my_app/features/feed/presentation/widgets/feed_post_card/widgets_cards/media_viewer.dart';
import 'package:my_app/features/feed/presentation/widgets/feed_post_card/widgets_cards/repost_dialog.dart';
import 'package:my_app/features/feed/presentation/widgets/feed_post_card/widgets_cards/repost_widget.dart';

class FeedPostCard extends StatefulWidget {
  final FeedPost post;
  final ScrollController scrollController;
  final bool? showFullContent;
  final Function(String)? onHashtagTap;
  final Function(String, int)? onImageTap;
  final int? maxLines;

  const FeedPostCard({
    Key? key,
    required this.post,
    required this.scrollController,
    this.showFullContent,
    this.onHashtagTap,
    this.onImageTap,
    this.maxLines = 4,
  }) : super(key: key);

  @override
  State<FeedPostCard> createState() => _FeedPostCardState();
}

class _FeedPostCardState extends State<FeedPostCard> {
  bool _isExpanded = false;
  bool _isTextOverflowing = false;
  late final GlobalKey _textKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkTextOverflow();
    });
  }

  void _checkTextOverflow() {
    final renderBox = _textKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final text = _getSafeContent(widget.post);
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 16,
          height: 1.6,
          color: Color(0xFF1A1A1A),
        ),
      ),
      maxLines: widget.maxLines,
      textDirection: TextDirection.ltr,
    );

    textPainter.layout(maxWidth: renderBox.size.width);
    setState(() {
      _isTextOverflowing = textPainter.didExceedMaxLines;
    });
  }

  String _getSafeContent(FeedPost post) {
    try {
      return post.content.isNotEmpty ? post.content : '';
    } catch (e) {
      return '';
    }
  }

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
          : 'https://ui-avatars.com/api/?name=${_getSafeAuthorName(post)}&background=667eea&color=fff';
    } catch (e) {
      return 'https://ui-avatars.com/api/?name=User&background=667eea&color=fff';
    }
  }

  String _getSafeTimeAgo(FeedPost post) {
    try {
      return post.timeAgo.isNotEmpty ? post.timeAgo : 'Только что';
    } catch (e) {
      return 'Только что';
    }
  }

  void _showCommentsSheet(BuildContext context) {
    try {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => CommentsBottomSheet(postId: widget.post.id),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось открыть комментарии'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildContentWithReadMore(String text) {
    final safeText = text.isNotEmpty ? text : '';
    if (safeText.isEmpty) return const SizedBox();

    final shouldTruncate =
        !_isExpanded && widget.showFullContent != true && _isTextOverflowing;

    final displayText = shouldTruncate && safeText.length > 200
        ? '${safeText.substring(0, 200)}...'
        : safeText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          key: _textKey,
          child: Text(
            displayText,
            style: const TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Color(0xFF1A1A1A),
            ),
            maxLines: _isExpanded || widget.showFullContent == true
                ? null
                : widget.maxLines,
            overflow: _isExpanded || widget.showFullContent == true
                ? null
                : TextOverflow.ellipsis,
          ),
        ),

        if (_isTextOverflowing &&
            !_isExpanded &&
            widget.showFullContent != true)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _isExpanded = !_isExpanded;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Читать далее',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.blue.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward,
                      size: 14,
                      color: Colors.blue.shade700,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.post.isRepost) {
      return _buildRepostCard();
    } else {
      return _buildNormalPostCard();
    }
  }

  Widget _buildRepostCard() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: RepostWidget(
            post: widget.post,
            showOriginalMedia: true,
            onHashtagTap: widget.onHashtagTap,
            onImageTap: widget.onImageTap,
            showActionButtons: true,
            onShowPostMenu: () => _showPostMenu(context),
          ),
        ),
      ),
    );
  }

  Widget _buildNormalPostCard() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with avatar and info
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.blue.shade100, width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 24,
                      backgroundImage: NetworkImage(
                        _getSafeAvatar(widget.post),
                      ),
                      backgroundColor: Colors.grey.shade100,
                    ),
                  ),

                  const SizedBox(width: 12),

                  // User info and menu
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _getSafeAuthorName(widget.post),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1A1A1A),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _getSafeTimeAgo(widget.post),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Menu button
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.grey.shade100,
                              ),
                              child: IconButton(
                                icon: Icon(
                                  Icons.more_horiz,
                                  size: 20,
                                  color: Colors.grey.shade700,
                                ),
                                onPressed: () => _showPostMenu(context),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Post content
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  if (widget.post.title.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        widget.post.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A1A),
                          height: 1.4,
                        ),
                      ),
                    ),

                  // Content text
                  _buildContentWithReadMore(_getSafeContent(widget.post)),

                  // Media
                  if (widget.post.mediaUrls.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: MediaViewer(
                        imageUrls: widget.post.mediaUrls,
                        maxImagesToShow: 4,
                        onImageTap: widget.onImageTap,
                      ),
                    ),

                  // Hashtags
                  if (widget.post.hashtagNames.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: widget.post.hashtagNames.map((tag) {
                          if (tag.isEmpty) return const SizedBox.shrink();
                          return InkWell(
                            onTap: () => widget.onHashtagTap?.call(tag),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.blue.shade50,
                                    Colors.purple.shade50,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.blue.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                '#$tag',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.blue.shade800,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ),

              // Stats
              const SizedBox(height: 16),
              _buildPostStats(),
              const SizedBox(height: 8),
              _buildActionButtons(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPostStats() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildStatItem(
            icon: Icons.favorite_outline,
            value: widget.post.likesCount,
            color: Colors.red.shade400,
          ),
          const SizedBox(width: 16),
          _buildStatItem(
            icon: Icons.comment_outlined,
            value: widget.post.commentsCount,
            color: Colors.blue.shade400,
          ),
          const SizedBox(width: 16),
          _buildStatItem(
            icon: Icons.repeat,
            value: widget.post.repostsCount,
            color: Colors.green.shade400,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required int value,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(
          _formatCount(value),
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade800,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildActionButton(
          icon: widget.post.isLiked ? Icons.favorite : Icons.favorite_outline,
          label: 'Нравится',
          isActive: widget.post.isLiked,
          activeColor: Colors.red,
          onTap: () {
            context.read<FeedBloc>().add(
              ToggleLikeEvent(postId: widget.post.id),
            );
          },
        ),

        _buildActionButton(
          icon: Icons.comment_outlined,
          label: 'Комментировать',
          isActive: widget.post.commentsCount > 0,
          activeColor: Colors.blue,
          onTap: () => _showCommentsSheet(context),
        ),

        _buildActionButton(
          icon: Icons.repeat,
          label: 'Репост',
          isActive: widget.post.repostsCount > 0,
          activeColor: Colors.green,
          onTap: () {
            showDialog(
              context: context,
              builder: (context) => RepostDialog(
                postId: widget.post.id,
                originalContent: widget.post.isRepost
                    ? widget.post.originalPostContent
                    : widget.post.content,
                originalAuthor: widget.post.isRepost
                    ? widget.post.originalAuthorUsername
                    : _getSafeAuthorName(widget.post),
                originalAvatar: widget.post.isRepost
                    ? widget.post.originalAuthorAvatar
                    : _getSafeAvatar(widget.post),
                originalHashtags: widget.post.isRepost
                    ? widget.post.originalPostHashtagNames
                    : widget.post.hashtagNames,
                isQuoteRepost: false,
              ),
            );
          },
        ),

        _buildActionButton(
          icon: widget.post.isBookmarked
              ? Icons.bookmark
              : Icons.bookmark_outline,
          label: 'Сохранить',
          isActive: widget.post.isBookmarked,
          activeColor: Colors.blue,
          onTap: () {
            context.read<FeedBloc>().add(
              ToggleBookmarkEvent(postId: widget.post.id),
            );
          },
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: isActive ? activeColor : Colors.grey.shade600,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: isActive ? activeColor : Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }

  Widget _buildErrorWidget(Object e) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.error_outline, color: Colors.red.shade400),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ошибка загрузки',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.red.shade700,
                  ),
                ),
                Text(
                  'Попробуйте обновить ленту',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showPostMenu(BuildContext context) {
    try {
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (context) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 8, bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                if (widget.post.isOwner)
                  _buildMenuItem(
                    icon: Icons.edit_outlined,
                    label: 'Редактировать пост',
                    color: Colors.blue,
                    onTap: () {
                      Navigator.pop(context);
                      _editPost(context);
                    },
                  ),

                if (widget.post.isOwner)
                  _buildMenuItem(
                    icon: Icons.delete_outlined,
                    label: 'Удалить пост',
                    color: Colors.red,
                    onTap: () {
                      Navigator.pop(context);
                      _deletePost(context);
                    },
                  ),

                if (!widget.post.isOwner)
                  _buildMenuItem(
                    icon: widget.post.isFollowing
                        ? Icons.person_remove_outlined
                        : Icons.person_add_outlined,
                    label: widget.post.isFollowing
                        ? 'Отписаться'
                        : 'Подписаться',
                    color: Colors.grey.shade700,
                    onTap: () {
                      Navigator.pop(context);
                      _toggleFollow(context);
                    },
                  ),

                _buildMenuItem(
                  icon: Icons.share_outlined,
                  label: 'Поделиться',
                  color: Colors.grey.shade700,
                  onTap: () {
                    Navigator.pop(context);
                    _sharePost(context);
                  },
                ),

                if (!widget.post.isOwner)
                  _buildMenuItem(
                    icon: Icons.flag_outlined,
                    label: 'Пожаловаться',
                    color: Colors.orange,
                    onTap: () {
                      Navigator.pop(context);
                      _reportPost(context);
                    },
                  ),

                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Отмена',
                        style: TextStyle(
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Не удалось открыть меню')));
    }
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      onTap: onTap,
    );
  }

  void _sharePost(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Функция "Поделиться" в разработке')),
    );
  }

  void _editPost(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Функция "Редактировать" в разработке')),
    );
  }

  void _deletePost(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Удалить пост?'),
          content: const Text('Вы уверены, что хотите удалить этот пост?'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Пост удален')));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Удалить'),
            ),
          ],
        );
      },
    );
  }

  void _toggleFollow(BuildContext context) {
    try {
      final authorId = widget.post.author['id']?.toString();
      if (authorId == null || authorId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ошибка: не удалось получить ID автора'),
          ),
        );
        return;
      }

      context.read<FeedBloc>().add(ToggleFollowEvent(userId: authorId));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.post.isFollowing ? 'Вы отписались' : 'Вы подписались',
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка подписки')));
    }
  }

  void _reportPost(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Жалоба отправлена')));
  }
}
