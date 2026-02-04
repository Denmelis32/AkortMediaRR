import 'package:dartz/dartz.dart';
import 'package:my_app/core/error/failures.dart';
import 'package:my_app/features/feed/domain/entities/feed_post.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class GetReposts {
  final FeedRepository repository;

  GetReposts(this.repository);

  Future<Either<Failure, List<FeedPost>>> call({
    required String postId,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final reposts = await repository.getReposts(postId);
      return Right(reposts);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
