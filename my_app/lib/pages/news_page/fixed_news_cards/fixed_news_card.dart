import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/news_providers/news_provider.dart';
import '../../../services/api_service.dart';

class FixedNewsCard extends StatefulWidget {
  final Map<String, dynamic> news;
  final VoidCallback? onLike;
  final VoidCallback? onBookmark;
  final VoidCallback? onRepost;
  final Function(String)? onComment;
  final VoidCallback? onFollow;
  final Future<void> Function(Map<String, dynamic>)? onEdit;
  final Future<void> Function()? onDelete;
  final VoidCallback? onShare;
  final String Function(String) formatDate;
  final String Function(String) getTimeAgo;
  final ScrollController scrollController;
  final VoidCallback? onLogout;
  final bool? isCompact;
  final bool? showFullContent;
  final Function(Map<String, dynamic>)? onHashtagTap;
  final bool? isFullWidth;
  final bool? isFirstCard;
  final bool? isLastCard;

  const FixedNewsCard({
    super.key,
    required this.news,
    this.onLike,
    this.onBookmark,
    this.onRepost,
    this.onComment,
    this.onFollow,
    this.onEdit,
    this.onDelete,
    this.onShare,
    required this.formatDate,
    required this.getTimeAgo,
    required this.scrollController,
    this.onLogout,
    this.isCompact,
    this.showFullContent = false,
    this.onHashtagTap,
    this.isFullWidth = false,
    this.isFirstCard = false,
    this.isLastCard = false,
  });

  @override
  State<FixedNewsCard> createState() => _FixedNewsCardState();
}

