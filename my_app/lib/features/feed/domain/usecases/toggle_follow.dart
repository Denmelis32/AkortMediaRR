import 'package:dartz/dartz.dart';
import 'package:my_app/core/error/failures.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class ToggleFollow {
  final FeedRepository repository;

  ToggleFollow(this.repository);

  Future<Either<Failure, void>> call(String userId) async {
    try {
      await repository.toggleFollow(userId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
