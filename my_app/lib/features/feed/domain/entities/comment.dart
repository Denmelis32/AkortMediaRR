// lib/features/feed/domain/entities/comment.dart
import 'package:equatable/equatable.dart';

class Comment extends Equatable {
  final String id;
  final String postId;
  final String userId;
  final String content;
  final String? parentCommentId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int likesCount;
  final int repliesCount;
  final bool isLiked;
  final bool isOwner;
  final Map<String, dynamic> author;

  const Comment({
    required this.id,
    required this.postId,
    required this.userId,
    required this.content,
    this.parentCommentId,
    required this.createdAt,
    required this.updatedAt,
    required this.likesCount,
    required this.repliesCount,
    required this.isLiked,
    required this.isOwner,
    required this.author,
  });

  @override
  List<Object?> get props => [
    id,
    postId,
    userId,
    content,
    parentCommentId,
    createdAt,
    likesCount,
    repliesCount,
    isLiked,
    isOwner,
  ];

  // Вспомогательные геттеры
  String get authorUsername => author['username'] ?? 'Пользователь';

  String get authorAvatar => author['avatar_url'] ?? '';

  String get authorFullName {
    final firstName = author['first_name']?.toString() ?? '';
    final lastName = author['last_name']?.toString() ?? '';
    if (firstName.isNotEmpty && lastName.isNotEmpty)
      return '$firstName $lastName';
    return authorUsername;
  }

  bool get isReply => parentCommentId != null && parentCommentId!.isNotEmpty;

  Comment copyWith({
    String? id,
    String? postId,
    String? userId,
    String? content,
    String? parentCommentId,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? likesCount,
    int? repliesCount,
    bool? isLiked,
    bool? isOwner,
    Map<String, dynamic>? author,
  }) {
    return Comment(
      id: id ?? this.id,
      postId: postId ?? this.postId,
      userId: userId ?? this.userId,
      content: content ?? this.content,
      parentCommentId: parentCommentId ?? this.parentCommentId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      likesCount: likesCount ?? this.likesCount,
      repliesCount: repliesCount ?? this.repliesCount,
      isLiked: isLiked ?? this.isLiked,
      isOwner: isOwner ?? this.isOwner,
      author: author ?? this.author,
    );
  }

  Comment updateLikes({required bool liked}) {
    return copyWith(
      likesCount: liked ? likesCount + 1 : likesCount - 1,
      isLiked: liked,
    );
  }

  Comment incrementReplies() {
    return copyWith(repliesCount: repliesCount + 1);
  }

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id']?.toString() ?? '',
      postId: json['post_id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      parentCommentId: json['parent_comment_id']?.toString(),
      createdAt: DateTime.parse(
        json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        json['updated_at']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      likesCount: (json['likes_count'] as int?) ?? 0,
      repliesCount: (json['replies_count'] as int?) ?? 0,
      isLiked: (json['is_liked'] as bool?) ?? false,
      isOwner: (json['is_owner'] as bool?) ?? false,
      author: json['author'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['author'])
          : {'id': '', 'username': 'Пользователь', 'avatar_url': ''},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'post_id': postId,
      'user_id': userId,
      'content': content,
      'parent_comment_id': parentCommentId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'likes_count': likesCount,
      'replies_count': repliesCount,
      'is_liked': isLiked,
      'is_owner': isOwner,
      'author': author,
    };
  }
}
