import 'package:dartz/dartz.dart';
import 'package:my_app/core/error/failures.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class DeletePost {
  final FeedRepository repository;

  DeletePost(this.repository);

  Future<Either<Failure, void>> call(String postId) async {
    try {
      await repository.deletePost(postId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
