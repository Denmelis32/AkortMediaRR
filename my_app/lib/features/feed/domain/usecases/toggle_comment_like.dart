// lib/features/feed/domain/usecases/toggle_comment_like.dart
import 'package:my_app/features/feed/domain/entities/comment.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class ToggleCommentLike {
  final FeedRepository repository;

  ToggleCommentLike(this.repository);

  Future<Comment> call({
    required String commentId,
    String action = 'toggle',
  }) async {
    return await repository.toggleCommentLike(
      commentId: commentId,
      action: action,
    );
  }
}
