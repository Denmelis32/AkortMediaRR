import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String id;
  final String username;
  final String? email;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? avatarUrl;
  final String? bio;
  final bool emailVerified;
  final String role;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // НОВЫЕ ПОЛЯ ДЛЯ ПРИВАТНЫХ ЧАТОВ
  final bool? isOnline;
  final DateTime? lastSeen;
  final String? status;

  const User({
    required this.id,
    required this.username,
    this.email,
    this.firstName,
    this.lastName,
    this.phone,
    this.avatarUrl,
    this.bio,
    this.emailVerified = false,
    this.role = 'user',
    this.createdAt,
    this.updatedAt,

    // Инициализируем новые поля
    this.isOnline,
    this.lastSeen,
    this.status,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    print('👤 [User] Parsing user from JSON: ${json['id']}');

    // Безопасные функции для парсинга
    String safeString(dynamic value, [String defaultValue = '']) {
      if (value == null) return defaultValue;
      if (value is String) {
        final str = value.trim();
        return str.isEmpty ? defaultValue : str;
      }
      return value.toString().trim();
    }

    String? safeNullableString(dynamic value) {
      if (value == null) return null;
      if (value is String) {
        final str = value.trim();
        return str.isEmpty ? null : str;
      }
      final str = value.toString().trim();
      return str.isEmpty ? null : str;
    }

    bool safeBool(dynamic value, [bool defaultValue = false]) {
      if (value == null) return defaultValue;
      if (value is bool) return value;
      if (value is String) {
        final str = value.trim().toLowerCase();
        return str == 'true' || str == '1' || str == 'yes';
      }
      if (value is int) return value == 1;
      if (value is num) return value == 1;
      return defaultValue;
    }

    DateTime? parseDate(dynamic dateInput) {
      try {
        if (dateInput == null) return null;
        if (dateInput is DateTime) return dateInput;
        if (dateInput is String) {
          String dateString = dateInput.trim();
          if (dateString.isEmpty) return null;

          if (dateString.endsWith('Z')) {
            return DateTime.parse(dateString);
          }
          if (dateString.contains('T')) {
            return DateTime.parse('${dateString}Z');
          }
          if (RegExp(r'^\d+$').hasMatch(dateString)) {
            final timestamp = int.tryParse(dateString);
            if (timestamp != null) {
              if (timestamp > 1000000000000) {
                return DateTime.fromMillisecondsSinceEpoch(timestamp);
              } else {
                return DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
              }
            }
          }
          return null;
        }
        if (dateInput is int) {
          if (dateInput > 1000000000000) {
            return DateTime.fromMillisecondsSinceEpoch(dateInput);
          } else {
            return DateTime.fromMillisecondsSinceEpoch(dateInput * 1000);
          }
        }
        return null;
      } catch (e) {
        print('⚠️ User date parsing error: $e for input: $dateInput');
        return null;
      }
    }

    return User(
      id: safeString(json['id'], ''),
      username: safeString(json['username'], 'Пользователь'),
      email: safeNullableString(json['email']),
      firstName: safeNullableString(json['first_name']),
      lastName: safeNullableString(json['last_name']),
      phone: safeNullableString(json['phone']),
      avatarUrl: safeNullableString(json['avatar_url']),
      bio: safeNullableString(json['bio']),
      emailVerified: safeBool(json['email_verified'], false),
      role: safeString(json['role'], 'user'),
      createdAt: parseDate(json['created_at']) ?? DateTime.now(),
      updatedAt: parseDate(json['updated_at']),

      // Новые поля для приватных чатов
      isOnline: safeBool(json['is_online']),
      lastSeen: parseDate(json['last_seen']),
      status: safeNullableString(json['status']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    if (email != null && email!.isNotEmpty) 'email': email,
    if (firstName != null && firstName!.isNotEmpty) 'first_name': firstName,
    if (lastName != null && lastName!.isNotEmpty) 'last_name': lastName,
    if (phone != null && phone!.isNotEmpty) 'phone': phone,
    if (avatarUrl != null && avatarUrl!.isNotEmpty) 'avatar_url': avatarUrl,
    if (bio != null && bio!.isNotEmpty) 'bio': bio,
    'email_verified': emailVerified,
    'role': role,
    if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),

    // Новые поля
    if (isOnline != null) 'is_online': isOnline,
    if (lastSeen != null) 'last_seen': lastSeen!.toIso8601String(),
    if (status != null && status!.isNotEmpty) 'status': status,
  };

  // Исправленный геттер для отображаемого имени
  String get displayName {
    final fn = firstName ?? '';
    final ln = lastName ?? '';

    if (fn.isNotEmpty && ln.isNotEmpty) {
      return '$fn $ln';
    } else if (fn.isNotEmpty) {
      return fn;
    } else if (ln.isNotEmpty) {
      return ln;
    }
    return username;
  }

  // Исправленный геттер для полного имени (аналогично displayName)
  String get fullName {
    return displayName;
  }

  // Альтернативный вариант, если нужны разные реализации
  String get safeFullName {
    final fn = firstName ?? '';
    final ln = lastName ?? '';

    if (fn.isNotEmpty && ln.isNotEmpty) {
      return '$fn $ln';
    } else if (fn.isNotEmpty) {
      return fn;
    } else if (ln.isNotEmpty) {
      return ln;
    }
    return username;
  }

  bool get isValid => id.isNotEmpty && username.isNotEmpty;

  static User get empty => User(
    id: '',
    username: 'Пользователь',
  );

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

    // Новые поля
    bool? isOnline,
    DateTime? lastSeen,
    String? status,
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

      // Новые поля
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props =>
      [
        id,
        username,
        email,
        emailVerified,
        isOnline,
        lastSeen,
        status,
      ];

  @override
  String toString() {
    return 'User(id: $id, username: $username, displayName: $displayName)';
  }
}