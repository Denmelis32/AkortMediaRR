import 'package:equatable/equatable.dart';
import 'user_model.dart';

class Message extends Equatable {
  final String id;
  final String chatId;
  final User sender;
  final String content;
  final String messageType;
  final String? fileUrl;
  final String? fileName;
  final int? fileSize;
  final String? fileMimeType;
  final String? thumbnailUrl;
  final int? imageWidth;
  final int? imageHeight;
  final String? replyTo;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final String status;
  final DateTime? readAt;
  final bool isMine;
  final bool edited;
  final bool deleted;

  const Message({
    required this.id,
    required this.chatId,
    required this.sender,
    required this.content,
    this.messageType = 'text',
    this.fileUrl,
    this.fileName,
    this.fileSize,
    this.fileMimeType,
    this.thumbnailUrl,
    this.imageWidth,
    this.imageHeight,
    this.replyTo,
    required this.createdAt,
    this.updatedAt,
    this.deletedAt,
    this.status = 'sent',
    this.readAt,
    required this.isMine,
    this.edited = false,
    this.deleted = false,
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

  // Безопасный парсинг поля is_mine
  static bool _parseIsMine(
    dynamic value,
    String currentUserId,
    String senderId,
  ) {
    if (value == null) {
      // Если is_mine не указан, проверяем по ID отправителя
      return senderId == currentUserId;
    }

    // Обрабатываем разные типы
    if (value is bool) return value;
    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }
    if (value is num) {
      return value == 1;
    }

    // Если это Map/IdentityMap, пробуем получить булево значение
    if (value is Map) {
      try {
        final map = _safeMap(value);
        // Пробуем разные ключи
        for (var key in ['value', 'result', 'data', 'is_mine']) {
          if (map.containsKey(key)) {
            final innerValue = map[key];
            if (innerValue is bool) return innerValue;
            if (innerValue is String) {
              return innerValue.toLowerCase() == 'true' || innerValue == '1';
            }
            if (innerValue is num) return innerValue == 1;
          }
        }
        // Если не нашли булево значение, считаем false
        return false;
      } catch (e) {
        print('⚠️ Error parsing is_mine from map: $e');
        return false;
      }
    }

    return false;
  }

  factory Message.fromJson(dynamic json, String currentUserId) {
    final safeJson = _safeMap(json);

    // Безопасный парсинг ID
    final id = safeJson['id']?.toString() ?? '';
    final chatId = safeJson['chat_id']?.toString() ?? '';

    // Безопасный парсинг отправителя
    User sender;
    try {
      final senderJson = safeJson['sender'] ?? {};
      if (senderJson is Map) {
        sender = User.fromJson(_safeMap(senderJson));
      } else if (safeJson['sender_id'] != null) {
        // Если sender_id есть, но sender нет - создаем базового пользователя
        sender = User(
          id: safeJson['sender_id']?.toString() ?? '0',
          username: safeJson['sender_username']?.toString() ?? 'Unknown',
          email: '',
          firstName: safeJson['sender_first_name']?.toString(),
          lastName: safeJson['sender_last_name']?.toString(),
          avatarUrl: safeJson['sender_avatar_url']?.toString(),
        );
      } else {
        sender = User.empty;
      }
    } catch (e) {
      print('❌ Error parsing sender: $e');
      print('❌ Sender data: ${safeJson['sender']}');
      sender = User.empty.copyWith(
        id: safeJson['sender_id']?.toString() ?? '0',
        username: safeJson['sender_username']?.toString() ?? 'Unknown',
      );
    // Определяем, мое ли сообщение
    final senderId = sender.id;
    final isMine = _parseIsMine(safeJson['is_mine'], currentUserId, senderId);

    // Безопасный парсинг даты
    DateTime parseDate(dynamic date) {
      if (date == null) return DateTime.now();
      if (date is String) return DateTime.tryParse(date) ?? DateTime.now();
      if (date is DateTime) return date;
      if (date is int) {
        try {
          return DateTime.fromMillisecondsSinceEpoch(date);
        } catch (e) {
          return DateTime.now();
        }
      }
      return DateTime.now();
    }

    // Безопасный парсинг числовых значений
    int? parseInt(dynamic value) {
      if (value == null) return null;
      if (value is int) return value;
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) return parsed;
        // Пробуем парсить double и конвертировать
        final doubleParsed = double.tryParse(value);
        return doubleParsed?.toInt();
      }
      if (value is num) return value.toInt();
      return null;
    }

    // Безопасный парсинг строковых значений
    String? parseString(dynamic value) {
      if (value == null) return null;
      if (value is String) {
        final trimmed = value.trim();
        return trimmed.isEmpty ? null : trimmed;
      }
      final str = value.toString().trim();
      return str.isEmpty ? null : str;
    }

    return Message(
      id: id,
      chatId: chatId,
      sender: sender,
      content: safeJson['content']?.toString() ?? '',
      messageType: safeJson['message_type']?.toString() ?? 'text',
      fileUrl: parseString(safeJson['file_url']),
      fileName: parseString(safeJson['file_name']),
      fileSize: parseInt(safeJson['file_size']),
      fileMimeType: parseString(safeJson['file_mime_type']),
      thumbnailUrl: parseString(safeJson['thumbnail_url']),
      imageWidth: parseInt(safeJson['image_width']),
      imageHeight: parseInt(safeJson['image_height']),
      replyTo: parseString(safeJson['reply_to']),
      createdAt: parseDate(safeJson['created_at']),
      updatedAt: safeJson['updated_at'] != null ? parseDate(
          safeJson['updated_at']) : null,
      deletedAt: safeJson['deleted_at'] != null ? parseDate(
          safeJson['deleted_at']) : null,
      status: safeJson['status']?.toString() ?? 'sent',
      readAt: safeJson['read_at'] != null
          ? parseDate(safeJson['read_at'])
          : null,
      isMine: isMine,
      edited: safeJson['edited'] == true,
      deleted: safeJson['deleted'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'chat_id': chatId,
    'sender': sender.toJson(),
    'content': content,
    'message_type': messageType,
    if (fileUrl != null) 'file_url': fileUrl,
    if (fileName != null) 'file_name': fileName,
    if (fileSize != null) 'file_size': fileSize,
    if (fileMimeType != null) 'file_mime_type': fileMimeType,
    if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
    if (imageWidth != null) 'image_width': imageWidth,
    if (imageHeight != null) 'image_height': imageHeight,
    if (replyTo != null) 'reply_to': replyTo,
    'created_at': createdAt.toIso8601String(),
    if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    if (deletedAt != null) 'deleted_at': deletedAt!.toIso8601String(),
    'status': status,
    if (readAt != null) 'read_at': readAt!.toIso8601String(),
    'is_mine': isMine,
    'edited': edited,
    'deleted': deleted,
  };

  // Геттеры
  bool get isText => messageType == 'text';
  bool get isImage => messageType == 'image';
  bool get isFile => messageType == 'file';
  bool get isSystem => messageType == 'system';
  bool get hasAttachment => fileUrl != null && fileUrl!.isNotEmpty;
  bool get isRead => status == 'read';
  bool get isDelivered => status == 'delivered';
  bool get isSending => status == 'sending';
  bool get hasError => status == 'error';

  bool get isEdited => edited;

  bool get isDeleted => deleted;

  // Валидность сообщения
  bool get isValid => id.isNotEmpty && id != '0' && chatId.isNotEmpty;

  // Копия с изменениями
  Message copyWith({
    String? id,
    String? chatId,
    User? sender,
    String? content,
    String? messageType,
    String? fileUrl,
    String? fileName,
    int? fileSize,
    String? fileMimeType,
    String? thumbnailUrl,
    int? imageWidth,
    int? imageHeight,
    String? replyTo,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    String? status,
    DateTime? readAt,
    bool? isMine,
    bool? edited,
    bool? deleted,
  }) {
    return Message(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      sender: sender ?? this.sender,
      content: content ?? this.content,
      messageType: messageType ?? this.messageType,
      fileUrl: fileUrl ?? this.fileUrl,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      fileMimeType: fileMimeType ?? this.fileMimeType,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      imageWidth: imageWidth ?? this.imageWidth,
      imageHeight: imageHeight ?? this.imageHeight,
      replyTo: replyTo ?? this.replyTo,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      status: status ?? this.status,
      readAt: readAt ?? this.readAt,
      isMine: isMine ?? this.isMine,
      edited: edited ?? this.edited,
      deleted: deleted ?? this.deleted,
    );
  }

  // Системное сообщение
  factory Message.system({
    required String chatId,
    required String content,
  }) {
    return Message(
      id: 'system_${DateTime
          .now()
          .millisecondsSinceEpoch}',
      chatId: chatId,
      sender: User.empty,
      content: content,
      messageType: 'system',
      createdAt: DateTime.now(),
      isMine: false,
    );
  }

  // Временное сообщение
  factory Message.temp({
    required String chatId,
    required User sender,
    required String content,
    String? replyTo,
  }) {
    return Message(
      id: 'temp_${DateTime
          .now()
          .millisecondsSinceEpoch}',
      chatId: chatId,
      sender: sender,
      content: content,
      messageType: 'text',
      createdAt: DateTime.now(),
      status: 'sending',
      isMine: true,
      replyTo: replyTo,
    );
  }

