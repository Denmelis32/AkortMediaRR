import 'package:dartz/dartz.dart';
import 'package:my_app/core/error/failures.dart';
import 'package:my_app/features/feed/domain/entities/feed_post.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class CreateRepost {
  final FeedRepository repository;

  CreateRepost(this.repository);

  Future<Either<Failure, FeedPost>> call({
    required String originalPostId,
    String? comment,
    bool showOriginal = true,
    List<String>? hashtags,
  }) async {
    try {
      final repost = await repository.createRepost(
        originalPostId: originalPostId,
        comment: comment,
        showOriginal: showOriginal,
        hashtags: hashtags,
      );
      return Right(repost);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
