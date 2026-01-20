import 'package:equatable/equatable.dart';
import 'user_model.dart';

class Message extends Equatable {
  final String id; // ИЗМЕНЕНО: int → String
  final String chatId; // ИЗМЕНЕНО: int → String
  final User sender;
  final String content;
  final String messageType; // 'text', 'image', 'file', 'system'
  final String? fileUrl;
  final String? fileName;
  final int? fileSize;
  final String? fileMimeType;
  final String? thumbnailUrl;
  final int? imageWidth;
  final int? imageHeight;
  final String? replyTo; // ИЗМЕНЕНО: int → String?
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final String status; // 'sending', 'sent', 'delivered', 'read', 'error'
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

  factory Message.fromJson(Map<String, dynamic> json, String currentUserId) { // ИЗМЕНЕНО параметр
    // Парсим отправителя
    final senderJson = json['sender'] ?? {};
    final sender = User.fromJson(senderJson);

    // Определяем, мое ли сообщение
    final isMine = sender.id == currentUserId; // Сравниваем String

    return Message(
      id: json['id'].toString(), // ВСЕГДА как String
      chatId: json['chat_id'].toString(), // ВСЕГДА как String
      sender: sender,
      content: json['content'] ?? '',
      messageType: json['message_type'] ?? 'text',
      fileUrl: json['file_url'],
      fileName: json['file_name'],
      fileSize: json['file_size'],
      fileMimeType: json['file_mime_type'],
      thumbnailUrl: json['thumbnail_url'],
      imageWidth: json['image_width'],
      imageHeight: json['image_height'],
      replyTo: json['reply_to']?.toString(),
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at']) : null,
      deletedAt: json['deleted_at'] != null ? DateTime.tryParse(json['deleted_at']) : null,
      status: json['status'] ?? 'sent',
      readAt: json['read_at'] != null ? DateTime.tryParse(json['read_at']) : null,
      isMine: isMine,
      edited: json['edited'] ?? false,
      deleted: json['deleted'] ?? false,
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
      id: '0',
      chatId: chatId,
      sender: User.empty,
      content: content,
      messageType: 'system',
      createdAt: DateTime.now(),
      isMine: false,
    );
  }

  @override
  List<Object?> get props => [
    id,
    chatId,
    sender.id,
    content,
    createdAt,
  ];
}