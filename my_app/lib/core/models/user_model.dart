class User {
  final String id; // ИЗМЕНЕНО: int → String
  final String username;
  final String email;
  final String? avatarUrl;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String role;
  final bool emailVerified;
  final DateTime createdAt;

  const User({
    required this.id,
    required this.username,
    required this.email,
    this.avatarUrl,
    this.firstName,
    this.lastName,
    this.phone,
    this.role = 'user',
    this.emailVerified = false,
    required this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic date) {
      if (date is String) return DateTime.parse(date);
      if (date is DateTime) return date;
      return DateTime.now();
    }

    return User(
      id: json['id'].toString(), // ВСЕГДА как String
      username: json['username'] ?? json['name'] ?? '',
      email: json['email'] ?? '',
      avatarUrl: json['avatar_url'] ?? json['avatarUrl'],
      firstName: json['first_name'] ?? json['firstName'],
      lastName: json['last_name'] ?? json['lastName'],
      phone: json['phone'] ?? '',
      role: json['role'] ?? 'user',
      emailVerified: json['email_verified'] ?? json['emailVerified'] ?? false,
      createdAt: parseDate(json['created_at'] ?? json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'email': email,
    'avatar_url': avatarUrl,
    'first_name': firstName,
    'last_name': lastName,
    'phone': phone,
    'role': role,
    'email_verified': emailVerified,
    'created_at': createdAt.toIso8601String(),
  };

  String get displayName {
    if (firstName != null && firstName!.isNotEmpty) {
      return '$firstName ${lastName ?? ""}'.trim();
    }
    return username.isNotEmpty ? username : email.split('@').first;
  }

  static User get empty => User(
    id: '0',
    username: '',
    email: '',
    createdAt: DateTime.now(),
  );

  User copyWith({
    String? id,
    String? username,
    String? email,
    String? avatarUrl,
    String? firstName,
    String? lastName,
    String? phone,
    String? role,
    bool? emailVerified,
    DateTime? createdAt,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      emailVerified: emailVerified ?? this.emailVerified,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}