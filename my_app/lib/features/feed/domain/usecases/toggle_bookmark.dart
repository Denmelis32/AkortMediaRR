// lib/features/feed/domain/usecases/toggle_bookmark.dart
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class ToggleBookmark {
  final FeedRepository repository;

  ToggleBookmark(this.repository);

  Future<void> call({required String postId}) async {
    return await repository.toggleBookmark(
      postId: postId,
      folder: 'general',
      notes: '',
    );
  }
}
