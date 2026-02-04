// lib/features/feed/domain/usecases/toggle_like.dart
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class ToggleLike {
  final FeedRepository repository;

  ToggleLike(this.repository);

  Future<void> call(String postId) async {
    return await repository.toggleLike(postId);
  }
}
