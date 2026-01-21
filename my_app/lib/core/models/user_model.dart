import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String id;
  final String username;
  final String email;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? avatarUrl;
  final String? bio;
  final bool emailVerified;
  final String role;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const User({
    required this.id,
    required this.username,
    required this.email,
    this.firstName,
    this.lastName,
    this.phone,
    this.avatarUrl,
    this.bio,
    this.emailVerified = false,
    this.role = 'user',
    this.createdAt,
    this.updatedAt,
  });

  // Безопасный парсинг
  static Map<String, dynamic> _safeMap(dynamic data) {
    if (data == null) return {};
    if (data is Map<String, dynamic>) return data;
    if (data is Map) {
      final result = <String, dynamic>{};
      data.forEach((key, value) {
        result[key.toString()] = value;
      });
      return result;
    }
    return {};
  }

  factory User.fromJson(dynamic json) {
    final safeJson = _safeMap(json);

    // Парсинг даты
    DateTime? parseDate(dynamic date) {
      if (date == null) return null;
      if (date is String) return DateTime.tryParse(date);
      if (date is DateTime) return date;
      if (date is int) {
        try {
          return DateTime.fromMillisecondsSinceEpoch(date);
        } catch (e) {
          return null;
        }
      }
      return null;
    }

    return User(
      id: safeJson['id']?.toString() ?? '0',
      username: safeJson['username']?.toString() ?? '',
      email: safeJson['email']?.toString() ?? '',
      firstName: safeJson['first_name']?.toString() ??
          safeJson['firstName']?.toString(),
      lastName: safeJson['last_name']?.toString() ??
          safeJson['lastName']?.toString(),
      phone: safeJson['phone']?.toString(),
      avatarUrl: safeJson['avatar_url']?.toString() ??
          safeJson['avatarUrl']?.toString(),
      bio: safeJson['bio']?.toString(),
      emailVerified: safeJson['email_verified'] == true,
      role: safeJson['role']?.toString() ?? 'user',
      createdAt: parseDate(safeJson['created_at']),
      updatedAt: parseDate(safeJson['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'email': email,
    if (firstName != null) 'first_name': firstName,
    if (lastName != null) 'last_name': lastName,
    if (phone != null) 'phone': phone,
    if (avatarUrl != null) 'avatar_url': avatarUrl,
    if (bio != null) 'bio': bio,
    'email_verified': emailVerified,
    'role': role,
    if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
  };

  // Геттеры
  String get displayName {
    if (firstName != null && lastName != null) {
      return '$firstName $lastName';
    } else if (firstName != null) {
      return firstName!;
    } else if (lastName != null) {
      return lastName!;
    }
    return username;
  }

  // Пустой пользователь
  static User get empty => User(
    id: '0',
    username: 'Пользователь',
    email: '',
  );

  // Копия с изменениями
  User copyWith({
    String? id,
    String? username,
    String? email,
    String? firstName,
    String? lastName,
    String? phone,
    String? avatarUrl,
    String? bio,
    bool? emailVerified,
    String? role,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      emailVerified: emailVerified ?? this.emailVerified,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props =>
      [
        id,
        username,
        email,
        emailVerified,
      ];
}