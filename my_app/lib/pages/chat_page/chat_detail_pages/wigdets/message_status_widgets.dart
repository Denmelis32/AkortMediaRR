import 'package:flutter/material.dart';
import '../../../../core/models/chat_models/chat.dart';
import '../../../../core/models/chat_models/message.dart';

/// Индикатор статуса прочтения сообщения (галочки)
class MessageReadStatusIndicator extends StatelessWidget {
  final Message message;
  final double size;
  final Color readColor;
  final Color unreadColor;

  const MessageReadStatusIndicator({
    super.key,
    required this.message,
    this.size = 12,
    this.readColor = Colors.blue,
    this.unreadColor = Colors.grey,
  });

  @override
  Widget build(BuildContext context) {
    if (message.isSystem || !message.isMine) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(left: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Одинарная галочка для отправленных
          Icon(
            Icons.check,
            size: size,
            color: message.isDelivered ? unreadColor : Colors.grey[300],
          ),

          // Двойная галочка для прочитанных
          if (message.isReadByCurrentUser)
            Icon(Icons.check, size: size, color: readColor),
        ],
      ),
    );
  }
}

/// Счетчик непрочитанных сообщений
class UnreadMessagesCounter extends StatelessWidget {
  final int count;
  final double size;
  final Color backgroundColor;
  final Color textColor;

  const UnreadMessagesCounter({
    super.key,
    required this.count,
    this.size = 18,
    this.backgroundColor = Colors.red,
    this.textColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();

    final displayCount = count > 99 ? '99+' : count.toString();
    final counterSize = count > 9 ? size + 4 : size;

    return Container(
      width: counterSize,
      height: counterSize,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: backgroundColor.withOpacity(0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          displayCount,
          style: TextStyle(
            color: textColor,
            fontSize: count > 9 ? 10 : 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Индикатор "печатает..."
class TypingIndicatorBubble extends StatelessWidget {
  final String userName;
  final Color bubbleColor;
  final Color dotColor;

  const TypingIndicatorBubble({
    super.key,
    this.userName = '',
    this.bubbleColor = const Color(0xFFF0F0F0),
    this.dotColor = Colors.grey,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (userName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                userName,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),

          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDot(0),
              const SizedBox(width: 4),
              _buildDot(1),
              const SizedBox(width: 4),
              _buildDot(2),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDot(int index) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
    );
  }
}

/// Отображение времени последнего прочтения
class LastReadTimeDisplay extends StatelessWidget {
  final DateTime? readAt;
  final String? customText;
  final TextStyle? textStyle;

  const LastReadTimeDisplay({
    super.key,
    this.readAt,
    this.customText,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayText = customText ?? _formatReadTime(readAt);

    if (displayText.isEmpty) return const SizedBox.shrink();

    return Text(
      displayText,
      style:
          textStyle ??
          TextStyle(
            fontSize: 11,
            color: theme.colorScheme.onSurface.withOpacity(0.5),
          ),
    );
  }

  String _formatReadTime(DateTime? time) {
    if (time == null) return '';

    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inSeconds < 60) return 'только что';
    if (difference.inMinutes < 60) return '${difference.inMinutes} мин назад';
    if (difference.inHours < 24) return '${difference.inHours} ч назад';
    if (difference.inDays < 7) return '${difference.inDays} дн назад';

    return '${time.day}.${time.month}.${time.year}';
  }
}

/// Бейдж онлайн статуса
class OnlineStatusBadge extends StatelessWidget {
  final bool isOnline;
  final double size;

  const OnlineStatusBadge({super.key, required this.isOnline, this.size = 10});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isOnline ? Colors.green : Colors.grey,
        shape: BoxShape.circle,
        border: Border.all(
          color: Theme.of(context).colorScheme.surface,
          width: 1.5,
        ),
      ),
    );
  }
}

/// Комбинированный виджет статусов для списка чатов
class ChatStatusBadges extends StatelessWidget {
  final Chat chat;
  final bool showUnreadCount;
  final bool showOnlineStatus;

  const ChatStatusBadges({
    super.key,
    required this.chat,
    this.showUnreadCount = true,
    this.showOnlineStatus = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Онлайн статус для приватных чатов
        if (showOnlineStatus && chat.isPrivate && chat.isOnline)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: OnlineStatusBadge(isOnline: true),
          ),

        // Счетчик непрочитанных
        if (showUnreadCount && chat.hasUnread)
          UnreadMessagesCounter(count: chat.unreadCount),
      ],
    );
  }
}
