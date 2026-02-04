// lib/features/feed/domain/usecases/get_trending_hashtags.dart
import 'package:my_app/features/feed/domain/entities/hashtag.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class GetTrendingHashtags {
  final FeedRepository repository;

  GetTrendingHashtags(this.repository);

  Future<List<Hashtag>> call({String period = 'daily'}) async {
    return await repository.getTrendingHashtags(period: period);
  }
}
