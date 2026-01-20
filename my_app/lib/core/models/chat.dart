import 'package:equatable/equatable.dart';

class Chat extends Equatable {
  final String id; // ИЗМЕНЕНО: int → String
  final String name;
  final String type; // 'private', 'group', 'channel'
  final String? avatarUrl;
  final String? description;
  final String createdBy; // ИЗМЕНЕНО: int → String
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? lastMessageAt;
  final String userRole; // 'owner', 'admin', 'member'
  final DateTime? joinedAt;
  final DateTime? lastReadAt;
  final bool isPublic;
  final int maxMembers;
  final Map<String, dynamic>? settings;
  final int participantsCount;
  final int unreadCount;

  const Chat({
    required this.id,
    required this.name,
    required this.type,
    this.avatarUrl,
    this.description,
    required this.createdBy,
    required this.createdAt,
    this.updatedAt,
    this.lastMessageAt,
    required this.userRole,
    this.joinedAt,
    this.lastReadAt,
    this.isPublic = false,
    this.maxMembers = 100,
    this.settings,
    this.participantsCount = 0,
    this.unreadCount = 0,
  });

  factory Chat.fromJson(Map<String, dynamic> json) {
    // Универсальный парсинг даты
    DateTime? parseDate(dynamic date) {
      if (date == null) return null;
      if (date is String) return DateTime.tryParse(date);
      if (date is DateTime) return date;
      return null;
    }

    return Chat(
      id: json['id'].toString(), // ВСЕГДА сохраняем как String
      name: json['name'] ?? '',
      type: json['type'] ?? 'group',
      avatarUrl: json['avatar_url'] ?? json['avatarUrl'],
      description: json['description'],
      createdBy: json['created_by'].toString(), // ВСЕГДА как String
      createdAt: parseDate(json['created_at']) ?? DateTime.now(),
      updatedAt: parseDate(json['updated_at']),
      lastMessageAt: parseDate(json['last_message_at']),
      userRole: json['user_role'] ?? 'member',
      joinedAt: parseDate(json['joined_at']),
      lastReadAt: parseDate(json['last_read_at']),
      isPublic: json['is_public'] ?? false,
      maxMembers: json['max_members'] ?? 100,
      settings: json['settings'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['settings'])
          : null,
      participantsCount: json['participants_count'] ?? 0,
      unreadCount: json['unread_count'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'avatar_url': avatarUrl,
    'description': description,
    'created_by': createdBy,
    'created_at': createdAt.toIso8601String(),
    if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    if (lastMessageAt != null) 'last_message_at': lastMessageAt!.toIso8601String(),
    'user_role': userRole,
    if (joinedAt != null) 'joined_at': joinedAt!.toIso8601String(),
    if (lastReadAt != null) 'last_read_at': lastReadAt!.toIso8601String(),
    'is_public': isPublic,
    'max_members': maxMembers,
    if (settings != null) 'settings': settings,
    'participants_count': participantsCount,
    'unread_count': unreadCount,
  };

  // Геттеры
  bool get isPrivate => type == 'private';
  bool get isGroup => type == 'group';
  bool get isChannel => type == 'channel';

  bool get hasUnread => unreadCount > 0;
  bool get isOwner => userRole == 'owner';
  bool get isAdmin => userRole == 'admin';
  bool get isMember => userRole == 'member';

  // Пустой чат
  static Chat get empty => Chat(
    id: '0',
    name: '',
    type: 'group',
    createdBy: '0',
    createdAt: DateTime.now(),
    userRole: 'member',
  );

  // Копия с изменениями
  Chat copyWith({
    String? id,
    String? name,
    String? type,
    String? avatarUrl,
    String? description,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastMessageAt,
    String? userRole,
    DateTime? joinedAt,
    DateTime? lastReadAt,
    bool? isPublic,
    int? maxMembers,
    Map<String, dynamic>? settings,
    int? participantsCount,
    int? unreadCount,
  }) {
    return Chat(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      description: description ?? this.description,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      userRole: userRole ?? this.userRole,
      joinedAt: joinedAt ?? this.joinedAt,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      isPublic: isPublic ?? this.isPublic,
      maxMembers: maxMembers ?? this.maxMembers,
      settings: settings ?? this.settings,
      participantsCount: participantsCount ?? this.participantsCount,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    type,
    createdBy,
    createdAt,
  ];
}