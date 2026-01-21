import 'package:equatable/equatable.dart';

class Chat extends Equatable {
  final String id;
  final String name;
  final String type;
  final String? avatarUrl;
  final String? description;
  final String createdBy;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? lastMessageAt;
  final String userRole;
  final DateTime? joinedAt;
  final DateTime? lastReadAt;
  final bool isPublic;
  final int maxMembers;
  final Map<String, dynamic>? settings;
  final int participantsCount;
  final int unreadCount;
  final String? category;
  final List<String>? tags;
  final bool isMember;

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
    this.category,
    this.tags,
    this.isMember = false,
  });

  // Безопасный парсинг Map в любом формате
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

  factory Chat.fromJson(dynamic json) {
    final safeJson = _safeMap(json);

    // Безопасный парсинг даты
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

    // Безопасный парсинг тегов
    List<String>? parseTags(dynamic tags) {
      if (tags == null) return null;
      if (tags is List) {
        return tags
            .where((tag) => tag != null)
            .map((tag) => tag.toString())
            .toList();
      }
      return null;
    }

    // Безопасный парсинг настроек
    Map<String, dynamic>? parseSettings(dynamic settings) {
      if (settings == null) return null;
      if (settings is Map) {
        final result = <String, dynamic>{};
        settings.forEach((key, value) {
          result[key.toString()] = value;
        });
        return result;
      }
      return null;
    }

    // Безопасный парсинг числовых значений
    int parseInt(dynamic value, [int defaultValue = 0]) {
      if (value == null) return defaultValue;
      if (value is int) return value;
      if (value is String) return int.tryParse(value) ?? defaultValue;
      if (value is num) return value.toInt();
      return defaultValue;
    }

    return Chat(
      id: safeJson['id']?.toString() ?? '0',
      name: safeJson['name']?.toString() ?? 'Название не указано',
      type: safeJson['type']?.toString() ?? 'group',
      avatarUrl:
          safeJson['avatar_url']?.toString() ??
          safeJson['avatarUrl']?.toString(),
      description: safeJson['description']?.toString(),
      createdBy: safeJson['created_by']?.toString() ?? '0',
      createdAt: parseDate(safeJson['created_at']) ?? DateTime.now(),
      updatedAt: parseDate(safeJson['updated_at']),
      lastMessageAt: parseDate(safeJson['last_message_at']),
      userRole: safeJson['user_role']?.toString() ?? 'member',
      joinedAt: parseDate(safeJson['joined_at']),
      lastReadAt: parseDate(safeJson['last_read_at']),
      isPublic: safeJson['is_public'] == true,
      maxMembers: parseInt(safeJson['max_members'], 100),
      settings: parseSettings(safeJson['settings']),
      participantsCount: parseInt(safeJson['participants_count']),
      unreadCount: parseInt(safeJson['unread_count']),
      category: safeJson['category']?.toString(),
      tags: parseTags(safeJson['tags']),
      isMember: safeJson['is_member'] == true,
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
    if (settings != null && settings!.isNotEmpty) 'settings': settings,
    'participants_count': participantsCount,
    'unread_count': unreadCount,
    if (category != null) 'category': category,
    if (tags != null && tags!.isNotEmpty) 'tags': tags,
    'is_member': isMember,
  };

  // Геттеры
  bool get isPrivate => type == 'private';
  bool get isGroup => type == 'group';
  bool get isChannel => type == 'channel';
  bool get hasUnread => unreadCount > 0;
  bool get isOwner => userRole == 'owner';
  bool get isAdmin => userRole == 'admin';

  bool get canJoin => isPublic && !isMember;

  bool get isValid => id.isNotEmpty && id != '0' && id != 'null';

  // Пустой чат
  static Chat get empty => Chat(
    id: '0',
    name: 'Пустой чат',
    type: 'group',
    createdBy: '0',
    createdAt: DateTime.now(),
    userRole: 'member',
    isPublic: false,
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
    String? category,
    List<String>? tags,
    bool? isMember,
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
      category: category ?? this.category,
      tags: tags ?? this.tags,
      isMember: isMember ?? this.isMember,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    type,
    createdBy,
    createdAt,
    isPublic,
    isMember,
    participantsCount,
    unreadCount,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Chat &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          type == other.type;

  @override
  int get hashCode => id.hashCode ^ name.hashCode ^ type.hashCode;
}