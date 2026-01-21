import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/utils/screen_constants.dart';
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
  // 🍎 STATE (Apple Style)
  bool _showComments = false;
  String? _currentNewsId;
  bool _isFollowing = false;
  bool _isWritingComment = false;
  bool _isExpanded = false;
  bool _isLiked = false;
  bool _isBookmarked = false;
  bool _isReposted = false;
  bool _isDeleting = false;
  bool _showRepostDialog = false;
  bool _isReposting = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  String _repostComment = '';
  bool _showOriginalInRepost = true;

  final TextEditingController _commentController = TextEditingController();
  final TextEditingController _repostController = TextEditingController();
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
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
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
    _repostController.dispose();
    _commentFocusNode.removeListener(_onCommentFocusChange);
    _commentFocusNode.dispose();
    super.dispose();
  }

  // 🍎 HELPER METHODS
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

  // 🍎 FORMATTING
  String _formatCount(int count) {
    if (count < 1000) return count.toString();
    if (count < 1000000) return '${(count / 1000).toStringAsFixed(1)}K';
    return '${(count / 1000000).toStringAsFixed(1)}M';
  }

  // 🍎 HASHTAGS
  List<String> _getHashtags() {
    try {
      final safeNews = _ensureStringMap(widget.news);
      final hashtags = safeNews['hashtags'];

      if (hashtags is List) {
        return hashtags
            .whereType<String>()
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
          return hashtags
              .split(',')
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

  // 🍎 ACTIONS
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

  void _handleRepost() async {
    if (_showRepostDialog) return;

    final safeNews = _ensureStringMap(widget.news);
    final postId = safeNews['id']?.toString() ?? '';

    if (postId.isEmpty) return;

    // Показываем диалог репоста в стиле Apple
    _showAppleRepostDialog();
  }

  void _showAppleRepostDialog() {
    final safeNews = _ensureStringMap(widget.news);
    final authorName = _getStringValue(safeNews['author_name']);

    showCupertinoModalPopup(
      context: context,
      builder: (context) =>
          CupertinoActionSheet(
            title: const Text('Репост записи'),
            message: Text('Вы собираетесь репостнуть запись от $authorName'),
            actions: [
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context);
                  _performRepost(withComment: false);
                },
                child: const Text('Репостнуть'),
              ),
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context);
                  _showAppleRepostWithCommentDialog();
                },
                child: const Text('Репостнуть с комментарием'),
              ),
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context);
                  widget.onShare?.call();
                },
                child: const Text('Поделиться ссылкой'),
              ),
            ],
            cancelButton: CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context),
              isDefaultAction: true,
              child: const Text('Отмена'),
            ),
          ),
    );
  }

  void _showAppleRepostWithCommentDialog() {
    final safeNews = _ensureStringMap(widget.news);
    final originalContent = _getStringValue(safeNews['content']);
    final authorName = _getStringValue(safeNews['author_name']);

    showCupertinoModalPopup(
      context: context,
      builder: (context) =>
          StatefulBuilder(
            builder: (context, setState) {
              return CupertinoAlertDialog(
                title: const Text('Репост с комментарием'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 16),
                      CupertinoTextField(
                        controller: _repostController,
                        placeholder: 'Добавьте свой комментарий...',
                        padding: const EdgeInsets.all(12),
                        maxLines: 4,
                        decoration: BoxDecoration(
                          color: CupertinoDynamicColor.resolve(
                            CupertinoColors.secondarySystemBackground,
                            context,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: CupertinoDynamicColor.resolve(
                            CupertinoColors.secondarySystemBackground,
                            context,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            CupertinoSwitch(
                              value: _showOriginalInRepost,
                              onChanged: (value) {
                                setState(() {
                                  _showOriginalInRepost = value;
                                });
                              },
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Text(
                                'Показать оригинальный пост',
                                style: TextStyle(
                                  color: CupertinoDynamicColor.resolve(
                                    CupertinoColors.label,
                                    context,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_showOriginalInRepost) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: CupertinoDynamicColor.resolve(
                              CupertinoColors.tertiarySystemBackground,
                              context,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: CupertinoDynamicColor.resolve(
                                CupertinoColors.systemGrey4,
                                context,
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Оригинал от $authorName',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: CupertinoDynamicColor.resolve(
                                    CupertinoColors.label,
                                    context,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                originalContent.length > 200
                                    ? '${originalContent.substring(0, 200)}...'
                                    : originalContent,
                                style: TextStyle(
                                  color: CupertinoDynamicColor.resolve(
                                    CupertinoColors.secondaryLabel,
                                    context,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                actions: [
                  CupertinoDialogAction(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Отмена'),
                  ),
                  CupertinoDialogAction(
                    onPressed: () {
                      Navigator.pop(context);
                      _performRepost(withComment: true);
                    },
                    isDefaultAction: true,
                    child: const Text('Опубликовать'),
                  ),
                ],
              );
            },
          ),
    );
  }

  Future<void> _performRepost({bool withComment = false}) async {
    final safeNews = _ensureStringMap(widget.news);
    final postId = safeNews['id']?.toString() ?? '';

    if (postId.isEmpty) return;

    try {
      if (mounted) {
        setState(() {
          _isReposting = true;
        });
      }


      // Показываем подтверждение в стиле Apple
      _showRepostSuccess();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isReposting = false;
        });
      }
      _showRepostError(e.toString());
    }
  }

  void _showRepostSuccess() {
    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: const Text('Успешно'),
            content: const Text('Запись была репостнута'),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  void _showRepostError(String error) {
    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: const Text('Ошибка'),
            content: Text('Не удалось репостнуть запись: $error'),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
    );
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
            title: const Text('Ошибка'),
            content: Text('Не удалось отправить комментарий: $e'),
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

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final safeNews = _ensureStringMap(widget.news);
    final isMobile = ScreenConstants.isMobile(context);
    final isDesktop = ScreenConstants.isDesktop(context);
    final isTablet = ScreenConstants.isTablet(context);

    // 🍎 Размеры в стиле Apple
    final cardPadding = EdgeInsets.symmetric(
      horizontal: isMobile ? 16 : 20,
      vertical: isMobile ? 12 : 16,
    );
    final borderRadius = BorderRadius.circular(isMobile ? 14 : 18);
    final avatarSize = isMobile ? 40.0 : 44.0;
    final smallFontSize = isMobile ? 12.0 : 13.0;
    final titleFontSize = isMobile ? 17.0 : 19.0;
    final bodyFontSize = isMobile ? 16.0 : 17.0;
    final iconSize = isMobile ? 21.0 : 23.0;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: AnimatedOpacity(
        opacity: _isDeleting ? 0 : 1,
        duration: const Duration(milliseconds: 300),
        child: Container(
          margin: EdgeInsets.symmetric(
            horizontal: isMobile ? 0.0 : 4.0,
            vertical: 8.0,
          ),
          child: Material(
            color: Colors.transparent,
            child: Container(
              decoration: BoxDecoration(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBackground,
                  context,
                ),
                borderRadius: borderRadius,
                boxShadow: [
                  if (!isMobile)
                    BoxShadow(
                      color: CupertinoColors.black.withOpacity(0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                ],
                border: Border.all(
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.systemGrey5,
                    context,
                  ),
                  width: 0.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🍎 Header (Apple Style)
                  Padding(
                    padding: cardPadding,
                    child: _buildAppleHeader(
                      safeNews,
                      isMobile,
                      avatarSize,
                      smallFontSize,
                    ),
                  ),

                  // 🍎 Content
                  Padding(
                    padding: EdgeInsets.only(
                      left: cardPadding.left,
                      right: cardPadding.right,
                      bottom: 16.0,
                    ),
                    child: _buildAppleContent(
                        safeNews, titleFontSize, bodyFontSize),
                  ),

                  // 🍎 Hashtags
                  if (_getHashtags().isNotEmpty) ...[
                    Padding(
                      padding: EdgeInsets.only(
                        left: cardPadding.left,
                        right: cardPadding.right,
                        bottom: 16.0,
                      ),
                      child: _buildAppleHashtags(isMobile, smallFontSize),
                    ),
                  ],

                  // 🍎 Divider (Apple Style)
                  Container(
                    height: 0.3,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.separator,
                      context,
                    ),
                  ),

                  // 🍎 Actions (Apple Style)
                  Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: 8.0,
                      horizontal: isMobile ? 12.0 : 16.0,
                    ),
                    child: _buildAppleActions(
                      safeNews,
                      isMobile,
                      iconSize,
                      smallFontSize,
                    ),
                  ),

                  // 🍎 Comments section
                  if (_showComments &&
                      _currentNewsId == safeNews['id']?.toString()) ...[
                    Container(
                      height: 0.3,
                      color: CupertinoDynamicColor.resolve(
                        CupertinoColors.separator,
                        context,
                      ),
                    ),
                    Padding(
                      padding: cardPadding,
                      child: _buildAppleComments(
                        _getStringValue(safeNews['id']),
                        isMobile,
                        smallFontSize,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 🍎 Apple-style header
  Widget _buildAppleHeader(Map<String, dynamic> news,
      bool isMobile,
      double avatarSize,
      double smallFontSize,) {
    final authorName = _getStringValue(news['author_name']);
    final username = _getStringValue(news['username'] ?? '');
    final createdAt = _getStringValue(news['created_at']);
    final isCurrentUserAuthor = _isCurrentUserAuthor();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Аватар (Apple Style)
        Container(
          width: avatarSize,
          height: avatarSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: CupertinoDynamicColor.resolve(
              CupertinoColors.systemBlue,
              context,
            ),
          ),
          child: Center(
            child: Text(
              authorName.isNotEmpty ? authorName[0].toUpperCase() : '?',
              style: TextStyle(
                color: CupertinoColors.white,
                fontWeight: FontWeight.w600,
                fontSize: avatarSize * 0.4,
              ),
            ),
          ),
        ),

        SizedBox(width: isMobile ? 12 : 16),

        // Информация об авторе (Apple Style)
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                authorName,
                style: TextStyle(
                  fontSize: isMobile ? 16 : 18,
                  fontWeight: FontWeight.w600,
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.label,
                    context,
                  ),
                ),
              ),

              const SizedBox(height: 2),

              Row(
                children: [
                  Text(
                    widget.getTimeAgo(createdAt),
                    style: TextStyle(
                      fontSize: smallFontSize,
                      color: CupertinoDynamicColor.resolve(
                        CupertinoColors.secondaryLabel,
                        context,
                      ),
                    ),
                  ),

                  if (username.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(
                      '· @$username',
                      style: TextStyle(
                        fontSize: smallFontSize,
                        color: CupertinoDynamicColor.resolve(
                          CupertinoColors.secondaryLabel,
                          context,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),

        // Кнопки справа (Apple Style)
        if (!isCurrentUserAuthor)
          _buildAppleFollowButton(isMobile, smallFontSize)
        else
          _buildAppleMenuButton(isMobile),
      ],
    );
  }

  Widget _buildAppleFollowButton(bool isMobile, double fontSize) {
    return CupertinoButton(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 14 : 18,
        vertical: isMobile ? 6 : 8,
      ),
      onPressed: _handleFollow,
      borderRadius: BorderRadius.circular(20),
      color: _isFollowing
          ? CupertinoDynamicColor.resolve(
        CupertinoColors.tertiarySystemFill,
        context,
      )
          : CupertinoDynamicColor.resolve(
        CupertinoColors.systemBlue,
        context,
      ),
      pressedOpacity: 0.7,
      child: Text(
        _isFollowing ? 'Подписан' : 'Подписаться',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
          color: _isFollowing
              ? CupertinoDynamicColor.resolve(
            CupertinoColors.label,
            context,
          )
              : CupertinoColors.white,
        ),
      ),
    );
  }

  Widget _buildAppleMenuButton(bool isMobile) {
    return CupertinoContextMenu(
      actions: [
        CupertinoContextMenuAction(
          onPressed: () async {
            Navigator.pop(context);
            await _handleEdit();
          },
          trailingIcon: CupertinoIcons.pencil,
          child: const Text('Редактировать'),
        ),
        CupertinoContextMenuAction(
          onPressed: _handleRepost,
          trailingIcon: CupertinoIcons.arrow_turn_up_right,
          child: const Text('Репостнуть'),
        ),
        CupertinoContextMenuAction(
          onPressed: () {
            Navigator.pop(context);
            widget.onShare?.call();
          },
          trailingIcon: CupertinoIcons.share,
          child: const Text('Поделиться'),
        ),
        CupertinoContextMenuAction(
          onPressed: () {
            Navigator.pop(context);
            final safeNews = _ensureStringMap(widget.news);
            final content = _getStringValue(safeNews['content']);
            // Handle copy
          },
          trailingIcon: CupertinoIcons.doc_on_doc,
          child: const Text('Скопировать'),
        ),
        CupertinoContextMenuAction(
          onPressed: () async {
            Navigator.pop(context);
            await _handleDelete();
          },
          isDestructiveAction: true,
          trailingIcon: CupertinoIcons.delete,
          child: const Text('Удалить'),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.all(8),
        child: Icon(
          CupertinoIcons.ellipsis,
          color: CupertinoDynamicColor.resolve(
            CupertinoColors.secondaryLabel,
            context,
          ),
          size: isMobile ? 20 : 22,
        ),
      ),
    );
  }

  // 🍎 Apple-style content
  Widget _buildAppleContent(Map<String, dynamic> news,
      double titleFontSize,
      double bodyFontSize,) {
    final title = _getStringValue(news['title']);
    final content = _getStringValue(news['content']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty) ...[
          Text(
            title,
            style: TextStyle(
              fontSize: titleFontSize,
              fontWeight: FontWeight.w700,
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.label,
                context,
              ),
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
        ],

        Container(
          key: _contentKey,
          child: Text(
            content,
            style: TextStyle(
              fontSize: bodyFontSize,
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.label,
                context,
              ),
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  // 🍎 Apple-style hashtags
  Widget _buildAppleHashtags(bool isMobile, double fontSize) {
    final hashtags = _getHashtags();
    if (hashtags.isEmpty) return const SizedBox();

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: hashtags.map((tag) {
        final cleanTag = tag.replaceAll('#', '').trim();
        return GestureDetector(
          onTap: () => widget.onHashtagTap?.call({'hashtag': cleanTag}),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 10 : 12,
              vertical: isMobile ? 4 : 6,
            ),
            decoration: BoxDecoration(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.systemBlue.withOpacity(0.08),
                context,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '#$cleanTag',
              style: TextStyle(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBlue,
                  context,
                ),
                fontSize: fontSize,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // 🍎 Apple-style actions
  Widget _buildAppleActions(Map<String, dynamic> news,
      bool isMobile,
      double iconSize,
      double fontSize,) {
    final newsId = _getStringValue(news['id']);
    final likesCount = _getIntValue(news['likes_count']);
    final commentsCount = _getIntValue(news['comments_count']);
    final repostsCount = _getIntValue(news['reposts_count']);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        // Лайки
        _buildAppleActionButton(
          icon: CupertinoIcons.hand_thumbsup,
          activeIcon: CupertinoIcons.hand_thumbsup_fill,
          label: 'Нравится',
          count: likesCount,
          isActive: _isLiked,
          color: CupertinoColors.systemPink,
          onTap: _handleLike,
          isLoading: false,
          isMobile: isMobile,
          iconSize: iconSize,
          fontSize: fontSize,
        ),

        // Комментарии
        _buildAppleActionButton(
          icon: CupertinoIcons.bubble_left_bubble_right,
          activeIcon: CupertinoIcons.bubble_left_bubble_right_fill,
          label: 'Комментарии',
          count: commentsCount,
          isActive: _showComments && _currentNewsId == newsId,
          color: CupertinoColors.systemBlue,
          onTap: () => _toggleComments(newsId),
          isLoading: false,
          isMobile: isMobile,
          iconSize: iconSize,
          fontSize: fontSize,
        ),

        // Репосты
        _buildAppleActionButton(
          icon: CupertinoIcons.arrow_turn_up_right,
          activeIcon: CupertinoIcons.arrow_turn_up_right,
          label: 'Репост',
          count: repostsCount,
          isActive: _isReposted,
          color: CupertinoColors.systemGreen,
          onTap: _handleRepost,
          isLoading: _isReposting,
          isMobile: isMobile,
          iconSize: iconSize,
          fontSize: fontSize,
        ),

        // Закладки
        _buildAppleActionButton(
          icon: CupertinoIcons.bookmark,
          activeIcon: CupertinoIcons.bookmark_fill,
          label: 'Сохранить',
          count: 0,
          isActive: _isBookmarked,
          color: CupertinoColors.systemYellow,
          onTap: widget.onBookmark ?? () {
            setState(() => _isBookmarked = !_isBookmarked);
          },
          isLoading: false,
          isMobile: isMobile,
          iconSize: iconSize,
          fontSize: fontSize,
        ),
      ],
    );
  }

  Widget _buildAppleActionButton({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int count,
    required bool isActive,
    required Color color,
    required VoidCallback onTap,
    required bool isLoading,
    required bool isMobile,
    required double iconSize,
    required double fontSize,
  }) {
    return CupertinoButton(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 8 : 12,
        vertical: isMobile ? 8 : 10,
      ),
      onPressed: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      pressedOpacity: 0.7,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          isLoading
              ? SizedBox(
            width: iconSize,
            height: iconSize,
            child: CupertinoActivityIndicator(
              radius: iconSize / 3,
              color: CupertinoDynamicColor.resolve(color, context),
            ),
          )
              : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActive ? activeIcon : icon,
                size: iconSize,
                color: isActive
                    ? CupertinoDynamicColor.resolve(color, context)
                    : CupertinoDynamicColor.resolve(
                  CupertinoColors.secondaryLabel,
                  context,
                ),
              ),
              if (count > 0) ...[
                SizedBox(width: isMobile ? 4 : 6),
                Text(
                  _formatCount(count),
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                    color: isActive
                        ? CupertinoDynamicColor.resolve(color, context)
                        : CupertinoDynamicColor.resolve(
                      CupertinoColors.secondaryLabel,
                      context,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isActive
                  ? CupertinoDynamicColor.resolve(color, context)
                  : CupertinoDynamicColor.resolve(
                CupertinoColors.secondaryLabel,
                context,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🍎 Apple-style comments section
  Widget _buildAppleComments(String newsId, bool isMobile, double fontSize) {
    final comments = _commentsCache[newsId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Заголовок комментариев
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            'Комментарии',
            style: TextStyle(
              fontSize: isMobile ? 17 : 19,
              fontWeight: FontWeight.w600,
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.label,
                context,
              ),
            ),
          ),
        ),

        // Список комментариев
        if (comments.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Icon(
                  CupertinoIcons.chat_bubble,
                  size: 48,
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.tertiaryLabel,
                    context,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Пока нет комментариев',
                  style: TextStyle(
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.secondaryLabel,
                      context,
                    ),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Будьте первым',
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
          ...comments.map((comment) =>
              _buildAppleCommentItem(
                comment,
                isMobile,
                fontSize,
              )),

        // Поле ввода комментария (Apple Style)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: _buildAppleCommentInput(newsId, isMobile, fontSize),
        ),
      ],
    );
  }

  Widget _buildAppleCommentItem(Map<String, dynamic> comment,
      bool isMobile,
      double fontSize,) {
    final author = _getStringValue(comment['author_name']);
    final text = _getStringValue(comment['text']);
    final date = _getStringValue(comment['timestamp']);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Аватар комментатора
          Container(
            width: isMobile ? 32 : 36,
            height: isMobile ? 32 : 36,
            decoration: BoxDecoration(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.systemGrey5,
                context,
              ),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                author.isNotEmpty ? author[0].toUpperCase() : 'U',
                style: TextStyle(
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.label,
                    context,
                  ),
                  fontSize: isMobile ? 14 : 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Контент комментария
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.secondarySystemBackground,
                  context,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Имя и время
                  Row(
                    children: [
                      Text(
                        author,
                        style: TextStyle(
                          color: CupertinoDynamicColor.resolve(
                            CupertinoColors.label,
                            context,
                          ),
                          fontWeight: FontWeight.w600,
                          fontSize: isMobile ? 14 : 15,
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
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // Текст комментария
                  Text(
                    text,
                    style: TextStyle(
                      color: CupertinoDynamicColor.resolve(
                        CupertinoColors.label,
                        context,
                      ),
                      fontSize: isMobile ? 15 : 16,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppleCommentInput(String newsId, bool isMobile,
      double fontSize) {
    final hasText = _commentController.text.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(
          CupertinoColors.secondarySystemBackground,
          context,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // Поле ввода
          Expanded(
            child: CupertinoTextField(
              controller: _commentController,
              focusNode: _commentFocusNode,
              placeholder: 'Напишите комментарий...',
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
                fontSize: isMobile ? 15 : 16,
              ),
              padding: const EdgeInsets.all(12),
              maxLines: 3,
              minLines: 1,
              textInputAction: TextInputAction.send,
              onSubmitted: (text) => _sendComment(newsId),
              onTap: () {
                if (!_isWritingComment) {
                  setState(() => _isWritingComment = true);
                }
              },
              decoration: null,
            ),
          ),

          // Кнопка отправки
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            onPressed: hasText ? () => _sendComment(newsId) : null,
            child: Icon(
              CupertinoIcons.paperplane_fill,
              size: isMobile ? 20 : 22,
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
        builder: (context) =>
            AppleEditDialog(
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
        title: const Text('Удалить пост'),
        content: const Text(
            'Вы уверены, что хотите удалить этот пост? Это действие нельзя отменить.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            isDefaultAction: true,
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, true),
            isDestructiveAction: true,
            child: const Text('Удалить'),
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

// 🍎 Apple-style Edit Dialog
class AppleEditDialog extends StatefulWidget {
  final String currentTitle;
  final String currentContent;
  final List<String> currentHashtags;

  const AppleEditDialog({
    required this.currentTitle,
    required this.currentContent,
    required this.currentHashtags,
  });

  @override
  State<AppleEditDialog> createState() => _AppleEditDialogState();
}

class _AppleEditDialogState extends State<AppleEditDialog> {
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
      title: const Text('Редактировать пост'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            CupertinoTextField(
              controller: _titleController,
              placeholder: 'Заголовок (необязательно)',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.secondarySystemBackground,
                  context,
                ),
                borderRadius: BorderRadius.circular(8),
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
              placeholder: 'Текст поста',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.secondarySystemBackground,
                  context,
                ),
                borderRadius: BorderRadius.circular(8),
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
              placeholder: 'Хештеги (разделяйте пробелами)',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.secondarySystemBackground,
                  context,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              style: TextStyle(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.label,
                  context,
                ),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '$_charCount/$_maxChars',
                  style: TextStyle(
                    color: _charCount > _maxChars
                        ? CupertinoColors.systemRed
                        : CupertinoDynamicColor.resolve(
                      CupertinoColors.secondaryLabel,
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
          child: const Text('Отмена'),
        ),
        CupertinoDialogAction(
          onPressed: _charCount > 0 && _charCount <= _maxChars
              ? _saveChanges
              : null,
          isDefaultAction: true,
          child: const Text('Сохранить'),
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
        : hashtagsText
        .split(' ')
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