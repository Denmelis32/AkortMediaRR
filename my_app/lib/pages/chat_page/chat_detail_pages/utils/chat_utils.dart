import 'package:flutter/material.dart';

import '../../../../core/models/chat_models/chat.dart';

class ChatUtils {
  // Проверка прав
  static bool canWriteInChat(Chat chat) {
    if (chat.type == 'channel') {
      final role = chat.userRole;
      return role == 'owner' || role == 'admin' || role == 'moderator';
    }
    return true;
  }

  static bool isChatAdminOrOwner(Chat chat) {
    final role = chat.userRole;
    return role == 'owner' || role == 'admin';
  }

  // Всплывающие уведомления
  static void showSuccessSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  static void showErrorSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  static void showInfoSnackbar(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        backgroundColor: Colors.blue,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // Форматирование
  static String formatChatType(String type) {
    switch (type) {
      case 'private':
        return 'Приватный чат';
      case 'group':
        return 'Группа';
      case 'channel':
        return 'Канал';
      default:
        return type;
    }
  }

  // НОВЫЕ МЕТОДЫ ДЛЯ ПРИВАТНЫХ ЧАТОВ

  // Получение имени для приватного чата
  static String getPrivateChatDisplayName(Chat chat, {String? partnerName}) {
    if (partnerName != null && partnerName.isNotEmpty) {
      return partnerName;
    }

    if (chat.name.isNotEmpty && chat.name != 'Private Chat') {
      return chat.name;
    }

    if (chat.description != null && chat.description!.isNotEmpty) {
      return chat.description!;
    }

    return 'Приватный чат';
  }

  // Получение подзаголовка для приватного чата
  static String getPrivateChatSubtitle(
    Chat chat, {
    bool isOnline = false,
    String? lastMessage,
  }) {
    if (lastMessage != null && lastMessage.isNotEmpty) {
      return lastMessage;
    }

    return isOnline ? 'online' : 'offline';
  }

  // Проверка является ли чат приватным
  static bool isPrivateChat(Chat chat) {
    return chat.type == 'private';
  }

  // Проверка можно ли писать в приватном чате
  static bool canWriteInPrivateChat(Chat chat) {
    return chat.isMember == true;
  }

  // Форматирование времени для приватных чатов
  static String formatLastSeen(DateTime? lastSeen) {
    if (lastSeen == null) return 'давно';

    final now = DateTime.now();
    final difference = now.difference(lastSeen);

    if (difference.inMinutes < 1) return 'только что';
    if (difference.inMinutes < 60) return '${difference.inMinutes} мин назад';
    if (difference.inHours < 24) return '${difference.inHours} ч назад';
    if (difference.inDays < 7) return '${difference.inDays} д назад';

    return '${lastSeen.day}.${lastSeen.month}.${lastSeen.year}';
  }
}
