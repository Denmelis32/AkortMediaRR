// lib/pages/chat_page/chat_detail_page/components/participants_management_dialog.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/models/chat_models/chat.dart';
import '../../../../../core/models/user_model.dart';
import '../../../../../providers/chat_providers/chat_provider.dart';
import '../utils/chat_utils.dart';

class ParticipantsManagementDialog extends StatefulWidget {
  final Chat chat;
  final User currentUser;

  const ParticipantsManagementDialog({
    super.key,
    required this.chat,
    required this.currentUser,
  });

  @override
  State<ParticipantsManagementDialog> createState() =>
      _ParticipantsManagementDialogState();
}

class _ParticipantsManagementDialogState
    extends State<ParticipantsManagementDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<String> _selectedUsers = [];

  @override
  void initState() {
    super.initState();
    _loadParticipants();
  }

  Future<void> _loadParticipants() async {
    final chatProvider = context.read<ChatProvider>();
    await chatProvider.loadParticipants(chatId: widget.chat.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chatProvider = context.watch<ChatProvider>();
    final participants = chatProvider.selectedChatParticipants ?? [];
    final isCurrentUserAdmin = ChatUtils.isChatAdminOrOwner(widget.chat);

    // Фильтрация участников по поиску
    final filteredParticipants = participants.where((user) {
      if (_searchQuery.isEmpty) return true;
      return user.displayName.toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ) ||
          user.username.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Dialog(
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        child: Column(
          children: [
            // Header
            _buildHeader(context, participants.length),

            // Search bar
            _buildSearchBar(context),

            // Participants list
            Expanded(
              child: _buildParticipantsList(
                context,
                filteredParticipants,
                chatProvider,
                isCurrentUserAdmin,
              ),
            ),

            // Footer actions
            if (isCurrentUserAdmin) _buildFooterActions(context, chatProvider),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int participantCount) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 20, 24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.secondary,
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.people_alt_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Управление участниками',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.chat.name} • $participantCount участников',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              participantCount.toString(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
              Icons.close_rounded,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            const SizedBox(width: 16),
            Icon(
              Icons.search_rounded,
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() => _searchQuery = value);
                },
                decoration: InputDecoration(
                  hintText: 'Поиск участников...',
                  hintStyle: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParticipantsList(
    BuildContext context,
    List<User> participants,
    ChatProvider chatProvider,
    bool isCurrentUserAdmin,
  ) {
    if (chatProvider.participantsState == ParticipantsLoadingState.loading) {
      return _buildLoadingIndicator();
    }

    if (participants.isEmpty) {
      return _buildEmptyState(context);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount:
          participants.length +
          (chatProvider.hasMoreParticipantsForSelectedChat ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == participants.length &&
            chatProvider.hasMoreParticipantsForSelectedChat) {
          return _buildLoadMoreButton(context, chatProvider);
        }

        final user = participants[index];
        return _buildParticipantItem(
          context,
          user,
          chatProvider,
          isCurrentUserAdmin,
        );
      },
    );
  }

  Widget _buildLoadingIndicator() {
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline_rounded,
              size: 64,
              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text('Нет участников', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Пригласите друзей или коллег',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadMoreButton(BuildContext context, ChatProvider chatProvider) {
    if (chatProvider.isLoadingMoreParticipantsForSelectedChat) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: ElevatedButton(
        onPressed: () {
          chatProvider.loadParticipants(chatId: widget.chat.id, loadMore: true);
        },
        child: const Text('Загрузить еще участников'),
      ),
    );
  }

  Widget _buildParticipantItem(
    BuildContext context,
    User user,
    ChatProvider chatProvider,
    bool isCurrentUserAdmin,
  ) {
    final theme = Theme.of(context);
    final isCurrentUser = user.id == widget.currentUser.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.1)),
      ),
      child: ListTile(
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
          child: Text(
            user.displayName.isNotEmpty
                ? user.displayName[0].toUpperCase()
                : '?',
            style: TextStyle(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        title: Row(
          children: [
            Text(
              user.displayName,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            if (isCurrentUser) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Вы',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          '@${user.username}',
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: isCurrentUserAdmin && !isCurrentUser
            ? PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                onSelected: (value) =>
                    _handleUserAction(context, value, user, chatProvider),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'change_role',
                    child: Row(
                      children: [
                        Icon(Icons.admin_panel_settings_rounded, size: 20),
                        const SizedBox(width: 8),
                        const Text('Изменить роль'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'remove',
                    child: Row(
                      children: [
                        Icon(Icons.person_remove_rounded, size: 20),
                        const SizedBox(width: 8),
                        const Text('Удалить из чата'),
                      ],
                    ),
                  ),
                ],
              )
            : null,
      ),
    );
  }

  Widget _buildFooterActions(BuildContext context, ChatProvider chatProvider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withOpacity(0.1),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Закрыть'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () => _showInviteUsersDialog(context, chatProvider),
              child: const Text('Пригласить'),
            ),
          ),
        ],
      ),
    );
  }

  void _handleUserAction(
    BuildContext context,
    String action,
    User user,
    ChatProvider chatProvider,
  ) async {
    switch (action) {
      case 'change_role':
        await _showChangeRoleDialog(context, user, chatProvider);
        break;
      case 'remove':
        await _showRemoveUserDialog(context, user, chatProvider);
        break;
    }
  }

  Future<void> _showChangeRoleDialog(
    BuildContext context,
    User user,
    ChatProvider chatProvider,
  ) async {
    // Получаем текущую роль пользователя
    String currentRole = user.role ?? 'member';
    print(
      '🎯 _showChangeRoleDialog: Меняем роль для ${user.displayName}, текущая роль: $currentRole',
    );

    // Создаем StatefulBuilder для обновления UI внутри диалога
    await showDialog(
      context: context,
      builder: (context) {
        String selectedRole = currentRole;

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Изменить роль для ${user.displayName}'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildRoleRadioTile(
                      context: context,
                      value: 'member',
                      title: 'Участник',
                      description: 'Может отправлять сообщения и читать',
                      currentValue: selectedRole,
                      onChanged: (value) {
                        setState(() {
                          selectedRole = value!;
                          print('✅ Выбрана роль: $selectedRole');
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildRoleRadioTile(
                      context: context,
                      value: 'moderator',
                      title: 'Модератор',
                      description:
                          'Может удалять сообщения и управлять участниками',
                      currentValue: selectedRole,
                      onChanged: (value) {
                        setState(() {
                          selectedRole = value!;
                          print('✅ Выбрана роль: $selectedRole');
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildRoleRadioTile(
                      context: context,
                      value: 'admin',
                      title: 'Администратор',
                      description: 'Полный доступ к управлению чатом',
                      currentValue: selectedRole,
                      onChanged: (value) {
                        setState(() {
                          selectedRole = value!;
                          print('✅ Выбрана роль: $selectedRole');
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    print('❌ Отмена изменения роли');
                    Navigator.pop(context);
                  },
                  child: const Text('Отмена'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (selectedRole != currentRole) {
                      print('🔄 Изменение роли: $currentRole → $selectedRole');

                      final success = await chatProvider.changeUserRole(
                        chatId: widget.chat.id,
                        userId: user.id,
                        role: selectedRole,
                      );

                      Navigator.pop(context);

                      if (success) {
                        ChatUtils.showSuccessSnackbar(
                          context,
                          'Роль изменена на ${_getRoleName(selectedRole)}',
                        );
                      } else {
                        ChatUtils.showErrorSnackbar(
                          context,
                          'Не удалось изменить роль',
                        );
                      }
                    } else {
                      print('ℹ️ Роль не изменилась, закрываем диалог');
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Сохранить'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Вспомогательный метод для создания RadioListTile
  Widget _buildRoleRadioTile({
    required BuildContext context,
    required String value,
    required String title,
    required String description,
    required String currentValue,
    required ValueChanged<String?> onChanged,
  }) {
    final theme = Theme.of(context);
    final isSelected = currentValue == value;

    return Container(
      decoration: BoxDecoration(
        color: isSelected
            ? theme.colorScheme.primary.withOpacity(0.1)
            : theme.colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? theme.colorScheme.primary : Colors.transparent,
          width: 2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            onChanged(value);
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Radio button
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface.withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? theme.colorScheme.primary
                            : Colors.transparent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Role info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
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

  // Метод для получения читаемого названия роли
  String _getRoleName(String role) {
    switch (role) {
      case 'member':
        return 'участник';
      case 'moderator':
        return 'модератор';
      case 'admin':
        return 'администратор';
      case 'owner':
        return 'владелец';
      default:
        return role;
    }
  }

  Future<void> _showRemoveUserDialog(
    BuildContext context,
    User user,
    ChatProvider chatProvider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Удалить ${user.displayName}?'),
        content: const Text(
          'Пользователь будет удален из чата. Это действие нельзя отменить.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await chatProvider.removeUser(
        chatId: widget.chat.id,
        userId: user.id,
      );

      if (success) {
        ChatUtils.showSuccessSnackbar(context, 'Пользователь удален');
      } else {
        ChatUtils.showErrorSnackbar(context, 'Ошибка удаления пользователя');
      }
    }
  }

  Future<void> _showInviteUsersDialog(
    BuildContext context,
    ChatProvider chatProvider,
  ) async {
    // Здесь можно добавить логику для поиска и выбора пользователей
    // Это зависит от того, как у вас реализован поиск пользователей

    ChatUtils.showSuccessSnackbar(
      context,
      'Функция приглашения пользователей будет добавлена в следующем обновлении',
    );
  }
}
