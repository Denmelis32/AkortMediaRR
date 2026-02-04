// lib/features/feed/domain/usecases/get_feed.dart
import '../entities/feed_post.dart';
import '../repositories/feed_repository.dart';

class GetFeed {
  final FeedRepository repository;

  GetFeed(this.repository); // ✅ Прямой параметр

  Future<List<FeedPost>> call({
    int limit = 20,
    int offset = 0,
    String category = 'all',
    String sortBy = 'newest',
    bool refresh = false,
  }) async {
    return await repository.getFeed(
      limit: limit,
      offset: offset,
      category: category,
      sortBy: sortBy,
      refresh: refresh,
    );
  }
}
