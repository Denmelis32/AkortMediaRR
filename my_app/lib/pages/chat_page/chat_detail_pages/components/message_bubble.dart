import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../core/models/chat_models/chat.dart';
import '../../../../core/models/chat_models/message.dart';
import '../../../../core/models/user_model.dart';
import '../utils/chat_utils.dart';
import '../utils/private_chat_utils.dart';
import '../wigdets/message_status_widgets.dart';

class MessageBubble extends StatefulWidget {
  final Message message;
  final Chat chat;
  final User currentUser;
  final bool isOwn;
  final VoidCallback? onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onCrossPost;
  final User? conversationPartner;

  const MessageBubble({
    super.key,
    required this.message,
    required this.chat,
    required this.currentUser,
    required this.isOwn,
    this.onReply,
    this.onEdit,
    this.onDelete,
    this.onCrossPost,
    this.conversationPartner,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  bool _showTypingIndicator = false;
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();

    if (widget.chat.type == 'private' && widget.conversationPartner != null) {
      _startTypingStatusCheck();
    }
  }

  @override
  void didUpdateWidget(MessageBubble oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.chat.type == 'private' &&
        widget.conversationPartner?.id != oldWidget.conversationPartner?.id) {
      _typingTimer?.cancel();
      _startTypingStatusCheck();
    }
  }

