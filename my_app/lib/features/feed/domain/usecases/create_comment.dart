// lib/features/feed/domain/usecases/create_comment.dart
import 'package:my_app/features/feed/domain/entities/comment.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class CreateComment {
  final FeedRepository repository;

  CreateComment(this.repository);

  Future<Comment> call({
    required String postId,
    required String content,
    String? parentCommentId,
  }) async {
    return await repository.createComment(
      postId: postId,
      content: content,
      parentCommentId: parentCommentId,
    );
  }
}
