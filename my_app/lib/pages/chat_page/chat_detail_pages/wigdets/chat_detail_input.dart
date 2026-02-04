import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/models/chat_models/chat.dart';
import '../../../../core/models/chat_models/message.dart';
import '../../../../core/models/user_model.dart';
import '../../../../providers/chat_providers/chat_provider.dart';
import '../components/message_input.dart';
import '../utils/chat_utils.dart';

class ChatDetailInput {
  static Widget build({
    required BuildContext context,
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool isSending,
    required Chat chat,
    required User currentUser,
    Message? replyingToMessage,
    required VoidCallback onSend,
    required VoidCallback onCancelReply,
    // УДАЛИТЕ этот параметр, если он не нужен в MessageInput:
    // User? conversationPartner,
  }) {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    return Column(
      children: [
        if (replyingToMessage != null)
          buildReplyPreview(
            context: context,
            message: replyingToMessage,
            onCancel: onCancelReply,
          ),
        MessageInput(
          controller: controller,
          focusNode: focusNode,
          isSending: isSending,
          chat: chat,
          currentUser: currentUser,
          onSend: onSend,
          canWrite: _canWriteInChat(chat),
          onAttachPhoto: (photoUrl, caption) async {
            await _sendPhotoMessage(
              context,
              chatProvider,
              chat.id,
              photoUrl,
              caption,
              replyingToMessage?.id,
            );
          },
          onPhotoUploadStart: () {
            ChatUtils.showInfoSnackbar(context, 'Отправляем фото...');
          },
        ),
      ],
    );
  }

  static Future<void> _sendPhotoMessage(
    BuildContext context,
    ChatProvider chatProvider,
    String chatId,
    String photoUrl,
    String? caption,
    String? replyTo,
  ) async {
    try {
      print('📤 ChatDetailInput: Отправка фото сообщения');
      print('🔗 URL фото: $photoUrl');
      print('📝 Подпись: $caption');
      print('↩️ Ответ на: $replyTo');

      final message = await chatProvider.sendMessage(
        chatId: chatId,
        content: caption ?? '',
        messageType: 'image',
        fileUrl: photoUrl,
        fileName: 'photo.jpg',
        fileSize: 0,
        replyTo: replyTo,
      );

      if (message != null) {
        print('✅ ChatDetailInput: Фото сообщение отправлено успешно');
        ChatUtils.showSuccessSnackbar(context, 'Фото отправлено');
      } else {
        print('❌ ChatDetailInput: Не удалось отправить фото сообщение');
        ChatUtils.showErrorSnackbar(context, 'Не удалось отправить фото');
      }
    } catch (e, stackTrace) {
      print('❌ ChatDetailInput: Ошибка отправки фото сообщения: $e');
      print('📋 Stack trace: $stackTrace');
      ChatUtils.showErrorSnackbar(
        context,
        'Ошибка отправки фото: ${e.toString()}',
      );
    }
  }

  static Widget buildReplyPreview({
    required BuildContext context,
    required Message message,
    required VoidCallback onCancel,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outline.withOpacity(0.1)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ответ ${message.sender.displayName}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message.content.length > 50
                      ? '${message.content.substring(0, 50)}...'
                      : message.content,
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.close_rounded,
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }

  static bool _canWriteInChat(Chat chat) {
    if (chat.type == 'channel') {
      final role = chat.userRole;
      return role == 'owner' || role == 'admin' || role == 'moderator';
    }
    return true;
  }
}
