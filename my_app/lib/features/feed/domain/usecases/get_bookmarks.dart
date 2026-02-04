import 'package:dartz/dartz.dart';
import 'package:my_app/core/error/failures.dart';
import 'package:my_app/features/feed/domain/entities/feed_post.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class GetBookmarks {
  final FeedRepository repository;

  GetBookmarks(this.repository);

  Future<Either<Failure, List<FeedPost>>> call({
    String? folder,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final bookmarks = await repository.getBookmarks(folder: folder);
      return Right(bookmarks);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
