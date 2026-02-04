// lib/features/feed/presentation/widgets/comment_card.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../domain/entities/comment.dart';
import '../../../bloc/feed_bloc.dart';
import '../../../bloc/feed_event.dart';

class CommentCard extends StatefulWidget {
  final Comment comment;
  final bool isReply;
  final String postId;
  final VoidCallback? onReplyTap;
  final VoidCallback? onLikeTap;
  final VoidCallback? onTap;
  final bool showReplies;
  final List<Comment> replies;
  final bool isLoadingReplies;
  final bool? initiallyExpanded;

  const CommentCard({
    Key? key,
    required this.comment,
    required this.postId,
    required this.replies,
    required this.isLoadingReplies,
    this.isReply = false,
    this.onReplyTap,
    this.onLikeTap,
    this.onTap,
    this.showReplies = false,
    this.initiallyExpanded = false,
  }) : super(key: key);

  @override
  State<CommentCard> createState() => _CommentCardState();
}

class _CommentCardState extends State<CommentCard> {
  bool _isLiking = false;
  DateTime? _lastLikeTime;
  bool _isExpanded = false;
  bool _repliesRequested = false;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded ?? widget.showReplies;
    if (_isExpanded &&
        widget.comment.repliesCount > 0 &&
        widget.replies.isEmpty) {
      _repliesRequested = true;
    }
  }

  @override
  void didUpdateWidget(CommentCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.showReplies != widget.showReplies ||
        oldWidget.initiallyExpanded != widget.initiallyExpanded) {
      setState(() {
        _isExpanded = widget.initiallyExpanded ?? widget.showReplies;
      });
    }

    if (oldWidget.replies.isEmpty && widget.replies.isNotEmpty) {
      _repliesRequested = true;
    }
  }

  void _handleLikeTap() {
    if (widget.onLikeTap != null) {
      widget.onLikeTap!();
    } else {
      final now = DateTime.now();
      if (_lastLikeTime != null &&
          now.difference(_lastLikeTime!) < const Duration(milliseconds: 500)) {
        return;
      }

      if (_isLiking) return;

      _lastLikeTime = now;
      _isLiking = true;

      context.read<FeedBloc>().add(
        ToggleCommentLikeEvent(commentId: widget.comment.id),
      );

      setState(() {});

      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() {
            _isLiking = false;
          });
        }
      });
    }
  }

  void _handleTap() {
    if (widget.onTap != null) {
      widget.onTap!();
      return;
    }

    if (widget.comment.repliesCount > 0 && !widget.isReply) {
      setState(() {
        _isExpanded = !_isExpanded;
      });

      if (_isExpanded &&
          widget.replies.isEmpty &&
          !widget.isLoadingReplies &&
          !_repliesRequested) {
        print(
          '📥 Loading replies for comment ${widget.comment.id} in post ${widget.postId}',
        );
        _repliesRequested = true;
        context.read<FeedBloc>().add(
          LoadCommentRepliesEvent(
            commentId: widget.comment.id,
            postId: widget.postId,
            refresh: true,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasReplies = widget.comment.repliesCount > 0;
    final bool showRepliesSection =
        _isExpanded && (widget.replies.isNotEmpty || widget.isLoadingReplies);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Основной комментарий
        GestureDetector(
          onTap: _handleTap,
          child: Container(
            margin: EdgeInsets.only(
              left: widget.isReply ? 32.0 : 8.0,
              right: 8.0,
              bottom: 8.0,
            ),
            decoration: BoxDecoration(
              border: Border(
                left: widget.isReply
                    ? BorderSide(color: Colors.grey.shade300, width: 2.0)
                    : BorderSide.none,
              ),
            ),
            child: Card(
              elevation: 1,
              margin: EdgeInsets.only(left: widget.isReply ? 8.0 : 0),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Заголовок комментария
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.grey.shade300,
                          backgroundImage:
                              widget.comment.authorAvatar.isNotEmpty
                              ? NetworkImage(widget.comment.authorAvatar)
                              : null,
                          child: widget.comment.authorAvatar.isEmpty
                              ? Text(
                                  widget.comment.authorUsername[0]
                                      .toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.comment.authorUsername,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                _formatTime(widget.comment.createdAt),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.comment.isOwner)
                          Icon(
                            Icons.person,
                            size: 14,
                            color: Colors.blue.shade600,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Текст комментария
                    Text(
                      widget.comment.content,
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 8),

                    // Кнопки действий
                    Row(
                      children: [
                        // Лайк
                        GestureDetector(
                          onTap: _handleLikeTap,
                          child: Row(
                            children: [
                              _isLiking
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Icon(
                                      widget.comment.isLiked
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      size: 18,
                                      color: widget.comment.isLiked
                                          ? Colors.red
                                          : Colors.grey,
                                    ),
                              const SizedBox(width: 4),
                              Text(
                                widget.comment.likesCount.toString(),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: widget.comment.isLiked
                                      ? Colors.red
                                      : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),

                        // Ответить
                        if (widget.onReplyTap != null)
                          GestureDetector(
                            onTap: widget.onReplyTap,
                            child: Row(
                              children: const [
                                Icon(Icons.reply, size: 18, color: Colors.grey),
                                SizedBox(width: 4),
                                Text(
                                  'Ответить',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Показать/скрыть ответы (стрелка вверх/вниз)
                        if (hasReplies && !widget.isReply)
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: GestureDetector(
                                onTap: _handleTap,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${widget.comment.repliesCount} ${_getRepliesText(widget.comment.repliesCount)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.blue.shade600,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      _isExpanded
                                          ? Icons.expand_less
                                          : Icons.expand_more,
                                      size: 16,
                                      color: Colors.blue.shade600,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Индикатор загрузки ответов
        if (widget.isLoadingReplies && _isExpanded)
          Padding(
            padding: EdgeInsets.only(
              left: widget.isReply ? 40.0 : 48.0,
              bottom: 12.0,
            ),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),

        // Показать ответы если они загружены
        if (showRepliesSection)
          Padding(
            padding: EdgeInsets.only(left: widget.isReply ? 40.0 : 48.0),
            child: Column(
              children: [
                // Заголовок "Ответы"
                Padding(
                  padding: const EdgeInsets.only(left: 8.0, bottom: 8.0),
                  child: Row(
                    children: [
                      Container(
                        width: 2,
                        height: 16,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Ответы (${widget.replies.length})',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Список ответов
                ...widget.replies
                    .map(
                      (reply) => CommentCard(
                        comment: reply,
                        postId: widget.postId,
                        replies: [],
                        isLoadingReplies: false,
                        isReply: true,
                        onReplyTap: widget.onReplyTap,
                        onLikeTap: widget.onLikeTap,
                      ),
                    )
                    .toList(),
              ],
            ),
          ),

        // Если нет ответов, но комментарий развернут
        if (_isExpanded &&
            widget.replies.isEmpty &&
            !widget.isLoadingReplies &&
            _repliesRequested)
          Padding(
            padding: EdgeInsets.only(
              left: widget.isReply ? 40.0 : 48.0,
              bottom: 12.0,
            ),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Пока нет ответов',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ),
      ],
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()} г назад';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} мес назад';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} д назад';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ч назад';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} мин назад';
    } else {
      return 'только что';
    }
  }

  String _getRepliesText(int count) {
    if (count % 10 == 1 && count % 100 != 11) return 'ответ';
    if (count % 10 >= 2 &&
        count % 10 <= 4 &&
        (count % 100 < 10 || count % 100 >= 20)) {
      return 'ответа';
    }
    return 'ответов';
  }
}
