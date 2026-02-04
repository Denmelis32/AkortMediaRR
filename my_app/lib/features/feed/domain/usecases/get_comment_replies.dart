import 'package:my_app/features/feed/domain/entities/comment.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class GetCommentReplies {
  final FeedRepository repository;

  GetCommentReplies(this.repository);

  Future<List<Comment>> call({
    required String commentId,
    required String postId, // ✅ ПРАВИЛЬНЫЙ ПАРАМЕТР
    int limit = 20,
    int offset = 0,
  }) async {
    return await repository.getCommentReplies(
      commentId: commentId,
      postId: postId, // ✅ ПЕРЕДАЕМ
      limit: limit,
      offset: offset,
    );
  }
}
