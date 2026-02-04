// lib/features/feed/domain/usecases/get_comments.dart
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/comment.dart';
import '../repositories/feed_repository.dart';

class GetComments {
  final FeedRepository repository;

  GetComments(this.repository);

  Future<List<Comment>> call({
    required String postId,
    int limit = 50,
    int offset = 0,
    String? parentCommentId,
  }) async {
    return await repository.getComments(
      postId: postId,
      limit: limit,
      offset: offset,
      parentCommentId: parentCommentId,
    );
  }
}
