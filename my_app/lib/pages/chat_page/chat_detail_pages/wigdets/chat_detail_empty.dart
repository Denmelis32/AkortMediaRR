import 'package:flutter/material.dart';

import '../../../../core/models/chat_models/chat.dart';

class ChatDetailEmpty {
  static Widget build({
    required BuildContext context,
    required Chat chat,
    required bool canWrite,
    required FocusNode focusNode,
  }) {
    final theme = Theme.of(context);
    final isChannel = chat.type == 'channel';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isChannel
                    ? Icons.campaign_rounded
                    : Icons.chat_bubble_outline_rounded,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              isChannel ? 'Канал пустой' : 'Нет сообщений',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                isChannel
                    ? (canWrite
                          ? 'Начните общение в канале'
                          : 'Подпишитесь на канал, чтобы получать обновления')
                    : 'Начните общение первым',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 32),
            if (canWrite)
              ElevatedButton(
                onPressed: () => focusNode.requestFocus(),
                child: Text(
                  isChannel ? 'Написать в канал' : 'Написать сообщение',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