class _FixedNewsCardState extends State<FixedNewsCard>
    with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  // 🎯 COSTANTS
  static const double _maxCardWidth = 600.0;
  static const double _cardRadius = 12.0;
  static const double _contentPadding = 20.0;
  static const double _verticalSpacing = 16.0;
  static const double _horizontalSpacing = 20.0;
  static const double _smallSpacing = 8.0;
  static const double _tinySpacing = 4.0;
  static const double _dividerHeight = 0.5;
  static const double _dividerPadding = 16.0;

  // 📱 ADAPTIVE SIZES
  static const double _compactPadding = 12.0;
  static const double _regularPadding = 16.0;
  static const double _compactAvatarSize = 36.0;
  static const double _regularAvatarSize = 48.0;

  // 🎯 STATE
  bool _showComments = false;
  String? _currentNewsId;
  bool _isFollowing = false;
  bool _isWritingComment = false;
  bool _isExpanded = false;
  bool _isLiked = false;
  bool _isBookmarked = false;
  bool _isReposted = false;
  bool _isDeleting = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  final Map<String, List<Map<String, dynamic>>> _commentsCache = {};
  final GlobalKey _contentKey = GlobalKey();
  double _contentHeight = 0;
  bool _hasOverflow = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _initializeStates();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOut,
      ),
    );
    _animationController.forward();

    _commentFocusNode.addListener(_onCommentFocusChange);
    _commentController.addListener(_onCommentTextChange);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureContentHeight();
    });
  }

  void _measureContentHeight() {
    final RenderBox? renderBox =
    _contentKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      setState(() {
        _contentHeight = renderBox.size.height;
        _hasOverflow = _contentHeight > 120;
      });
    }
  }

  void _initializeStates() {
    final safeNews = _ensureStringMap(widget.news);
    _isFollowing = _getBoolValue(safeNews['isFollowing']) ?? false;
    _isLiked = _getBoolValue(safeNews['isLiked']) ?? false;
    _isBookmarked = _getBoolValue(safeNews['isBookmarked']) ?? false;
    _isReposted = _getBoolValue(safeNews['isReposted']) ?? false;
  }

  void _onCommentFocusChange() {
    if (!_commentFocusNode.hasFocus && _commentController.text.isEmpty) {
      if (mounted) {
        setState(() {
          _isWritingComment = false;
        });
      }
    }
  }

  void _onCommentTextChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(FixedNewsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.news != oldWidget.news) {
      _initializeStates();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _measureContentHeight();
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _commentController.dispose();
    _commentFocusNode.removeListener(_onCommentFocusChange);
    _commentFocusNode.dispose();
    super.dispose();
  }

  // 🎯 HELPER METHODS
  bool _isCurrentUserAuthor() {
    final authProvider = context.read<AuthProvider>();
    final safeNews = _ensureStringMap(widget.news);
    final postAuthorId = safeNews['author_id']?.toString() ?? '';
    return postAuthorId == authProvider.user?.id?.toString();
  }

  Map<String, dynamic> _ensureStringMap(dynamic data) {
    if (data == null) return <String, dynamic>{};
    if (data is Map<String, dynamic>) return data;
    if (data is Map<dynamic, dynamic>) {
      final result = <String, dynamic>{};
      data.forEach((key, value) {
        result[key.toString()] = value;
      });
      return result;
    }
    return <String, dynamic>{};
  }

  bool _getBoolValue(dynamic value) {
    if (value is bool) return value;
    if (value is String) return value.toLowerCase() == 'true';
    if (value is int) return value != 0;
    return false;
  }

  int _getIntValue(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is double) return value.toInt();
    return 0;
  }

  String _getStringValue(dynamic value) {
    if (value is String) return value;
    if (value != null) return value.toString();
    return '';
  }

  // 🎯 FORMATTING
  String _formatCount(int count) {
    if (count < 1000) return count.toString();
    if (count < 1000000) return '${(count / 1000).toStringAsFixed(1)}K';
    return '${(count / 1000000).toStringAsFixed(1)}M';
  }

  // 🎯 HASHTAGS
  List<String> _getHashtags() {
    try {
      final safeNews = _ensureStringMap(widget.news);
      final hashtags = safeNews['hashtags'];

      if (hashtags is List) {
        return hashtags.whereType<String>()
            .where((tag) => tag.isNotEmpty)
            .map((tag) => tag.trim())
            .toList();
      }

      if (hashtags is String && hashtags.isNotEmpty) {
        if (hashtags.startsWith('[')) {
          try {
            final parsed = List<String>.from(json.decode(hashtags));
            return parsed.where((tag) => tag.isNotEmpty).toList();
          } catch (e) {
            return [hashtags];
          }
        } else {
          return hashtags.split(',')
              .map((tag) => tag.trim())
              .where((tag) => tag.isNotEmpty)
              .toList();
        }
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  // 🎯 ACTIONS
  void _handleFollow() async {
    final safeNews = _ensureStringMap(widget.news);
    final authorId = safeNews['author_id']?.toString() ?? '';

    if (authorId.isEmpty) return;

    try {
      if (mounted) {
        setState(() {
          _isFollowing = !_isFollowing;
        });
      }

      final newsProvider = context.read<NewsProvider>();
      await newsProvider.toggleFollow(authorId);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isFollowing = !_isFollowing;
        });
      }
    }
  }

  void _handleLike() async {
    final safeNews = _ensureStringMap(widget.news);
    final postId = safeNews['id']?.toString() ?? '';

    if (postId.isEmpty) return;

    try {
      if (mounted) {
        setState(() {
          _isLiked = !_isLiked;
        });
      }

      final newsProvider = context.read<NewsProvider>();
      await newsProvider.toggleLike(postId);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLiked = !_isLiked;
        });
      }
    }
  }

  void _toggleComments(String newsId) async {
    if (_showComments && _currentNewsId == newsId) {
      if (mounted) {
        setState(() {
          _showComments = false;
          _currentNewsId = null;
          _isWritingComment = false;
          _commentController.clear();
          _commentFocusNode.unfocus();
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _showComments = true;
          _currentNewsId = newsId;
        });
      }
      await _loadComments(newsId);
    }
  }

  Future<void> _loadComments(String newsId) async {
    if (_commentsCache.containsKey(newsId)) return;

    try {
      final comments = await ApiService.getComments(newsId);
      final parsedComments = comments.map((comment) {
        final safeComment = _ensureStringMap(comment);
        return {
          'id': _getStringValue(safeComment['id']),
          'text': _getStringValue(
              safeComment['text'] ?? safeComment['content']),
          'author_name': _getStringValue(safeComment['author_name'] ?? 'User'),
          'timestamp': _getStringValue(safeComment['timestamp'] ??
              safeComment['created_at'] ?? DateTime.now().toIso8601String()),
        };
      }).toList();

      _commentsCache[newsId] = parsedComments;
    } catch (e) {
      _commentsCache[newsId] = [];
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _sendComment(String newsId) async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    try {
      final newsProvider = context.read<NewsProvider>();
      final authProvider = context.read<AuthProvider>();

      final newComment = {
        'id': 'temp_${DateTime.now().millisecondsSinceEpoch}',
        'text': text,
        'author_name': authProvider.user?.username?.isNotEmpty == true
            ? authProvider.user!.username
            : 'User',
        'timestamp': DateTime.now().toIso8601String(),
      };

      if (!_commentsCache.containsKey(newsId)) {
        _commentsCache[newsId] = [];
      }
      _commentsCache[newsId]!.insert(0, newComment);

      if (mounted) {
        setState(() {
          _commentController.clear();
          _isWritingComment = false;
        });
      }

      _commentFocusNode.unfocus();

      await newsProvider.addComment(newsId, text);
      await _loadComments(newsId);
    } catch (e) {
      if (mounted) {
        showCupertinoDialog(
          context: context,
          builder: (context) => CupertinoAlertDialog(
            title: const Text('Error'),
            content: Text('Failed to send comment: $e'),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  // 🎯 ADAPTIVE VALUES
  double get _padding =>
      widget.isCompact == true ? _compactPadding : _regularPadding;
  double get _avatarSize =>
      widget.isCompact == true ? _compactAvatarSize : _regularAvatarSize;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Consumer<NewsProvider>(
      builder: (context, newsProvider, child) {
        final currentPost = newsProvider.news.firstWhere(
              (post) => _ensureStringMap(post)['id'] ==
              _ensureStringMap(widget.news)['id'],
          orElse: () => widget.news,
        );

        final safeNews = _ensureStringMap(currentPost);
        final newsId = _getStringValue(safeNews['id']);
        final commentsCount = _getIntValue(safeNews['comments_count']);
        final repostsCount = _getIntValue(safeNews['reposts_count']);
        final likesCount = _getIntValue(safeNews['likes_count']);

        final screenWidth = MediaQuery.of(context).size.width;
        final isDesktop = screenWidth > 768;
        final isTablet = screenWidth > 600;

        // Определяем скругление углов
        BorderRadius borderRadius = BorderRadius.zero;
        if (widget.isFirstCard == true) {
          borderRadius = const BorderRadius.only(
            topLeft: Radius.circular(_cardRadius),
            topRight: Radius.circular(_cardRadius),
          );
        } else if (widget.isLastCard == true) {
          borderRadius = const BorderRadius.only(
            bottomLeft: Radius.circular(_cardRadius),
            bottomRight: Radius.circular(_cardRadius),
          );
        }

        final cardContent = ScaleTransition(
          scale: _scaleAnimation,
          child: AnimatedOpacity(
            opacity: _isDeleting ? 0 : 1,
            duration: const Duration(milliseconds: 300),
            child: Container(
              width: widget.isFullWidth == true
                  ? double.infinity
                  : isDesktop || isTablet
                  ? screenWidth * 0.6 > _maxCardWidth
                  ? _maxCardWidth
                  : screenWidth * 0.6
                  : double.infinity,
              constraints: BoxConstraints(
                maxWidth: _maxCardWidth,
              ),
              decoration: BoxDecoration(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBackground,
                  context,
                ),
                borderRadius: borderRadius,
              ),
              child: Column(
                children: [
                  // Разделительная линия (если не первая карточка)
                  if (widget.isFirstCard != true)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: _dividerPadding),
                      child: Container(
                        height: _dividerHeight,
                        color: CupertinoDynamicColor.resolve(
                          CupertinoColors.systemGrey4,
                          context,
                        ),
                      ),
                    ),

                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () {},
                    pressedOpacity: 0.5,
                    child: Padding(
                      padding: EdgeInsets.all(_contentPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Используем один header для всех устройств, но с разным layout
                          _buildHeader(safeNews, isDesktop: isDesktop || isTablet),
                          const SizedBox(height: _verticalSpacing),
                          _buildContent(safeNews),
                          _buildHashtags(),
                          const SizedBox(height: _verticalSpacing),
                          _buildActions(
                            newsId: newsId,
                            commentsCount: commentsCount,
                            repostsCount: repostsCount,
                            likesCount: likesCount,
                          ),
                          if (_showComments && _currentNewsId == newsId)
                            _buildCommentsSection(newsId),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        if ((isDesktop || isTablet) && widget.isFullWidth != true) {
          return Container(
            width: double.infinity,
            child: Center(
              child: cardContent,
            ),
          );
        }

        return cardContent;
      },
    );
  }

  // 🎯 HEADER (общий для всех устройств с адаптацией для ПК)
  Widget _buildHeader(Map<String, dynamic> news, {bool isDesktop = false}) {
    final authorName = _getStringValue(news['author_name']);
    final username = _getStringValue(news['username'] ?? '');
    final createdAt = _getStringValue(news['created_at']);
    final isCurrentUserAuthor = _isCurrentUserAuthor();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: _avatarSize,
          height: _avatarSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: CupertinoDynamicColor.resolve(
              CupertinoColors.systemBlue.withOpacity(0.2),
              context,
            ),
          ),
          child: Center(
            child: Text(
              authorName.isNotEmpty ? authorName[0].toUpperCase() : '?',
              style: TextStyle(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBlue,
                  context,
                ),
                fontWeight: FontWeight.bold,
                fontSize: _avatarSize * 0.4,
              ),
            ),
          ),
        ),
        const SizedBox(width: _smallSpacing),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Первая строка: имя, юзернейм, время
              Row(
                children: [
                  // Имя автора
                  Flexible(
                    child: Text(
                      authorName,
                      style: CupertinoTheme.of(context)
                          .textTheme
                          .textStyle
                          .copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        height: 1.2,
                        letterSpacing: -0.41,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  // Юзернейм (если есть) - на ПК показываем рядом, на мобильных на новой строке
                  if (isDesktop && username.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(
                      '@$username',
                      style: CupertinoTheme.of(context)
                          .textTheme
                          .textStyle
                          .copyWith(
                        fontSize: 13,
                        color: CupertinoDynamicColor.resolve(
                          CupertinoColors.secondaryLabel,
                          context,
                        ),
                      ),
                    ),
                  ],

                  // Разделитель и время
                  if (authorName.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      width: 3,
                      height: 3,
                      decoration: BoxDecoration(
                        color: CupertinoDynamicColor.resolve(
                          CupertinoColors.secondaryLabel,
                          context,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.getTimeAgo(createdAt),
                      style: CupertinoTheme.of(context)
                          .textTheme
                          .textStyle
                          .copyWith(
                        fontSize: 13,
                        color: CupertinoDynamicColor.resolve(
                          CupertinoColors.secondaryLabel,
                          context,
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              // Вторая строка: юзернейм для мобильных (если не на ПК)
              if (!isDesktop && username.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '@$username',
                  style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
                    fontSize: 13,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.tertiaryLabel,
                      context,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Кнопки справа
        if (!isCurrentUserAuthor)
          _buildFollowButton()
        else
          _buildMenuButton(),
      ],
    );
  }

  Widget _buildFollowButton() {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      onPressed: _handleFollow,
      color: _isFollowing
          ? CupertinoDynamicColor.resolve(
        CupertinoColors.systemBackground,
        context,
      )
          : CupertinoDynamicColor.resolve(
        CupertinoColors.systemBlue,
        context,
      ),
      borderRadius: BorderRadius.circular(20),
      pressedOpacity: 0.5,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isFollowing ? CupertinoIcons.checkmark_alt : CupertinoIcons.add,
            size: 16,
            color: _isFollowing
                ? CupertinoDynamicColor.resolve(
              CupertinoColors.secondaryLabel,
              context,
            )
                : CupertinoColors.white,
          ),
          const SizedBox(width: 6),
          Text(
            _isFollowing ? 'Following' : 'Follow',
            style: TextStyle(
              color: _isFollowing
                  ? CupertinoDynamicColor.resolve(
                CupertinoColors.secondaryLabel,
                context,
              )
                  : CupertinoColors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButton() {
    return CupertinoContextMenu(
      actions: [
        CupertinoContextMenuAction(
          onPressed: () async {
            Navigator.pop(context);
            await _handleEdit();
          },
          trailingIcon: CupertinoIcons.pencil,
          child: const Text('Edit'),
        ),
        CupertinoContextMenuAction(
          onPressed: () {
            Navigator.pop(context);
            widget.onShare?.call();
          },
          trailingIcon: CupertinoIcons.share,
          child: const Text('Share'),
        ),
        CupertinoContextMenuAction(
          onPressed: () {
            Navigator.pop(context);
            final safeNews = _ensureStringMap(widget.news);
            final content = _getStringValue(safeNews['content']);
            // Handle copy
          },
          trailingIcon: CupertinoIcons.doc_on_doc,
          child: const Text('Copy'),
        ),
        CupertinoContextMenuAction(
          onPressed: () async {
            Navigator.pop(context);
            await _handleDelete();
          },
          isDestructiveAction: true,
          trailingIcon: CupertinoIcons.delete,
          child: const Text('Delete'),
        ),
      ],
      child: Icon(
        CupertinoIcons.ellipsis_circle,
        color: CupertinoDynamicColor.resolve(
          CupertinoColors.secondaryLabel,
          context,
        ),
        size: 24,
      ),
    );
  }

  // 🎯 CONTENT
  Widget _buildContent(Map<String, dynamic> news) {
    final title = _getStringValue(news['title']);
    final content = _getStringValue(news['content']);
    final shouldShowExpand = _hasOverflow &&
        !_isExpanded &&
        !widget.showFullContent!;
    final displayContent = _isExpanded || widget.showFullContent!
        ? content
        : (shouldShowExpand ? '${content.substring(0, 280)}...' : content);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty) ...[
          Text(
            title,
            style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 20,
              height: 1.4,
              letterSpacing: -0.41,
            ),
          ),
          const SizedBox(height: _smallSpacing),
        ],
        Container(
          key: _contentKey,
          child: Text(
            displayContent,
            style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
              fontSize: 16,
              height: 1.5,
            ),
          ),
        ),
        if (shouldShowExpand) ...[
          const SizedBox(height: _smallSpacing),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              setState(() {
                _isExpanded = true;
              });
            },
            child: Text(
              'Read more',
              style: TextStyle(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBlue,
                  context,
                ),
                fontWeight: FontWeight.w500,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // 🎯 HASHTAGS
  Widget _buildHashtags() {
    final hashtags = _getHashtags();
    if (hashtags.isEmpty) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.only(top: _smallSpacing),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: hashtags.map((tag) {
          final cleanTag = tag.replaceAll('#', '').trim();
          return CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            onPressed: () =>
                widget.onHashtagTap?.call({'hashtag': cleanTag}),
            color: CupertinoDynamicColor.resolve(
              CupertinoColors.secondarySystemBackground,
              context,
            ),
            borderRadius: BorderRadius.circular(20),
            pressedOpacity: 0.5,
            child: Text(
              '#$cleanTag',
              style: TextStyle(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBlue,
                  context,
                ),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // 🎯 ACTIONS
  Widget _buildActions({
    required String newsId,
    required int commentsCount,
    required int repostsCount,
    required int likesCount,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 768;

    return Container(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildActionButton(
            icon: CupertinoIcons.chat_bubble,
            activeIcon: CupertinoIcons.chat_bubble_fill,
            count: commentsCount,
            isActive: _showComments && _currentNewsId == newsId,
            color: CupertinoColors.systemBlue,
            onTap: () => _toggleComments(newsId),
          ),
          _buildActionButton(
            icon: CupertinoIcons.arrow_2_squarepath,
            activeIcon: CupertinoIcons.arrow_2_squarepath,
            count: repostsCount,
            isActive: _isReposted,
            color: CupertinoColors.systemIndigo,
            onTap: widget.onRepost ?? () {
              setState(() => _isReposted = !_isReposted);
            },
          ),
          _buildActionButton(
            icon: CupertinoIcons.heart,
            activeIcon: CupertinoIcons.heart_fill,
            count: likesCount,
            isActive: _isLiked,
            color: CupertinoColors.systemRed,
            onTap: widget.onLike ?? _handleLike,
          ),
          _buildActionButton(
            icon: CupertinoIcons.bookmark,
            activeIcon: CupertinoIcons.bookmark_fill,
            count: 0,
            isActive: _isBookmarked,
            color: CupertinoColors.systemOrange,
            onTap: widget.onBookmark ?? () {
              setState(() => _isBookmarked = !_isBookmarked);
            },
          ),
          _buildActionButton(
            icon: CupertinoIcons.arrow_up_right_square,
            activeIcon: CupertinoIcons.arrow_up_right_square_fill,
            count: 0,
            isActive: false,
            color: CupertinoColors.systemBlue,
            onTap: widget.onShare ?? () {},
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required IconData activeIcon,
    required int count,
    required bool isActive,
    required Color color,
    required VoidCallback onTap,
  }) {
    return CupertinoButton(
      padding: const EdgeInsets.all(8),
      onPressed: onTap,
      pressedOpacity: 0.5,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? activeIcon : icon,
            size: 22,
            color: isActive
                ? CupertinoDynamicColor.resolve(color, context)
                : CupertinoDynamicColor.resolve(
              CupertinoColors.secondaryLabel,
              context,
            ),
          ),
          if (count > 0) ...[
            const SizedBox(width: 6),
            Text(
              _formatCount(count),
              style: TextStyle(
                color: isActive
                    ? CupertinoDynamicColor.resolve(color, context)
                    : CupertinoDynamicColor.resolve(
                  CupertinoColors.secondaryLabel,
                  context,
                ),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 🎯 COMMENTS
  Widget _buildCommentsSection(String newsId) {
    final comments = _commentsCache[newsId] ?? [];

    return CupertinoListSection.insetGrouped(
      margin: const EdgeInsets.only(top: _verticalSpacing),
      header: Row(
        children: [
          Icon(
            CupertinoIcons.chat_bubble,
            color: CupertinoDynamicColor.resolve(
              CupertinoColors.systemBlue,
              context,
            ),
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            'Comments',
            style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 17,
            ),
          ),
          if (comments.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBlue.withOpacity(0.1),
                  context,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                comments.length.toString(),
                style: TextStyle(
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.systemBlue,
                    context,
                  ),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
      children: [
        if (comments.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                Icon(
                  CupertinoIcons.chat_bubble,
                  size: 40,
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.tertiaryLabel,
                    context,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'No comments yet',
                  style: TextStyle(
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.secondaryLabel,
                      context,
                    ),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Be the first to comment',
                  style: TextStyle(
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.tertiaryLabel,
                      context,
                    ),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          )
        else
          ...comments.map((comment) => _buildCommentItem(comment)),
        Padding(
          padding: const EdgeInsets.only(top: _verticalSpacing),
          child: _buildCommentInput(newsId),
        ),
      ],
    );
  }

  Widget _buildCommentItem(Map<String, dynamic> comment) {
    final author = _getStringValue(comment['author_name']);
    final text = _getStringValue(comment['text']);
    final date = _getStringValue(comment['timestamp']);

    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: CupertinoDynamicColor.resolve(
            CupertinoColors.systemBlue.withOpacity(0.2),
            context,
          ),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            author.isNotEmpty ? author[0].toUpperCase() : 'U',
            style: TextStyle(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.systemBlue,
                context,
              ),
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      title: Row(
        children: [
          Text(
            author,
            style: TextStyle(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.label,
                context,
              ),
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 3,
            height: 3,
            decoration: BoxDecoration(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.tertiaryLabel,
                context,
              ),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            widget.getTimeAgo(date),
            style: TextStyle(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.tertiaryLabel,
                context,
              ),
              fontSize: 13,
            ),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          text,
          style: TextStyle(
            color: CupertinoDynamicColor.resolve(
              CupertinoColors.label,
              context,
            ),
            fontSize: 15,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildCommentInput(String newsId) {
    final hasText = _commentController.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(
          CupertinoColors.secondarySystemBackground,
          context,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.systemBlue.withOpacity(0.2),
                context,
              ),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                'U',
                style: TextStyle(
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.systemBlue,
                    context,
                  ),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: CupertinoTextField(
              controller: _commentController,
              focusNode: _commentFocusNode,
              placeholder: 'Write a comment...',
              placeholderStyle: TextStyle(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.tertiaryLabel,
                  context,
                ),
              ),
              style: TextStyle(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.label,
                  context,
                ),
                fontSize: 15,
              ),
              maxLines: 3,
              minLines: 1,
              textInputAction: TextInputAction.send,
              onSubmitted: (text) => _sendComment(newsId),
              onTap: () {
                if (!_isWritingComment) {
                  setState(() => _isWritingComment = true);
                }
              },
              decoration: BoxDecoration(
                border: Border.all(width: 0),
              ),
            ),
          ),
          const SizedBox(width: 12),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: hasText ? () => _sendComment(newsId) : null,
            child: Icon(
              CupertinoIcons.arrow_up_circle,
              size: 24,
              color: hasText
                  ? CupertinoDynamicColor.resolve(
                CupertinoColors.systemBlue,
                context,
              )
                  : CupertinoDynamicColor.resolve(
                CupertinoColors.tertiaryLabel,
                context,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleEdit() async {
    final safeNews = _ensureStringMap(widget.news);
    final postId = safeNews['id']?.toString() ?? '';

    if (postId.isEmpty) return;
    if (!mounted) return;

    try {
      final result = await showCupertinoModalPopup<Map<String, dynamic>>(
        context: context,
        builder: (context) => EditDialog(
          currentTitle: safeNews['title']?.toString() ?? '',
          currentContent: safeNews['content']?.toString() ?? '',
          currentHashtags: _getHashtags(),
        ),
      );

      if (result != null && result.isNotEmpty && mounted) {
        if (widget.onEdit != null) {
          await widget.onEdit!(result);
        } else {
          final newsProvider = context.read<NewsProvider>();
          await newsProvider.updateNews(postId, result);
        }
      }
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _handleDelete() async {
    final safeNews = _ensureStringMap(widget.news);
    final postId = safeNews['id']?.toString() ?? '';

    if (postId.isEmpty) return;
    if (!mounted) return;

    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Delete Post'),
        content: const Text(
            'Are you sure you want to delete this post? This action cannot be undone.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, true),
            isDestructiveAction: true,
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isDeleting = true);
      await Future.delayed(const Duration(milliseconds: 300));

      try {
        if (widget.onDelete != null) {
          await widget.onDelete!();
        } else {
          final newsProvider = context.read<NewsProvider>();
          await newsProvider.deleteNews(postId);
        }
      } catch (e) {
        setState(() => _isDeleting = false);
      }
    }
  }
}

// 🎯 EDIT DIALOG
class EditDialog extends StatefulWidget {
  final String currentTitle;
  final String currentContent;
  final List<String> currentHashtags;

  const EditDialog({
    required this.currentTitle,
    required this.currentContent,
    required this.currentHashtags,
  });

  @override
  State<EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<EditDialog> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late TextEditingController _hashtagsController;
  int _charCount = 0;
  final int _maxChars = 1000;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.currentTitle);
    _contentController = TextEditingController(text: widget.currentContent);
    _hashtagsController = TextEditingController(
      text: widget.currentHashtags.map((tag) => '#$tag').join(' '),
    );

    _contentController.addListener(() {
      setState(() {
        _charCount = _contentController.text.length;
      });
    });

    _charCount = widget.currentContent.length;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _hashtagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('Edit Post'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _titleController,
              placeholder: 'Title (optional)',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.systemGrey3,
                    context,
                  ),
                ),
              ),
              style: TextStyle(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.label,
                  context,
                ),
                fontSize: 16,
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            CupertinoTextField(
              controller: _contentController,
              placeholder: 'Content',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.systemGrey3,
                    context,
                  ),
                ),
              ),
              style: TextStyle(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.label,
                  context,
                ),
                fontSize: 16,
              ),
              maxLines: 6,
            ),
            const SizedBox(height: 12),
            CupertinoTextField(
              controller: _hashtagsController,
              placeholder: 'Hashtags (separate with spaces)',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.systemGrey3,
                    context,
                  ),
                ),
              ),
              style: TextStyle(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.label,
                  context,
                ),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '$_charCount/$_maxChars',
                  style: TextStyle(
                    color: _charCount > _maxChars * 0.9
                        ? CupertinoColors.systemOrange
                        : CupertinoDynamicColor.resolve(
                      CupertinoColors.tertiaryLabel,
                      context,
                    ),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          onPressed: _charCount > 0 && _charCount <= _maxChars
              ? _saveChanges
              : null,
          isDefaultAction: true,
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _saveChanges() {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    final hashtagsText = _hashtagsController.text.trim();

    final hashtags = hashtagsText.isEmpty
        ? []
        : hashtagsText.split(' ')
        .where((tag) => tag.startsWith('#'))
        .map((tag) => tag.substring(1).trim())
        .where((tag) => tag.isNotEmpty)
        .toList();

    Navigator.pop(context, {
      'title': title,
      'content': content,
      'hashtags': hashtags,
    });
  }
}