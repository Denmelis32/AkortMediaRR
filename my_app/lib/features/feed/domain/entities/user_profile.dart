import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  final String id;
  final String username;
  final String? email;
  final String? firstName;
  final String? lastName;
  final String? avatarUrl;
  final String? bio;
  final String? website;
  final String? location;
  final DateTime? createdAt;
  final int followersCount;
  final int followingCount;
  final int postsCount;
  final bool isVerified;
  final bool isFollowing;
  final bool isBlocked;
  final Map<String, dynamic>? metadata;

  const UserProfile({
    required this.id,
    required this.username,
    this.email,
    this.firstName,
    this.lastName,
    this.avatarUrl,
    this.bio,
    this.website,
    this.location,
    this.createdAt,
    this.followersCount = 0,
    this.followingCount = 0,
    this.postsCount = 0,
    this.isVerified = false,
    this.isFollowing = false,
    this.isBlocked = false,
    this.metadata,
  });

  String get fullName {
    if (firstName != null && lastName != null) {
      return '$firstName $lastName';
    } else if (firstName != null) {
      return firstName!;
    } else if (lastName != null) {
      return lastName!;
    }
    return username;
  }

  @override
  List<Object?> get props => [
    id,
    username,
    email,
    firstName,
    lastName,
    avatarUrl,
    bio,
    followersCount,
    followingCount,
    postsCount,
    isVerified,
    isFollowing,
  ];

  static UserProfile get empty => UserProfile(id: '', username: 'Пользователь');
}
