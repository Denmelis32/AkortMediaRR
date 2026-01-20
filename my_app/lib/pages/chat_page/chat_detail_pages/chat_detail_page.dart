import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/models/chat.dart';
import '../../../core/models/message.dart';
import '../../../core/models/user_model.dart';
import '../../../services/chat_service.dart';

// =================================================================
// 🍎 ЦВЕТА И КОНСТАНТЫ APPLE DESIGN
// =================================================================

final Color _appleSystemBackground = Color(0xFFF2F2F7);
final Color _appleSecondaryBackground = Colors.white;
final Color _appleLabelPrimary = Color(0xFF000000);
final Color _appleLabelSecondary = Color(0xFF3C3C43).withOpacity(0.6);
final Color _appleBlue = Color(0xFF007AFF);
final Color _appleRed = Color(0xFFFF3B30);
final Color _appleSeparator = Color(0xFFC6C6C8);
final Color _appleBubbleOutgoing = Color(0xFF007AFF);
final Color _appleBubbleIncoming = Color(0xFFE5E5EA);
final double _appleCornerRadius = 14.0;

// =================================================================
// 💬 ЭКРАН ДЕТАЛЕЙ ЧАТА - APPLE STYLE (АДАПТИРОВАН ДЛЯ НАШЕГО API)
// =================================================================

class ChatDetailPage extends StatefulWidget {
  final Chat chat;
  final User currentUser;

  const ChatDetailPage({
    super.key,
    required this.chat,
    required this.currentUser,
  });

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  late ChatService _chatService;

  // Состояние
  bool _isSending = false;
  Message? _replyingToMessage;
  bool _showEmojiPicker = false;
  List<Message> _messages = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _offset = 0;
  final int _limit = 30;
  Timer? _typingTimer;
  bool _isTyping = false;
  StreamSubscription<List<Message>>? _messagesSubscription;
  StreamSubscription<Message>? _newMessagesSubscription;

  @override
  void initState() {
    super.initState();
    _chatService = ChatService();
    _setupChat();
  }

