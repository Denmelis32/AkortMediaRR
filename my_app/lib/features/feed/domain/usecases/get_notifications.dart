import 'package:dartz/dartz.dart';
import 'package:my_app/core/error/failures.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class GetNotifications {
  final FeedRepository repository;

  GetNotifications(this.repository);

  Future<Either<Failure, List<Map<String, dynamic>>>> call({
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
  }) async {
    try {
      final notifications = await repository.getNotifications(
        limit: limit,
        offset: offset,
        unreadOnly: unreadOnly,
      );
      return Right(notifications);
    } on ServerFailure catch (e) {
      return Left(e);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
