import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/models/chat_models/chat.dart';
import '../../../../core/models/chat_models/message.dart';
import '../../../../core/models/user_model.dart';
import '../../../../providers/chat_providers/chat_provider.dart';
import '../components/message_bubble.dart';
import '../utils/chat_utils.dart';
import 'chat_detail_empty.dart';

class ChatDetailMessages {
  static Widget buildContent({
    required BuildContext context,
    required ChatProvider chatProvider,
    required ScrollController scrollController,
    required Chat chat,
    required User currentUser,
    required Function(Message) onCrossPost,
    required Function(Message) onEdit,
    required Function(Message) onDelete,
    required Function(Message) onReply,
    required bool searchingMessages,
    required List<Message> searchMessageResults,
    required Function(Message) jumpToMessage,
    required FocusNode focusNode,
  }) {
    final theme = Theme.of(context);

    if (searchingMessages) {
      return _buildSearchLoading(context);
    }

    if (searchMessageResults.isNotEmpty) {
      return _buildSearchResults(context, searchMessageResults, jumpToMessage);
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.colorScheme.surface.withOpacity(0.3),
            theme.colorScheme.background,
          ],
        ),
      ),
      child: Consumer<ChatProvider>(
        builder: (context, chatProvider, child) {
          final messages = chatProvider.selectedChatMessages ?? [];

          if (chatProvider.messageState == MessageLoadingState.loading &&
              messages.isEmpty) {
            return _buildLoadingIndicator(context);
          }

          if (messages.isEmpty && chatProvider.selectedChat != null) {
            return ChatDetailEmpty.build(
              context: context,
              chat: chat,
              canWrite: ChatUtils.canWriteInChat(chat),
              focusNode: focusNode,
            );
          }

          return _buildMessagesList(
            context: context,
            messages: messages,
            scrollController: scrollController,
            chat: chat,
            currentUser: currentUser,
            onCrossPost: onCrossPost,
            onEdit: onEdit,
            onDelete: onDelete,
            onReply: onReply,
            chatProvider: chatProvider,
          );
        },
      ),
    );
  }

  static Widget _buildSearchLoading(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Поиск сообщений...',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }

  static Widget _buildSearchResults(
    BuildContext context,
    List<Message> results,
    Function(Message) jumpToMessage,
  ) {
    final theme = Theme.of(context);

    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 64,
              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text('Сообщения не найдены', style: theme.textTheme.titleMedium),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final message = results[index];
        return _buildSearchResultItem(context, message, jumpToMessage);
      },
    );
  }

  static Widget _buildSearchResultItem(
    BuildContext context,
    Message message,
    Function(Message) jumpToMessage,
  ) {
    final theme = Theme.of(context);
    final time = DateFormat('HH:mm').format(message.createdAt);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(child: Text(message.sender.displayName[0])),
        title: Text(message.sender.displayName),
        subtitle: Text(
          message.content,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          time,
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        onTap: () => jumpToMessage(message),
      ),
    );
  }

  static Widget _buildLoadingIndicator(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Загружаем сообщения...',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }

  static Widget _buildMessagesList({
    required BuildContext context,
    required List<Message> messages,
    required ScrollController scrollController,
    required Chat chat,
    required User currentUser,
    required Function(Message) onCrossPost,
    required Function(Message) onEdit,
    required Function(Message) onDelete,
    required Function(Message) onReply,
    required ChatProvider chatProvider,
  }) {
    return CustomScrollView(
      controller: scrollController,
      reverse: true,
      physics: const BouncingScrollPhysics(),
      slivers: [
        if (chatProvider.isLoadingMoreMessagesForSelectedChat)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final messageIndex = messages.length - 1 - index;
              if (messageIndex < 0) return null;

              final message = messages[messageIndex];
              final showDate = _shouldShowDate(messages, messageIndex);

              return Column(
                key: ValueKey(message.id),
                children: [
                  if (showDate) _buildDateSeparator(context, message.createdAt),
                  MessageBubble(
                    message: message,
                    chat: chat,
                    currentUser: currentUser,
                    isOwn: message.sender.id == currentUser.id,
                    onReply: () => onReply(message),
                    onEdit: () => onEdit(message),
                    onDelete: () => onDelete(message),
                    onCrossPost:
                        chat.type == 'channel' &&
                            ChatUtils.isChatAdminOrOwner(chat)
                        ? () => onCrossPost(message)
                        : null,
                  ),
                ],
              );
            }, childCount: messages.length),
          ),
        ),
      ],
    );
  }

  static Widget _buildDateSeparator(BuildContext context, DateTime date) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    String displayDate;

    if (DateUtils.isSameDay(date, now)) {
      displayDate = 'Сегодня';
    } else if (DateUtils.isSameDay(
      date,
      now.subtract(const Duration(days: 1)),
    )) {
      displayDate = 'Вчера';
    } else if (date.year == now.year) {
      displayDate = DateFormat('dd MMMM').format(date);
    } else {
      displayDate = DateFormat('dd MMMM yyyy').format(date);
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceVariant,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            displayDate,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  static bool _shouldShowDate(List<Message> messages, int currentIndex) {
    if (currentIndex == 0) return true;

    final currentDate = messages[currentIndex].createdAt;
    final previousDate = messages[currentIndex - 1].createdAt;

    return !DateUtils.isSameDay(currentDate, previousDate);
  }
}
