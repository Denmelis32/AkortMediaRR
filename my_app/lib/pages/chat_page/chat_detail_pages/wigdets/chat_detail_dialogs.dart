import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/models/chat_models/chat.dart';
import '../../../../core/models/chat_models/message.dart';
import '../../../../core/models/user_model.dart';
import '../../../../providers/chat_providers/chat_provider.dart';
import '../components/chat_info_dialog.dart';
import '../components/participants_management_dialog.dart';
import '../utils/chat_utils.dart';

class ChatDetailDialogs {
  // ==== ИНФОРМАЦИЯ О ЧАТЕ ====
  static Future<void> showChatInfoDialog(
    BuildContext context,
    Chat chat,
  ) async {
    await showDialog(
      context: context,
      builder: (context) => ChatInfoDialog(chat: chat),
    );
  }

  // ==== РЕДАКТИРОВАНИЕ СООБЩЕНИЯ ====
  static Future<void> showEditMessageDialog({
    required BuildContext context,
    required Message message,
    required ChatProvider chatProvider,
    required Function(String) showSuccessSnackbar,
    required Function(String) showErrorSnackbar,
  }) async {
    final editController = TextEditingController(text: message.content);

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать сообщение'),
        content: TextField(
          controller: editController,
          maxLines: 5,
          minLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newContent = editController.text.trim();
              if (newContent.isNotEmpty && newContent != message.content) {
                try {
                  await chatProvider.editMessage(
                    messageId: message.id,
                    content: newContent,
                  );
                  Navigator.pop(context);
                  showSuccessSnackbar('Сообщение отредактировано');
                } catch (e) {
                  showErrorSnackbar('Ошибка: $e');
                }
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  // ==== УДАЛЕНИЕ СООБЩЕНИЯ ====
  static Future<void> showDeleteMessageDialog({
    required BuildContext context,
    required Message message,
    required String chatId,
    required ChatProvider chatProvider,
    required Function(String) showSuccessSnackbar,
    required Function(String) showErrorSnackbar,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить сообщение?'),
        content: const Text('Это действие нельзя отменить.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await chatProvider.deleteMessage(chatId: chatId, messageId: message.id);
        showSuccessSnackbar('Сообщение удалено');
      } catch (e) {
        showErrorSnackbar('Ошибка: $e');
      }
    }
  }

  // ==== УПРАВЛЕНИЕ УЧАСТНИКАМИ ====
  static Future<void> showParticipantsManagementDialog({
    required BuildContext context,
    required Chat chat,
    required User currentUser, // Требует User, а не User?
  }) async {
    await showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.4),
      builder: (context) => ParticipantsManagementDialog(
        chat: chat,
        currentUser: currentUser, // Теперь точно не null
      ),
    );
  }

  // ==== ПРОСМОТР УЧАСТНИКОВ (старый метод для простого просмотра) ====
  static Future<void> showParticipantsDialog(
    BuildContext context,
    Chat chat,
    ChatProvider chatProvider,
  ) async {
    final participants = chatProvider.selectedChatParticipants ?? [];

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Участники чата (${participants.length})'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: participants.length,
            itemBuilder: (context, index) {
              final user = participants[index];
              return ListTile(
                leading: CircleAvatar(child: Text(user.displayName[0])),
                title: Text(user.displayName),
                subtitle: Text('@${user.username}'),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  // ==== ПУБЛИКАЦИИ В ЛЕНТЕ ====
  static Future<void> showCrossPostsDialog(
    BuildContext context,
    Chat chat,
    ChatProvider chatProvider,
  ) async {
    try {
      await chatProvider.loadCrossPosts(chatId: chat.id);
      final crossPosts = chatProvider.crossPosts;

      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Публикации в ленте'),
          content: crossPosts.isEmpty
              ? const Text('Нет публикаций')
              : SizedBox(
                  width: double.maxFinite,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: crossPosts.length,
                    itemBuilder: (context, index) {
                      final post = crossPosts[index];
                      return ListTile(
                        leading: const Icon(Icons.push_pin_rounded),
                        title: Text(post['title'] ?? 'Без названия'),
                        subtitle: Text(post['createdAt']?.toString() ?? ''),
                      );
                    },
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Закрыть'),
            ),
          ],
        ),
      );
    } catch (e) {
      ChatUtils.showErrorSnackbar(context, 'Ошибка загрузки: $e');
    }
  }

  // ==== НАСТРОЙКИ ЧАТА ====
  static Future<void> showChatSettingsDialog(
    BuildContext context,
    Chat chat,
    ChatProvider chatProvider,
  ) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Настройки чата'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Редактировать информацию'),
              onTap: () {
                Navigator.pop(context);
                _showEditChatInfoDialog(context, chat, chatProvider);
              },
            ),
            ListTile(
              leading: const Icon(Icons.people_rounded),
              title: const Text('Управление участниками'),
              onTap: () {
                Navigator.pop(context);
                // ИСПРАВЛЕНО: Проверяем currentUser на null
                final currentUser = chatProvider.currentUser;
                if (currentUser != null) {
                  showParticipantsManagementDialog(
                    context: context,
                    chat: chat,
                    currentUser: currentUser,
                  );
                } else {
                  ChatUtils.showErrorSnackbar(
                    context,
                    'Не удалось получить информацию о пользователе',
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.people_rounded),
              title: const Text('Просмотр участников'),
              onTap: () {
                Navigator.pop(context);
                showParticipantsDialog(context, chat, chatProvider);
              },
            ),
            if (chat.type == 'channel')
              ListTile(
                leading: const Icon(Icons.push_pin_rounded),
                title: const Text('Публикации в ленте'),
                onTap: () {
                  Navigator.pop(context);
                  showCrossPostsDialog(context, chat, chatProvider);
                },
              ),
            ListTile(
              leading: Icon(
                Icons.exit_to_app_rounded,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                'Покинуть чат',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () {
                Navigator.pop(context);
                _showLeaveChatDialog(context, chat, chatProvider);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  // ==== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ====
  static Future<void> _showEditChatInfoDialog(
    BuildContext context,
    Chat chat,
    ChatProvider chatProvider,
  ) async {
    final nameController = TextEditingController(text: chat.name);
    final descController = TextEditingController(text: chat.description ?? '');

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать чат'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Название чата'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Описание'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await chatProvider.updateChatSettings(
                  chatId: chat.id,
                  settings: {
                    'name': nameController.text,
                    'description': descController.text,
                  },
                );
                Navigator.pop(context);
                ChatUtils.showSuccessSnackbar(context, 'Чат обновлен');
              } catch (e) {
                ChatUtils.showErrorSnackbar(context, 'Ошибка: $e');
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  static Future<void> _showLeaveChatDialog(
    BuildContext context,
    Chat chat,
    ChatProvider chatProvider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Покинуть "${chat.name}"?'),
        content: const Text('Вы уверены, что хотите покинуть этот чат?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Покинуть'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await chatProvider.leaveChat(chat.id);
        Navigator.pop(context); // Закрыть диалог настроек
        ChatUtils.showSuccessSnackbar(context, 'Вы покинули чат');
      } catch (e) {
        ChatUtils.showErrorSnackbar(context, 'Ошибка: $e');
      }
    }
  }
}
