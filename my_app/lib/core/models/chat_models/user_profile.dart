// lib/core/models/feed_models/user_profile.dart
import 'package:equatable/equatable.dart';
import '../../../features/feed/domain/entities/feed_post.dart';

class UserProfile extends Equatable {
  final String id;
  final String username;
  final String? email;
  final String firstName;
  final String lastName;
  final String avatarUrl;
  final String? bio;
  final String role;
  final String status;
  final int followersCount;
  final int followingCount;
  final int postsCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isFollowing;
  final bool isOwner;
  final List<FeedPost> recentPosts;

  const UserProfile({
    required this.id,
    required this.username,
    this.email,
    required this.firstName,
    required this.lastName,
    required this.avatarUrl,
    this.bio,
    required this.role,
    required this.status,
    required this.followersCount,
    required this.followingCount,
    required this.postsCount,
    required this.createdAt,
    required this.updatedAt,
    required this.isFollowing,
    required this.isOwner,
    this.recentPosts = const [],
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString(),
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      avatarUrl: json['avatar_url']?.toString() ?? '',
      bio: json['bio']?.toString(),
      role: json['role']?.toString() ?? 'user',
      status: json['status']?.toString() ?? 'active',
      followersCount: json['followers_count'] ?? 0,
      followingCount: json['following_count'] ?? 0,
      postsCount: json['posts_count'] ?? 0,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      isFollowing: json['is_following'] ?? false,
      isOwner: json['is_owner'] ?? false,
      recentPosts:
          (json['recent_posts'] as List<dynamic>?)
              ?.map((item) => FeedPost.fromJson(item))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'email': email,
    'first_name': firstName,
    'last_name': lastName,
    'avatar_url': avatarUrl,
    'bio': bio,
    'role': role,
    'status': status,
    'followers_count': followersCount,
    'following_count': followingCount,
    'posts_count': postsCount,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'is_following': isFollowing,
    'is_owner': isOwner,
    'recent_posts': recentPosts.map((post) => post.toJson()).toList(),
  };

  String get fullName {
    if (firstName.isNotEmpty && lastName.isNotEmpty) {
      return '$firstName $lastName';
    } else if (firstName.isNotEmpty) {
      return firstName;
    } else if (lastName.isNotEmpty) {
      return lastName;
    }
    return username;
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays < 1) return 'Сегодня';
    if (difference.inDays < 30) return '${difference.inDays} д назад';
    if (difference.inDays < 365)
      return '${(difference.inDays / 30).floor()} мес назад';
    return '${(difference.inDays / 365).floor()} г назад';
  }

  UserProfile copyWith({
    String? id,
    String? username,
    String? email,
    String? firstName,
    String? lastName,
    String? avatarUrl,
    String? bio,
    String? role,
    String? status,
    int? followersCount,
    int? followingCount,
    int? postsCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isFollowing,
    bool? isOwner,
    List<FeedPost>? recentPosts,
  }) {
    return UserProfile(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      role: role ?? this.role,
      status: status ?? this.status,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      postsCount: postsCount ?? this.postsCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isFollowing: isFollowing ?? this.isFollowing,
      isOwner: isOwner ?? this.isOwner,
      recentPosts: recentPosts ?? this.recentPosts,
    );
  }

  @override
  List<Object?> get props => [id, username, createdAt];

  static final UserProfile empty = UserProfile(
    id: '',
    username: '',
    firstName: '',
    lastName: '',
    avatarUrl: '',
    role: 'user',
    status: 'active',
    followersCount: 0,
    followingCount: 0,
    postsCount: 0,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
    isFollowing: false,
    isOwner: false,
  );
}
