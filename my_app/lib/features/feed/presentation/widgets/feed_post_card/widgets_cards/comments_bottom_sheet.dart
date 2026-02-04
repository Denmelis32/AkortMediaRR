// lib/features/feed/presentation/widgets/comments_bottom_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../domain/entities/comment.dart';
import '../../../bloc/feed_bloc.dart';
import '../../../bloc/feed_event.dart';
import '../../../bloc/feed_state.dart';
import 'comment_card.dart';

class CommentsBottomSheet extends StatefulWidget {
  final String postId;

  const CommentsBottomSheet({Key? key, required this.postId}) : super(key: key);

  @override
  State<CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<CommentsBottomSheet> {
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String? _replyToCommentId;
  String? _replyToUsername;
  bool _initialLoadCompleted = false;

  // Храним состояния развертывания комментариев
  final Map<String, bool> _expandedComments = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentState = context.read<FeedBloc>().state;
      final existingComments = currentState.getCommentsForPost(widget.postId);
      final isLoading = currentState.isCommentsLoading(widget.postId);

      if (existingComments.isEmpty && !isLoading && !_initialLoadCompleted) {
        print('📥 Initial loading comments for post ${widget.postId}');
        context.read<FeedBloc>().add(
          LoadCommentsEvent(postId: widget.postId, refresh: true),
        );
        _initialLoadCompleted = true;
      } else {
        print(
          '📊 Using existing ${existingComments.length} comments for post ${widget.postId}',
        );
      }
    });

    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      final state = context.read<FeedBloc>().state;
      if (!state.isCommentsLoading(widget.postId)) {
        context.read<FeedBloc>().add(
          LoadMoreCommentsEvent(postId: widget.postId),
        );
      }
    }
  }

  void _clearReply() {
    setState(() {
      _replyToCommentId = null;
      _replyToUsername = null;
      _commentController.clear();
    });
  }

  void _setReply(String commentId, String username) {
    setState(() {
      _replyToCommentId = commentId;
      _replyToUsername = username;
      _commentController.text = '@$username ';
    });
    _commentController.selection = TextSelection.fromPosition(
      TextPosition(offset: _commentController.text.length),
    );
  }

  void _sendComment() {
    final content = _commentController.text.trim();
    if (content.isNotEmpty) {
      context.read<FeedBloc>().add(
        CreateCommentEvent(
          postId: widget.postId,
          content: content,
          parentCommentId: _replyToCommentId,
        ),
      );
      _commentController.clear();
      _clearReply();
    }
  }

  // Метод для переключения состояния развертывания
  void _toggleCommentExpansion(String commentId) {
    setState(() {
      _expandedComments[commentId] = !(_expandedComments[commentId] ?? false);
    });

    // Если разворачиваем и ответов нет - загружаем
    if (_expandedComments[commentId] == true) {
      final state = context.read<FeedBloc>().state;
      final replies = state.getRepliesForComment(commentId);
      final isLoadingReplies = state.isCommentRepliesLoading(commentId);

      if (replies.isEmpty && !isLoadingReplies) {
        print('📥 Loading replies for comment $commentId');
        context.read<FeedBloc>().add(
          LoadCommentRepliesEvent(
            commentId: commentId,
            postId: widget.postId,
            refresh: true,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: BlocBuilder<FeedBloc, FeedState>(
        builder: (context, state) {
          final comments = state.getCommentsForPost(widget.postId);
          final isLoading = state.isCommentsLoading(widget.postId);
          final isPosting = state.isPostingComment(widget.postId);

          return Column(
            children: [
              // Хэдер панели
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Комментарии',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    if (comments.isNotEmpty)
                      Text(
                        '${comments.length}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ),

              // Список комментариев
              Expanded(
                child: Stack(
                  children: [
                    // Содержимое
                    Positioned.fill(
                      child: _buildCommentsContent(
                        context,
                        state,
                        comments,
                        isLoading,
                      ),
                    ),

                    // Индикатор загрузки вверху
                    if (isLoading)
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: LinearProgressIndicator(),
                      ),
                  ],
                ),
              ),

              // Поле ввода комментария
              _buildCommentInput(isPosting),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCommentsContent(
    BuildContext context,
    FeedState state,
    List<Comment> comments,
    bool isLoading,
  ) {
    if (isLoading && comments.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (comments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.comment_outlined, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Пока нет комментариев',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'Будьте первым, кто оставит комментарий!',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        _initialLoadCompleted = false;
        _expandedComments.clear();
        context.read<FeedBloc>().add(
          LoadCommentsEvent(postId: widget.postId, refresh: true),
        );
      },
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: comments.length + 1,
        itemBuilder: (context, index) {
          if (index < comments.length) {
            final comment = comments[index];
            final isExpanded = _expandedComments[comment.id] ?? false;

            return BlocSelector<FeedBloc, FeedState, Map<String, dynamic>>(
              selector: (state) {
                final replies = state.getRepliesForComment(comment.id);
                final isLoadingReplies = state.isCommentRepliesLoading(
                  comment.id,
                );
                return {
                  'replies': replies,
                  'isLoadingReplies': isLoadingReplies,
                  'comment': comment,
                };
              },
              builder: (context, data) {
                final replies = data['replies'] as List<Comment>;
                final isLoadingReplies = data['isLoadingReplies'] as bool;
                final currentComment = data['comment'] as Comment;

                return CommentCard(
                  key: ValueKey(
                    'comment_${currentComment.id}_${currentComment.updatedAt.millisecondsSinceEpoch}',
                  ),
                  postId: widget.postId,
                  comment: currentComment,
                  replies: replies,
                  isLoadingReplies: isLoadingReplies,
                  isReply: false,
                  initiallyExpanded: isExpanded,
                  showReplies: isExpanded,
                  onLikeTap: () {
                    context.read<FeedBloc>().add(
                      ToggleCommentLikeEvent(commentId: currentComment.id),
                    );
                  },
                  onReplyTap: () {
                    _setReply(currentComment.id, currentComment.authorUsername);
                  },
                  onTap: () {
                    _toggleCommentExpansion(currentComment.id);
                  },
                );
              },
            );
          } else {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: isLoading
                    ? const CircularProgressIndicator()
                    : const Text(
                        'Это все комментарии',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildCommentInput(bool isPosting) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade300)),
        color: Colors.white,
      ),
      child: Column(
        children: [
          // Индикатор ответа
          if (_replyToUsername != null)
            Container(
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Text(
                    'Ответ ${_replyToUsername != null ? 'на @$_replyToUsername' : ''}',
                    style: TextStyle(color: Colors.blue.shade800, fontSize: 12),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: _clearReply,
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),

          // Поле ввода
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  maxLines: 4,
                  minLines: 1,
                  decoration: InputDecoration(
                    hintText: _replyToUsername != null
                        ? 'Введите ответ...'
                        : 'Напишите комментарий...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                  ),
                  onSubmitted: (_) => _sendComment(),
                ),
              ),
              const SizedBox(width: 8),
              isPosting
                  ? const Padding(
                      padding: EdgeInsets.all(8),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      onPressed: _sendComment,
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.send,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
            ],
          ),
        ],
      ),
    );
  }
}