  void _startTypingStatusCheck() {
    _typingTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      // В реальном приложении здесь нужно получать статус из провайдера
    });
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    super.dispose();
  }

  // ✅ НОВЫЙ МЕТОД: Форматирование времени прочтения
  String _formatReadTime(DateTime readAt) {
    final now = DateTime.now();
    final difference = now.difference(readAt);

    if (difference.inSeconds < 60) return 'только что';
    if (difference.inMinutes < 60) return '${difference.inMinutes}м';
    if (difference.inHours < 24) return '${difference.inHours}ч';
    if (difference.inDays < 7) return '${difference.inDays}д';

    return DateFormat('dd.MM').format(readAt);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isChannel = widget.chat.type == 'channel';
    final isPrivate = widget.chat.type == 'private';
    final isPhotoMessage = widget.message.isPhoto;
    final maxWidth = MediaQuery.of(context).size.width * 0.65;

    final Color bubbleColor;
    final Color textColor;

    if (isChannel) {
      bubbleColor = theme.colorScheme.surfaceVariant.withOpacity(0.6);
      textColor = theme.colorScheme.onSurfaceVariant;
    } else if (widget.isOwn) {
      bubbleColor = theme.colorScheme.primary;
      textColor = Colors.white;
    } else {
      bubbleColor = isPrivate
          ? theme.colorScheme.surface.withOpacity(0.9)
          : theme.colorScheme.surface;
      textColor = theme.colorScheme.onSurface;
    }

    return Column(
      children: [
        // ИНДИКАТОР ПЕЧАТАНИЯ ДЛЯ ПРИВАТНЫХ ЧАТОВ
        if (_showTypingIndicator && isPrivate && !widget.isOwn)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                if (!isChannel && !widget.isOwn)
                  Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    child: _buildAvatar(theme, widget.conversationPartner),
                  ),
                Flexible(
                  child: Container(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    decoration: BoxDecoration(
                      color: bubbleColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                        ),
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                        ),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

        // САМО СООБЩЕНИЕ
        GestureDetector(
          onLongPress: () => _showContextMenu(context),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: isChannel
                  ? MainAxisAlignment.start
                  : (widget.isOwn
                        ? MainAxisAlignment.end
                        : MainAxisAlignment.start),
              children: [
                if (!isChannel && !widget.isOwn)
                  Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    child: _buildAvatar(theme, widget.message.sender),
                  ),

                Flexible(
                  child: Column(
                    crossAxisAlignment: isChannel
                        ? CrossAxisAlignment.start
                        : (widget.isOwn
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start),
                    children: [
                      if (!isChannel && !widget.isOwn && isPrivate)
                        Padding(
                          padding: const EdgeInsets.only(left: 40, bottom: 2),
                          child: Text(
                            widget.conversationPartner?.displayName ??
                                widget.message.sender.displayName,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),

                      if (!isChannel && !widget.isOwn && !isPrivate)
                        Padding(
                          padding: const EdgeInsets.only(left: 40, bottom: 2),
                          child: Text(
                            widget.message.sender.displayName,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.7,
                              ),
                            ),
                          ),
                        ),

                      // Контейнер для сообщения
                      Container(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        decoration: BoxDecoration(
                          color: bubbleColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: isChannel
                              ? []
                              : [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                        ),
                        child: isPhotoMessage
                            ? _buildPhotoMessage(
                                context,
                                maxWidth,
                                theme,
                                bubbleColor,
                                textColor,
                              )
                            : _buildTextMessage(theme, bubbleColor, textColor),
                      ),

                      // ✅ ОБНОВЛЕНО: Время и статус прочтения
                      Padding(
                        padding: const EdgeInsets.only(
                          top: 2,
                          left: 4,
                          right: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: isChannel
                              ? MainAxisAlignment.start
                              : (widget.isOwn
                                    ? MainAxisAlignment.end
                                    : MainAxisAlignment.start),
                          children: [
                            // ✅ НОВОЕ: Индикатор прочтения для своих сообщений
                            if (widget.isOwn)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: MessageReadStatusIndicator(
                                  message: widget.message,
                                  size: 12,
                                  readColor: theme.colorScheme.primary,
                                  unreadColor: theme.colorScheme.onSurface
                                      .withOpacity(0.4),
                                ),
                              ),

                            Text(
                              DateFormat(
                                'HH:mm',
                              ).format(widget.message.createdAt),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                color: theme.colorScheme.onSurface.withOpacity(
                                  0.4,
                                ),
                              ),
                            ),

                            if (widget.message.edited) ...[
                              const SizedBox(width: 2),
                              Text(
                                'ред.',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  color: theme.colorScheme.onSurface
                                      .withOpacity(0.4),
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],

                            // ✅ НОВОЕ: Информация о времени прочтения
                            if (widget.message.lastReadAt != null &&
                                !widget.isOwn)
                              Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Text(
                                  '👁️ ${_formatReadTime(widget.message.lastReadAt!)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 9,
                                    color: theme.colorScheme.onSurface
                                        .withOpacity(0.3),
                                  ),
                                ),
                              ),

                            if (widget.onCrossPost != null &&
                                !isChannel &&
                                !isPhotoMessage &&
                                widget.message.content.length > 10) ...[
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: widget.onCrossPost,
                                child: Icon(
                                  Icons.push_pin_outlined,
                                  size: 10,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                if (!isChannel && widget.isOwn)
                  Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    child: _buildAvatar(theme, widget.currentUser),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Текстовое сообщение
  Widget _buildTextMessage(
    ThemeData theme,
    Color bubbleColor,
    Color textColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.message.replyTo != null &&
            widget.message.replyTo!.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: bubbleColor.withOpacity(0.8),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                left: BorderSide(
                  color: theme.colorScheme.primary.withOpacity(0.5),
                  width: 2,
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.reply_rounded,
                  size: 12,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.message.replyTo!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: textColor.withOpacity(0.8),
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: SelectableText(
            widget.message.content,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              color: textColor,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  // Фото сообщение
  Widget _buildPhotoMessage(
    BuildContext context,
    double maxWidth,
    ThemeData theme,
    Color bubbleColor,
    Color textColor,
  ) {
    final imageUrl = widget.message.imageUrl!;
    final caption = _extractCaptionFromContent(widget.message.content);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.message.replyTo != null &&
            widget.message.replyTo!.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: bubbleColor.withOpacity(0.8),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                left: BorderSide(
                  color: theme.colorScheme.primary.withOpacity(0.5),
                  width: 2,
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.reply_rounded,
                  size: 12,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.message.replyTo!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: textColor.withOpacity(0.8),
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

        // Изображение
        GestureDetector(
          onTap: () => _showFullScreenImage(context, imageUrl),
          child: ClipRRect(
            borderRadius:
                widget.message.replyTo != null &&
                    widget.message.replyTo!.isNotEmpty
                ? const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  )
                : const BorderRadius.vertical(top: Radius.circular(16)),
            child: Container(
              color: Colors.transparent,
              child: _buildCompactImage(imageUrl, maxWidth, theme),
            ),
          ),
        ),

        // Подпись к фото
        if (caption.isNotEmpty && caption != '🖼️ Фото')
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Text(
              caption,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                color: textColor,
                height: 1.4,
              ),
            ),
          ),
      ],
    );
  }

  // Создание аватара
  Widget _buildAvatar(ThemeData theme, User? user) {
    if (user == null) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.primary.withOpacity(0.2),
              theme.colorScheme.secondary.withOpacity(0.1),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
          border: Border.all(
            color: theme.colorScheme.outline.withOpacity(0.1),
            width: 1,
          ),
        ),
        child: const Center(child: Icon(Icons.person_rounded, size: 12)),
      );
    }

    if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 14,
        backgroundImage: NetworkImage(user.avatarUrl!),
        onBackgroundImageError: (exception, stackTrace) {
          // Если загрузка не удалась
        },
        child: Text(
          user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : '?',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.primary,
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withOpacity(0.2),
            theme.colorScheme.secondary.withOpacity(0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Center(
        child: Text(
          user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : '?',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  String _extractCaptionFromContent(String content) {
    final urlRegex = RegExp(r'https?://[^\s]+');
    final withoutUrl = content.replaceAll(urlRegex, '').trim();

    if (withoutUrl.isEmpty) {
      return '🖼️ Фото';
    }

    return withoutUrl;
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        pageBuilder: (context, animation, secondaryAnimation) {
          return ImageViewerScreen(
            imageUrl: imageUrl,
            caption: _extractCaptionFromContent(widget.message.content),
            senderName:
                widget.conversationPartner?.displayName ??
                widget.message.sender.displayName,
            time: DateFormat(
              'dd.MM.yyyy HH:mm',
            ).format(widget.message.createdAt),
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 200),
      ),
    );
  }

  Widget _buildCompactImage(String imageUrl, double maxWidth, ThemeData theme) {
    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: 300),
      child: Stack(
        children: [
          CachedNetworkImage(
            imageUrl: imageUrl,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              height: 150,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.surfaceVariant.withOpacity(0.4),
                    theme.colorScheme.surfaceVariant.withOpacity(0.2),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            errorWidget: (context, url, error) => Container(
              height: 150,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.surfaceVariant.withOpacity(0.3),
                    theme.colorScheme.surfaceVariant.withOpacity(0.1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.photo_library_outlined,
                      size: 32,
                      color: theme.colorScheme.onSurfaceVariant.withOpacity(
                        0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Не удалось загрузить',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: theme.colorScheme.onSurfaceVariant.withOpacity(
                          0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.zoom_out_map_rounded,
                size: 12,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showContextMenu(BuildContext context) {
    final theme = Theme.of(context);
    final isPhotoMessage = widget.message.isPhoto;
    final imageUrl = widget.message.imageUrl;

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 6),
              width: 32,
              height: 3,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withOpacity(0.1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),

            // ✅ ОБНОВЛЕНО: Добавляем информацию о статусе прочтения
            if (widget.isOwn)
              _buildContextMenuItem(
                context,
                widget.message.isReadByCurrentUser
                    ? Icons.done_all_rounded
                    : Icons.done_rounded,
                widget.message.isReadByCurrentUser
                    ? 'Прочитано ${_formatReadTime(widget.message.lastReadAt ?? widget.message.createdAt)}'
                    : 'Не прочитано',
                widget.message.isReadByCurrentUser ? Colors.blue : Colors.grey,
                () {
                  Navigator.pop(context);
                  // Показываем детальную информацию о статусе прочтения
                  if (widget.message.readByUserIds.isNotEmpty) {
                    ChatUtils.showSuccessSnackbar(
                      context,
                      'Прочитали: ${widget.message.readCount} чел.',
                    );
                  }
                },
              ),

            // ДЛЯ ПРИВАТНЫХ ЧАТОВ: Кнопка информации о собеседнике
            if (widget.chat.type == 'private' &&
                widget.conversationPartner != null)
              _buildContextMenuItem(
                context,
                Icons.person_outline_rounded,
                'Информация о собеседнике',
                theme.colorScheme.primary,
                () {
                  Navigator.pop(context);
                  PrivateChatUtils.showPartnerInfoDialog(
                    context: context,
                    partner: widget.conversationPartner!,
                    chat: widget.chat,
                  );
                },
              ),

            if (widget.onReply != null)
              _buildContextMenuItem(
                context,
                Icons.reply_rounded,
                'Ответить',
                theme.colorScheme.primary,
                widget.onReply!,
              ),

            _buildContextMenuItem(
              context,
              Icons.content_copy_outlined,
              'Копировать текст',
              theme.colorScheme.primary,
              () {
                Navigator.pop(context);
                final text = isPhotoMessage
                    ? _extractCaptionFromContent(widget.message.content)
                    : widget.message.content;
                if (text.isNotEmpty && text != '🖼️ Фото') {
                  Clipboard.setData(ClipboardData(text: text));
                  ChatUtils.showSuccessSnackbar(context, 'Текст скопирован');
                }
              },
            ),

            if (widget.onCrossPost != null && !isPhotoMessage)
              _buildContextMenuItem(
                context,
                Icons.push_pin_outlined,
                'Опубликовать в ленте',
                theme.colorScheme.primary,
                widget.onCrossPost!,
              ),

            if (isPhotoMessage && imageUrl != null)
              _buildContextMenuItem(
                context,
                Icons.link_outlined,
                'Копировать ссылку',
                theme.colorScheme.primary,
                () {
                  Navigator.pop(context);
                  Clipboard.setData(ClipboardData(text: imageUrl!));
                  ChatUtils.showSuccessSnackbar(context, 'Ссылка скопирована');
                },
              ),

            if (widget.onEdit != null && !isPhotoMessage)
              _buildContextMenuItem(
                context,
                Icons.edit_outlined,
                'Редактировать',
                theme.colorScheme.primary,
                widget.onEdit!,
              ),

            if (widget.onDelete != null)
              _buildContextMenuItem(
                context,
                Icons.delete_outline,
                'Удалить',
                theme.colorScheme.error,
                widget.onDelete!,
              ),

            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SizedBox(
                width: double.infinity,
                height: 40,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.onSurface.withOpacity(
                      0.7,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide(
                      color: theme.colorScheme.outline.withOpacity(0.2),
                    ),
                  ),
                  child: Text(
                    'Закрыть',
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContextMenuItem(
    BuildContext context,
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);

    return ListTile(
      dense: true,
      minLeadingWidth: 28,
      visualDensity: VisualDensity.compact,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
      title: Text(
        label,
        style: theme.textTheme.bodyMedium?.copyWith(fontSize: 14),
      ),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }
}

class ImageViewerScreen extends StatelessWidget {
  final String imageUrl;
  final String? caption;
  final String? senderName;
  final String? time;

  const ImageViewerScreen({
    super.key,
    required this.imageUrl,
    this.caption,
    this.senderName,
    this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              maxScale: 5.0,
              minScale: 0.5,
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.contain,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (senderName != null)
                          Text(
                            senderName!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        if (time != null)
                          Text(
                            time!,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (caption != null && caption!.isNotEmpty && caption != '🖼️ Фото')
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  caption!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
