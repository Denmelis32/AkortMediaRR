import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../core/models/chat_models/chat.dart';
import '../../../../core/models/user_model.dart';
import '../../../../providers/chat_providers/chat_provider.dart';
import '../utils/chat_utils.dart';
import '../utils/private_chat_utils.dart';
import 'chat_detail_dialogs.dart';
import 'message_status_widgets.dart';

class ChatDetailAppBar {
  static PreferredSizeWidget build({
    required BuildContext context,
    required Chat chat,
    required ChatProvider chatProvider,
    required bool showSearchBar,
    required String? searchQuery,
    required bool searchingMessages,
    required Function(String) onSearchChanged,
    required VoidCallback onSearchToggled,
    required VoidCallback onSearchCleared,
    required VoidCallback onBackPressed,
    User? conversationPartner, // Собеседник для приватного чата
  }) {
    final theme = Theme.of(context);
    final isPrivateChat = chat.type == 'private';

    if (showSearchBar) {
      return AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          onPressed: onSearchCleared,
        ),
        title: _buildSearchField(
          context,
          searchQuery,
          searchingMessages,
          onSearchChanged,
        ),
      );
    }

    return AppBar(
      backgroundColor: theme.colorScheme.surface,
      elevation: 1,
      surfaceTintColor: theme.colorScheme.surface,
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_rounded,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        onPressed: onBackPressed,
        tooltip: 'Назад',
      ),
      title: isPrivateChat && conversationPartner != null
          ? _buildPrivateChatTitle(context, chat, conversationPartner)
          : _buildTitle(context, chat),
      actions: _buildActions(
        context,
        chat,
        chatProvider,
        onSearchToggled,
        conversationPartner,
      ),
    );
  }

  // Заголовок для приватного чата с обновленным статусом
  static Widget _buildPrivateChatTitle(
    BuildContext context,
    Chat chat,
    User conversationPartner,
  ) {
    final theme = Theme.of(context);
    final isOnline = conversationPartner.isOnline ?? false;

    // НОВОЕ: Используем утилиту для форматирования статуса
    final lastSeenText = PrivateChatUtils.getOnlineStatusDescription(
      conversationPartner.isOnline,
      conversationPartner.lastSeen,
    );

    return GestureDetector(
      onTap: () => PrivateChatUtils.showPartnerInfoDialog(
        context: context,
        partner: conversationPartner,
        chat: chat,
      ),
      child: Row(
        children: [
          // Аватар с индикатором онлайн статуса
          Stack(
            children: [
              _buildUserAvatar(context, conversationPartner),
              // НОВОЕ: Используем виджет OnlineStatusBadge
              if (isOnline)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: OnlineStatusBadge(isOnline: true, size: 12),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  conversationPartner.displayName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                // НОВОЕ: Обновленный статус с цветом
                Text(
                  lastSeenText,
                  style: TextStyle(
                    fontSize: 11,
                    color: isOnline
                        ? Colors.green
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          // НОВОЕ: Показываем счетчик непрочитанных в заголовке
          if (chat.unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: UnreadMessagesCounter(count: chat.unreadCount),
            ),
        ],
      ),
    );
  }

  // Заголовок для групповых чатов и каналов
  static Widget _buildTitle(BuildContext context, Chat chat) {
    final theme = Theme.of(context);
    final isChannel = chat.type == 'channel';

    return GestureDetector(
      onTap: () => ChatDetailDialogs.showChatInfoDialog(context, chat),
      child: Row(
        children: [
          _buildChatAvatar(context, chat),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        chat.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // НОВОЕ: Показываем статусы для групповых чатов
                    ChatStatusBadges(
                      chat: chat,
                      showUnreadCount: true,
                      showOnlineStatus: false,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                _buildSubtitle(context, chat),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Создание аватара пользователя
  static Widget _buildUserAvatar(BuildContext context, User user) {
    final theme = Theme.of(context);
    final avatarSize = 40.0;

    if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty) {
      return Container(
        width: avatarSize,
        height: avatarSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
        ),
        child: ClipOval(
          child: CachedNetworkImage(
            imageUrl: user.avatarUrl!,
            width: avatarSize,
            height: avatarSize,
            fit: BoxFit.cover,
            placeholder: (context, url) =>
                _buildUserAvatarPlaceholder(context, user),
            errorWidget: (context, url, error) =>
                _buildUserAvatarPlaceholder(context, user),
          ),
        ),
      );
    }

    return _buildUserAvatarPlaceholder(context, user);
  }

  static Widget _buildUserAvatarPlaceholder(BuildContext context, User user) {
    final theme = Theme.of(context);
    final avatarSize = 40.0;

    return Container(
      width: avatarSize,
      height: avatarSize,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : '?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  // Аватар для чата
  static Widget _buildChatAvatar(BuildContext context, Chat chat) {
    final theme = Theme.of(context);
    final avatarSize = 40.0;

    if (chat.avatarUrl != null && chat.avatarUrl!.isNotEmpty) {
      return Container(
        width: avatarSize,
        height: avatarSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
        ),
        child: ClipOval(
          child: CachedNetworkImage(
            imageUrl: chat.avatarUrl!,
            width: avatarSize,
            height: avatarSize,
            fit: BoxFit.cover,
            placeholder: (context, url) =>
                _buildAvatarPlaceholder(context, chat),
            errorWidget: (context, url, error) =>
                _buildAvatarPlaceholder(context, chat),
          ),
        ),
      );
    }

    return _buildAvatarPlaceholder(context, chat);
  }

  static Widget _buildAvatarPlaceholder(BuildContext context, Chat chat) {
    final theme = Theme.of(context);
    final avatarSize = 40.0;

    return Container(
      width: avatarSize,
      height: avatarSize,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          chat.name.isNotEmpty ? chat.name[0].toUpperCase() : '?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  // Подзаголовок с информацией
  static Widget _buildSubtitle(BuildContext context, Chat chat) {
    final theme = Theme.of(context);
    final isChannel = chat.type == 'channel';

    return Row(
      children: [
        Icon(
          Icons.people_rounded,
          size: 12,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          '${chat.participantsCount}',
          style: TextStyle(
            fontSize: 11,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (isChannel) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Канал',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // Поле поиска
  static Widget _buildSearchField(
    BuildContext context,
    String? searchQuery,
    bool searchingMessages,
    Function(String) onSearchChanged,
  ) {
    final theme = Theme.of(context);

    return TextField(
      autofocus: true,
      controller: TextEditingController(text: searchQuery),
      decoration: InputDecoration(
        hintText: 'Поиск сообщений...',
        hintStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        border: InputBorder.none,
        suffixIcon: searchingMessages
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    theme.colorScheme.primary,
                  ),
                ),
              )
            : null,
      ),
      style: TextStyle(color: theme.colorScheme.onSurface),
      onChanged: onSearchChanged,
    );
  }

  // Действия в AppBar
  static List<Widget> _buildActions(
    BuildContext context,
    Chat chat,
    ChatProvider chatProvider,
    VoidCallback onSearchToggled,
    User? conversationPartner,
  ) {
    final isPrivateChat = chat.type == 'private';

    return [
      IconButton(
        icon: Icon(
          Icons.search_rounded,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        onPressed: onSearchToggled,
        tooltip: 'Поиск сообщений',
      ),
      PopupMenuButton<String>(
        icon: Icon(
          Icons.more_vert_rounded,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        onSelected: (value) => _handleAction(
          context,
          value,
          chat,
          chatProvider,
          conversationPartner,
        ),
        itemBuilder: (context) {
          final menuItems = <PopupMenuEntry<String>>[];

          // Для приватных чатов: Особое меню
          if (isPrivateChat && conversationPartner != null) {
            menuItems.addAll([
              PopupMenuItem(
                value: 'partner_info',
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Информация о собеседнике'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'mark_read',
                child: Row(
                  children: [
                    Icon(Icons.mark_chat_read_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Отметить как прочитанное'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
            ]);
          }

          // Общие пункты меню
          menuItems.addAll([
            const PopupMenuItem(
              value: 'info',
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 20),
                  SizedBox(width: 12),
                  Text('Информация о чате'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'participants',
              child: Row(
                children: [
                  Icon(Icons.people_rounded, size: 20),
                  SizedBox(width: 12),
                  Text('Просмотр участников'),
                ],
              ),
            ),
          ]);

          // Только для групповых чатов и каналов
          if (!isPrivateChat) {
            menuItems.add(
              const PopupMenuItem(
                value: 'manage_participants',
                child: Row(
                  children: [
                    Icon(Icons.settings_applications, size: 20),
                    SizedBox(width: 12),
                    Text('Управление участниками'),
                  ],
                ),
              ),
            );
          }

          if (chat.type == 'channel') {
            menuItems.add(
              const PopupMenuItem(
                value: 'cross_posts',
                child: Row(
                  children: [
                    Icon(Icons.push_pin_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Публикации в ленте'),
                  ],
                ),
              ),
            );
          }

          // НОВОЕ: Меню для статусов прочтения
          menuItems.addAll([
            const PopupMenuDivider(),
            PopupMenuItem(
              value: 'mark_all_read',
              child: Row(
                children: [
                  Icon(Icons.done_all_rounded, size: 20),
                  SizedBox(width: 12),
                  Text('Отметить все как прочитанное'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'settings',
              child: Row(
                children: [
                  Icon(Icons.settings_rounded, size: 20),
                  SizedBox(width: 12),
                  Text('Настройки чата'),
                ],
              ),
            ),
          ]);

          return menuItems;
        },
      ),
    ];
  }

  // Обработка действий меню
  static void _handleAction(
    BuildContext context,
    String value,
    Chat chat,
    ChatProvider chatProvider,
    User? conversationPartner,
  ) {
    switch (value) {
      case 'partner_info':
        if (conversationPartner != null) {
          PrivateChatUtils.showPartnerInfoDialog(
            context: context,
            partner: conversationPartner,
            chat: chat,
          );
        }
        break;

      case 'mark_read':
        chatProvider.markAsRead(chatId: chat.id);
        ChatUtils.showSuccessSnackbar(context, 'Чат отмечен как прочитанный');
        break;

      case 'mark_all_read':
        _showMarkAllReadConfirmation(context, chat, chatProvider);
        break;

      case 'info':
        ChatDetailDialogs.showChatInfoDialog(context, chat);
        break;

      case 'participants':
        ChatDetailDialogs.showParticipantsDialog(context, chat, chatProvider);
        break;

      case 'manage_participants':
        final currentUser = chatProvider.currentUser;
        if (currentUser != null) {
          ChatDetailDialogs.showParticipantsManagementDialog(
            context: context,
            chat: chat,
            currentUser: currentUser,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Не удалось получить информацию о пользователе',
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
        break;

      case 'cross_posts':
        ChatDetailDialogs.showCrossPostsDialog(context, chat, chatProvider);
        break;

      case 'settings':
        ChatDetailDialogs.showChatSettingsDialog(context, chat, chatProvider);
        break;
    }
  }

  // НОВЫЙ МЕТОД: Подтверждение отметки всех как прочитанных
  static Future<void> _showMarkAllReadConfirmation(
    BuildContext context,
    Chat chat,
    ChatProvider chatProvider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Отметить все как прочитанные?'),
        content: Text(
          'Вы отметите все сообщения в чате "${chat.name}" как прочитанные.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Подтвердить'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await chatProvider.markAllUnreadMessagesAsRead(
        chatId: chat.id,
      );
      if (success) {
        ChatUtils.showSuccessSnackbar(
          context,
          'Все сообщения отмечены как прочитанные',
        );
      } else {
        ChatUtils.showErrorSnackbar(context, 'Не удалось отметить сообщения');
      }
    }
  }
}