  // Сообщение об ошибке
  factory Message.error({
    required String chatId,
    required User sender,
    required String content,
    String? error,
  }) {
    return Message(
      id: 'error_${DateTime
          .now()
          .millisecondsSinceEpoch}',
      chatId: chatId,
      sender: sender,
      content: error != null ? '$content (Ошибка: $error)' : content,
      messageType: 'text',
      createdAt: DateTime.now(),
      status: 'error',
      isMine: true,
    );
  }

  // Для отладки
  @override
  String toString() {
    return 'Message{id: $id, chatId: $chatId, sender: ${sender
        .username}, content: "${content.length > 20 ? '${content.substring(
        0, 20)}...' : content}", isMine: $isMine, createdAt: $createdAt}';
  }

  @override
  List<Object?> get props => [
    id,
    chatId,
    sender.id,
    content,
    messageType,
    createdAt,
    status,
    isMine,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is Message &&
              runtimeType == other.runtimeType &&
              id == other.id &&
              chatId == other.chatId &&
              sender.id == other.sender.id &&
              content == other.content &&
              messageType == other.messageType &&
              createdAt == other.createdAt &&
              isMine == other.isMine;

  @override
  int get hashCode =>
      id.hashCode ^
      chatId.hashCode ^
      sender.id.hashCode ^
      content.hashCode ^
      messageType.hashCode ^
      createdAt.hashCode ^
      isMine.hashCode;
}