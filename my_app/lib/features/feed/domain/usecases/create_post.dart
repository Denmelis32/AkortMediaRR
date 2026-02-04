// lib/features/feed/domain/usecases/create_post.dart
import 'package:my_app/features/feed/domain/entities/feed_post.dart';
import 'package:my_app/features/feed/domain/repositories/feed_repository.dart';

class CreatePost {
  final FeedRepository repository;

  CreatePost(this.repository);

  Future<FeedPost> call({
    required String content,
    String? title,
    List<String>? existingImageUrls,
    List<String> hashtags = const [],
    String visibility = 'public',
  }) async {
    return await repository.createPost(
      content: content,
      title: title,
      existingImageUrls: existingImageUrls,
      hashtags: hashtags,
      visibility: visibility,
    );
  }
}
