import 'package:dartz/dartz.dart';
import 'package:my_app/core/error/failures.dart';
import 'package:my_app/features/feed/domain/entities/feed_post.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class UpdatePost {
  final FeedRepository repository;

  UpdatePost(this.repository);

  Future<Either<Failure, FeedPost>> call({
    required String postId,
    String? title,
    String? content,
    List<String>? mediaUrls,
    List<String>? hashtags,
    String? visibility,
  }) async {
    try {
      final post = await repository.updatePost(
        postId: postId,
        title: title,
        content: content,
        mediaUrls: mediaUrls,
        hashtags: hashtags,
        visibility: visibility,
      );
      return Right(post);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