  void _setupChat() async {
    // Ждем инициализации сервиса
    await Future.delayed(const Duration(milliseconds: 100));

    // Загружаем сообщения
    _loadMessages();

    // Подписываемся на обновления сообщений
    _messagesSubscription = _chatService.watchMessages(widget.chat.id).listen((messages) {
      if (mounted) {
        setState(() {
          _messages = messages;
        });
        _scrollToBottom();
      }
    });

    // Подписываемся на новые сообщения
    _newMessagesSubscription = _chatService.newMessagesStream.listen((message) {
      if (message.chatId == widget.chat.id && mounted) {
        // Уже обрабатывается через watchMessages
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _typingTimer?.cancel();
    _messagesSubscription?.cancel();
    _newMessagesSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final messages = await _chatService.getMessages(
        chatId: widget.chat.id,
        limit: _limit,
        offset: _offset,
      );

      if (mounted) {
        setState(() {
          _messages = messages;
          _hasMore = messages.length >= _limit;
        });
      }

      _scrollToBottom();
    } catch (e) {
      print('❌ Error loading messages: $e');
      _showErrorSnackbar('Ошибка загрузки сообщений');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);

    try {
      final message = await _chatService.sendMessage(
        chatId: widget.chat.id,
        content: text,
        messageType: 'text',
        replyTo: _replyingToMessage?.id,
      );

      if (message != null) {
        _messageController.clear();
        _replyingToMessage = null;
        _scrollToBottom();

        // Отмечаем сообщение как прочитанное
        _markMessageAsRead(message);
      } else {
        _showErrorSnackbar('Ошибка отправки сообщения');
      }
    } catch (e) {
      _showErrorSnackbar('Ошибка отправки: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _markMessageAsRead(Message message) async {
    try {
      await _chatService.markAsRead(
        chatId: widget.chat.id,
        messageIds: [message.id],
      );
    } catch (e) {
      print('❌ Error marking message as read: $e');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _startTyping() {
    _typingTimer?.cancel();
    if (!_isTyping) {
      setState(() => _isTyping = true);
    }

    _typingTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _isTyping = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _appleSystemBackground,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          if (_replyingToMessage != null) _buildReplyPreview(),
          Expanded(
            child: Stack(
              children: [
                _buildMessagesList(),
                if (_isLoading && _messages.isEmpty)
                  Center(
                    child: CircularProgressIndicator(
                      color: _appleBlue,
                    ),
                  ),
              ],
            ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white.withOpacity(0.8),
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_new_rounded, color: _appleLabelPrimary),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          _buildChatAvatar(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.chat.name,
                  style: TextStyle(
                    color: _appleLabelPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  widget.chat.isPrivate ? 'Приватный чат' : 'Групповой чат',
                  style: TextStyle(
                    color: _appleLabelSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.info_outline_rounded, color: _appleLabelPrimary),
          onPressed: _showChatInfo,
        ),
      ],
    );
  }

  Widget _buildChatAvatar() {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: widget.chat.isGroup
              ? [Color(0xFF5856D6), Color(0xFFAF52DE)]
              : [_appleBlue, Color(0xFF5AC8FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          widget.chat.name.isNotEmpty ? widget.chat.name[0].toUpperCase() : '?',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildReplyPreview() {
    final message = _replyingToMessage!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: _appleSeparator),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 36,
            decoration: BoxDecoration(
              color: _appleBlue,
              borderRadius: BorderRadius.circular(1.5),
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
                    color: _appleLabelSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message.content,
                  style: TextStyle(color: _appleLabelPrimary, fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, size: 20, color: _appleLabelSecondary),
            onPressed: () => setState(() => _replyingToMessage = null),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesList() {
    if (_messages.isEmpty && !_isLoading) {
      return _buildEmptyChatState();
    }

    return RefreshIndicator.adaptive(
      onRefresh: () async {
        setState(() {
          _offset = 0;
          _hasMore = true;
        });
        await _loadMessages();
      },
      color: _appleBlue,
      backgroundColor: Colors.white,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: _messages.length + 1,
        itemBuilder: (context, index) {
          if (index < _messages.length) {
            final message = _messages[index];
            return _buildMessageBubble(message);
          } else {
            return _buildLoadMoreIndicator();
          }
        },
      ),
    );
  }

  Widget _buildEmptyChatState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: _appleSystemBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.message_outlined,
                size: 48,
                color: _appleLabelSecondary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              widget.chat.isGroup ? 'Новый групповой чат' : 'Новый чат',
              style: TextStyle(
                color: _appleLabelPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.chat.isGroup
                  ? 'Начните общение с участниками группы'
                  : 'Начните диалог с ${widget.chat.name}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _appleLabelSecondary,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadMoreIndicator() {
    if (!_hasMore || _messages.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: CupertinoActivityIndicator(
        color: _appleLabelSecondary,
        radius: 12,
      ),
    );
  }

  Widget _buildMessageBubble(Message message) {
    final isOwn = message.isMine;

    return Container(
      margin: EdgeInsets.only(
        bottom: 8,
        left: isOwn ? 60 : 0,
        right: isOwn ? 0 : 60,
      ),
      child: Column(
        crossAxisAlignment: isOwn ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (!isOwn)
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 4),
              child: Text(
                message.sender.displayName,
                style: TextStyle(
                  color: _appleLabelSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          GestureDetector(
            onLongPress: () => _onMessageLongPress(message),
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              decoration: BoxDecoration(
                color: isOwn ? _appleBubbleOutgoing : _appleBubbleIncoming,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _buildMessageContent(message, isOwn),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 12, right: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatMessageTime(message.createdAt),
                  style: TextStyle(
                    color: _appleLabelSecondary,
                    fontSize: 11,
                  ),
                ),
                if (isOwn) ...[
                  const SizedBox(width: 6),
                  _buildStatusIcon(message.status),
                ],
                if (message.edited) ...[
                  const SizedBox(width: 4),
                  Text(
                    'ред.',
                    style: TextStyle(
                      color: _appleLabelSecondary,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageContent(Message message, bool isOwn) {
    final textColor = isOwn ? Colors.white : _appleLabelPrimary;

    if (message.isImage && message.fileUrl != null) {
      return _buildImageMessage(message.fileUrl!);
    } else if (message.isFile && message.fileUrl != null) {
      return _buildFileMessage(message);
    } else {
      return SelectableText(
        message.content,
        style: TextStyle(
          color: textColor,
          fontSize: 16,
          height: 1.4,
        ),
      );
    }
  }

  Widget _buildImageMessage(String imageUrl) {
    return Container(
      constraints: const BoxConstraints(
        maxWidth: 250,
        maxHeight: 200,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              color: _appleSystemBackground,
              child: Center(
                child: CircularProgressIndicator(
                  color: _appleLabelSecondary,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFileMessage(Message message) {
    return Container(
      width: 250,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _appleBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.insert_drive_file_rounded, color: _appleBlue, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.fileName ?? 'Файл',
                  style: TextStyle(
                    color: _appleLabelPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${(message.fileSize ?? 0) ~/ 1024} КБ',
                  style: TextStyle(
                    color: _appleLabelSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIcon(String status) {
    final iconSize = 14.0;
    final color = status == 'read' ? Colors.white : Colors.white.withOpacity(0.7);

    switch (status.toLowerCase()) {
      case 'sent':
        return Icon(Icons.done_rounded, size: iconSize, color: color);
      case 'delivered':
        return Icon(Icons.done_all_rounded, size: iconSize, color: color);
      case 'read':
        return Icon(Icons.done_all_rounded, size: iconSize, color: Colors.blue);
      default:
        return Icon(Icons.done_rounded, size: iconSize, color: color);
    }
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: _appleSeparator),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _buildAttachmentButton(),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: _appleSystemBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _showEmojiPicker ? Icons.keyboard_rounded : Icons.emoji_emotions_outlined,
                        color: _appleLabelSecondary,
                      ),
                      onPressed: _toggleEmojiPicker,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        focusNode: _focusNode,
                        style: TextStyle(color: _appleLabelPrimary, fontSize: 16),
                        decoration: InputDecoration(
                          hintText: 'Сообщение...',
                          hintStyle: TextStyle(color: _appleLabelSecondary),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        minLines: 1,
                        maxLines: 5,
                        onChanged: (_) => _startTyping(),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            _buildSendButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentButton() {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: _appleSystemBackground,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(Icons.add_rounded, color: _appleLabelPrimary, size: 20),
        onPressed: _showAttachmentMenu,
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildSendButton() {
    if (_isSending) {
      return Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: _appleBlue,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
        ),
      );
    }

    final isEnabled = _messageController.text.trim().isNotEmpty;

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: isEnabled ? _appleBlue : _appleSystemBackground,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(
          Icons.send_rounded,
          color: isEnabled ? Colors.white : _appleLabelSecondary,
          size: 18,
        ),
        onPressed: isEnabled ? _sendMessage : null,
        padding: EdgeInsets.zero,
      ),
    );
  }

  // =================================================================
  // 🛠 ФУНКЦИОНАЛЬНЫЕ МЕТОДЫ
  // =================================================================

  void _onMessageLongPress(Message message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildMessageActionSheet(message),
    );
  }

  Widget _buildMessageActionSheet(Message message) {
    final isOwn = message.isMine;

    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(_appleCornerRadius),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.reply_rounded, color: _appleLabelPrimary),
                  title: Text('Ответить', style: TextStyle(color: _appleLabelPrimary)),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _replyingToMessage = message);
                    _focusNode.requestFocus();
                  },
                ),
                Divider(height: 1, color: _appleSeparator),
                ListTile(
                  leading: Icon(Icons.copy_rounded, color: _appleLabelPrimary),
                  title: Text('Копировать', style: TextStyle(color: _appleLabelPrimary)),
                  onTap: () {
                    Navigator.pop(context);
                    _copyToClipboard(message.content);
                  },
                ),
                if (isOwn) ...[
                  Divider(height: 1, color: _appleSeparator),
                  ListTile(
                    leading: Icon(Icons.delete_outline_rounded, color: _appleRed),
                    title: Text('Удалить', style: TextStyle(color: _appleRed)),
                    onTap: () {
                      Navigator.pop(context);
                      _showDeleteDialog(message);
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(_appleCornerRadius),
            ),
            child: ListTile(
              leading: Icon(Icons.cancel_rounded, color: _appleLabelPrimary),
              title: Text('Отмена', style: TextStyle(color: _appleLabelPrimary)),
              onTap: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleEmojiPicker() {
    setState(() {
      _showEmojiPicker = !_showEmojiPicker;
      if (_showEmojiPicker) {
        _focusNode.unfocus();
      }
    });
  }

  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(_appleCornerRadius),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: _appleBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(Icons.photo_rounded, color: _appleBlue, size: 20),
                    ),
                    title: Text('Фото и видео', style: TextStyle(color: _appleLabelPrimary)),
                    onTap: () {
                      Navigator.pop(context);
                      _showNotImplemented('Отправка фото/видео');
                    },
                  ),
                  Divider(height: 1, color: _appleSeparator),
                  ListTile(
                    leading: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: _appleBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(Icons.insert_drive_file_rounded, color: _appleBlue, size: 20),
                    ),
                    title: Text('Документ', style: TextStyle(color: _appleLabelPrimary)),
                    onTap: () {
                      Navigator.pop(context);
                      _showNotImplemented('Отправка документов');
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(_appleCornerRadius),
              ),
              child: ListTile(
                title: Text('Отмена', style: TextStyle(color: _appleLabelPrimary)),
                onTap: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showChatInfo() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        margin: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(_appleCornerRadius),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        _buildChatAvatar(),
                        const SizedBox(height: 16),
                        Text(
                          widget.chat.name,
                          style: TextStyle(
                            color: _appleLabelPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (widget.chat.description != null && widget.chat.description!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              widget.chat.description!,
                              style: TextStyle(
                                color: _appleLabelSecondary,
                                fontSize: 16,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: _appleSeparator),
                  _buildInfoItem('Тип чата', widget.chat.isGroup ? 'Группа' : 'Приватный'),
                  Divider(height: 1, color: _appleSeparator),
                  _buildInfoItem('Создан', _formatDate(widget.chat.createdAt)),
                  Divider(height: 1, color: _appleSeparator),
                  _buildInfoItem('Участники', '${widget.chat.participantsCount}'),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(_appleCornerRadius),
              ),
              child: ListTile(
                title: Text('Закрыть', style: TextStyle(color: _appleLabelPrimary)),
                onTap: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: _appleLabelSecondary,
              fontSize: 16,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              color: _appleLabelPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(Message message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _appleSecondaryBackground,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_appleCornerRadius),
        ),
        title: Text(
          'Удалить сообщение?',
          style: TextStyle(
            color: _appleLabelPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'Сообщение будет удалено только для вас.',
          style: TextStyle(
            color: _appleLabelSecondary,
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Отмена',
              style: TextStyle(
                color: _appleBlue,
                fontSize: 17,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              _showNotImplemented('Удаление сообщений');
            },
            child: Text(
              'Удалить',
              style: TextStyle(
                color: _appleRed,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showNotImplemented(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature временно недоступен'),
        backgroundColor: _appleBlue,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_appleCornerRadius),
        ),
      ),
    );
  }

  void _copyToClipboard(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Сообщение скопировано'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_appleCornerRadius),
        ),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _appleRed,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_appleCornerRadius),
        ),
      ),
    );
  }

  String _formatMessageTime(DateTime time) {
    final now = DateTime.now();
    if (now.difference(time).inHours < 24) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else {
      return '${time.day.toString().padLeft(2, '0')}.${time.month.toString().padLeft(2, '0')} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }
}