import 'package:dartz/dartz.dart';
import 'package:my_app/core/error/failures.dart';
import 'package:my_app/features/feed/domain/entities/feed_post.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class GetPostsByHashtag {
  final FeedRepository repository;

  GetPostsByHashtag(this.repository);

  Future<Either<Failure, List<FeedPost>>> call({
    required String hashtag,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final posts = await repository.getPostsByHashtag(hashtag);
      return Right(posts);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
