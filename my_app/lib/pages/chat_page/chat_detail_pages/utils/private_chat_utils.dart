import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../core/models/chat_models/chat.dart';
import '../../../../core/models/chat_models/message.dart';
import '../../../../core/models/user_model.dart';
import '../wigdets/message_status_widgets.dart';
import './chat_utils.dart';

class PrivateChatUtils {
  /// Показать диалог с информацией о собеседнике
  static Future<void> showPartnerInfoDialog({
    required BuildContext context,
    required User partner,
    required Chat chat,
  }) async {
    final theme = Theme.of(context);

    await showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Аватар с онлайн статусом
                Center(
                  child: Stack(
                    children: [
                      _buildPartnerAvatar(context, partner),
                      // НОВОЕ: Используем виджет OnlineStatusBadge
                      if (partner.isOnline == true)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: OnlineStatusBadge(isOnline: true, size: 16),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Имя и онлайн статус
                Center(
                  child: Column(
                    children: [
                      Text(
                        partner.displayName,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '@${partner.username}',
                        style: TextStyle(
                          fontSize: 16,
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // НОВОЕ: Отображаем статус прочтения чата
                      if (chat.unreadCount > 0)
                        UnreadMessagesCounter(count: chat.unreadCount),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Информация о статусе
                _buildInfoSection(context, 'Статус', [
                  _buildInfoItem(
                    'Онлайн статус',
                    partner.isOnline == true ? 'В сети' : 'Не в сети',
                    icon: Icons.circle,
                    color: partner.isOnline == true
                        ? Colors.green
                        : Colors.grey,
                  ),
                  if (partner.lastSeen != null)
                    _buildInfoItem(
                      'Был в сети',
                      ChatUtils.formatLastSeen(partner.lastSeen),
                      icon: Icons.access_time_rounded,
                      color: theme.colorScheme.primary,
                    ),
                ]),

                // Информация о чате
                _buildInfoSection(context, 'Чат', [
                  _buildInfoItem(
                    'Тип чата',
                    chat.isPrivate
                        ? 'Приватный чат'
                        : chat.isGroup
                        ? 'Группа'
                        : 'Канал',
                    icon: Icons.chat_bubble_outline,
                    color: theme.colorScheme.primary,
                  ),
                  _buildInfoItem(
                    'Дата создания',
                    DateFormat('dd.MM.yyyy').format(chat.createdAt),
                    icon: Icons.calendar_today_outlined,
                    color: theme.colorScheme.secondary,
                  ),
                  if (chat.lastMessageAt != null)
                    _buildInfoItem(
                      'Последнее сообщение',
                      DateFormat(
                        'dd.MM.yyyy HH:mm',
                      ).format(chat.lastMessageAt!),
                      icon: Icons.message_outlined,
                      color: theme.colorScheme.tertiary,
                    ),
                ]),

                // Статистика чата
                if (chat.messageCount > 0)
                  _buildInfoSection(context, 'Статистика', [
                    _buildInfoItem(
                      'Сообщений в чате',
                      chat.messageCount.toString(),
                      icon: Icons.numbers_outlined,
                      color: Colors.blue,
                    ),
                    if (chat.mediaCount > 0)
                      _buildInfoItem(
                        'Медиа файлов',
                        chat.mediaCount.toString(),
                        icon: Icons.photo_library_outlined,
                        color: Colors.purple,
                      ),
                    if (chat.unreadCount > 0)
                      _buildInfoItem(
                        'Непрочитанных',
                        chat.unreadCount.toString(),
                        icon: Icons.mark_chat_unread_outlined,
                        color: Colors.orange,
                      ),
                  ]),

                const SizedBox(height: 32),

                // Действия
                Center(
                  child: Column(
                    children: [
                      // Кнопка закрыть
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.onSurface
                              .withOpacity(0.7),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: BorderSide(
                            color: theme.colorScheme.outline.withOpacity(0.2),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 12,
                          ),
                        ),
                        child: const Text('Закрыть'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Форматировать время последней активности
  static String formatLastSeenTime(DateTime? lastSeen) {
    if (lastSeen == null) return 'никогда не был(а) в сети';

    final now = DateTime.now();
    final difference = now.difference(lastSeen);

    if (difference.inSeconds < 60) return 'только что';
    if (difference.inMinutes < 60) return '${difference.inMinutes} мин назад';
    if (difference.inHours < 24) return '${difference.inHours} ч назад';
    if (difference.inDays < 7) return '${difference.inDays} дн назад';
    if (difference.inDays < 30) return 'неделю назад';
    if (difference.inDays < 365) return 'месяц назад';

    return 'более года назад';
  }

  /// Получить текстовое описание онлайн статуса
  static String getOnlineStatusDescription(bool? isOnline, DateTime? lastSeen) {
    if (isOnline == true) return 'В сети';
    if (lastSeen != null) return 'Был(а) ${formatLastSeenTime(lastSeen)}';
    return 'Не в сети';
  }

  /// Проверить активность печатания
  static bool shouldShowTypingIndicator({
    required Map<String, dynamic> typingStatus,
    required String userId,
    int timeoutSeconds = 5,
  }) {
    if (!typingStatus.containsKey(userId)) return false;

    final status = typingStatus[userId];
    if (status is! Map<String, dynamic>) return false;

    final isTyping = status['isTyping'] as bool? ?? false;
    final timestamp = status['timestamp'] as int? ?? 0;

    if (!isTyping) return false;

    final now = DateTime.now().millisecondsSinceEpoch;
    return (now - timestamp) < (timeoutSeconds * 1000);
  }

  /// Получить отображаемое имя для приватного чата
  static String getPrivateChatDisplayName(Chat chat, User? currentUser) {
    if (chat.privateChatPartner != null) {
      return chat.privateChatPartner!.displayName;
    }

    // Если собеседник не загружен, пытаемся извлечь из названия
    final name = chat.name;
    if (name.contains(' с ')) {
      final parts = name.split(' с ');
      if (parts.length > 1) {
        return parts[1];
      }
    }

    return name;
  }

  /// Получить отображаемый аватар для приватного чата
  static String? getPrivateChatDisplayAvatar(Chat chat) {
    if (chat.privateChatPartner?.avatarUrl != null) {
      return chat.privateChatPartner!.avatarUrl;
    }
    return chat.avatarUrl;
  }

  /// Получить статус сообщений для отображения
  static String getMessageStatusDisplay({
    required Message? lastMessage,
    required bool isPrivateChat,
    User? conversationPartner,
  }) {
    if (lastMessage == null) return 'Нет сообщений';

    if (isPrivateChat && conversationPartner != null) {
      if (lastMessage.isReadByCurrentUser) {
        return 'Прочитано ${_formatTimeShort(lastMessage.readAt)}';
      } else if (lastMessage.isMine) {
        return 'Доставлено';
      } else {
        return 'Новое сообщение';
      }
    }

    // Для групповых чатов
    if (lastMessage.isReadByCurrentUser) {
      return 'Вы прочитали';
    } else {
      return 'Непрочитано';
    }
  }

  // Вспомогательные методы
  static Widget _buildPartnerAvatar(BuildContext context, User partner) {
    final theme = Theme.of(context);
    final avatarSize = 80.0;

    return Container(
      width: avatarSize,
      height: avatarSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.colorScheme.primary.withOpacity(0.2),
          width: 2,
        ),
      ),
      child: partner.avatarUrl != null && partner.avatarUrl!.isNotEmpty
          ? ClipOval(
              child: CachedNetworkImage(
                imageUrl: partner.avatarUrl!,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    _buildAvatarFallback(partner, avatarSize, theme),
                errorWidget: (context, url, error) =>
                    _buildAvatarFallback(partner, avatarSize, theme),
              ),
            )
          : _buildAvatarFallback(partner, avatarSize, theme),
    );
  }

  static Widget _buildAvatarFallback(
    User partner,
    double size,
    ThemeData theme,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          partner.displayName.isNotEmpty
              ? partner.displayName[0].toUpperCase()
              : '?',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  static Widget _buildInfoSection(
    BuildContext context,
    String title,
    List<Widget> children,
  ) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withOpacity(0.7),
              letterSpacing: 0.5,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: children),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  static Widget _buildInfoItem(
    String label,
    String value, {
    IconData? icon,
    Color color = Colors.blue,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          if (icon != null)
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
          if (icon != null) const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  static String _formatTimeShort(DateTime? time) {
    if (time == null) return '';
    return DateFormat('HH:mm').format(time);
  }
}
