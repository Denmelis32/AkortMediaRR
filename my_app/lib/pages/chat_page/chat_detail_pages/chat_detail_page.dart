import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/chat.dart';
import '../../../core/models/message.dart';
import '../../../core/models/user_model.dart';
import '../../../services/chat_service.dart';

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

class _ChatDetailPageState extends State<ChatDetailPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  late ChatService _chatService;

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
  String? _errorMessage;
  bool _chatIdValid = true;
  late AnimationController _animationController;
  late Animation<double> _animation;
  bool _isScrolling = false;
  double _lastScrollOffset = 0;
  bool _scrollControllerInitialized = false;

  @override
  void initState() {
    super.initState();
    _validateChatId();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );

    if (_chatIdValid) {
      print('🎯 ChatDetailPage init with chat: ${widget.chat.id}');
      _initializeChat();
    }

    // Инициализируем ScrollController через пост-фрейм
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _scrollController.addListener(_onScroll);
        _scrollControllerInitialized = true;
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients || !_scrollControllerInitialized) return;

    final currentOffset = _scrollController.offset;
    final isScrollingDown = currentOffset > _lastScrollOffset;

    if (isScrollingDown && currentOffset > 100 && !_isScrolling) {
      setState(() => _isScrolling = true);
    } else if (!isScrollingDown || currentOffset < 50) {
      setState(() => _isScrolling = false);
    }

    _lastScrollOffset = currentOffset;
  }

  void _validateChatId() {
    final chatId = widget.chat.id;

    if (chatId == null ||
        chatId.isEmpty ||
        chatId == 'null' ||
        chatId == '0' ||
        chatId.startsWith('temp_')) {
      print('🔴 CRITICAL: ChatDetailPage received invalid chat ID: "$chatId"');

      setState(() {
        _chatIdValid = false;
        _errorMessage =
        'Неверный ID чата. Пожалуйста, вернитесь и попробуйте снова.';
      });
    } else {
      print('✅ ChatDetailPage initialized with valid chat ID: $chatId');
    }
  }

  void _initializeChat() {
    _chatService = ChatService();
    _setupChat();
  }

  void _setupChat() async {
    await Future.delayed(const Duration(milliseconds: 100));
    print('🎯 Setting up chat page for chat ID: ${widget.chat.id}');
    _loadMessages();

    _messagesSubscription = _chatService.watchMessages(widget.chat.id).listen((messages) {
      if (mounted) {
        // Сортируем сообщения по дате (старые сверху, новые снизу)
        final sortedMessages = List<Message>.from(messages)
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

        setState(() {
          _messages = sortedMessages;
        });
        _scrollToBottom();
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
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    if (_isLoading || !_chatIdValid) return;

    setState(() => _isLoading = true);

    try {
      print('📋 Loading messages for chat: ${widget.chat.id}');

      final messages = await _chatService.getMessages(
        chatId: widget.chat.id,
        limit: _limit,
        offset: _offset,
      );

      // СОРТИРОВКА: старые сообщения сверху, новые снизу
      final sortedMessages = List<Message>.from(messages)
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

      if (mounted) {
        setState(() {
          _messages = sortedMessages;
          _hasMore = messages.length >= _limit;
        });
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });
    } catch (e) {
      print('❌ Error loading messages: $e');
      _showError('Ошибка загрузки сообщений');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending || !_chatIdValid) return;

    print('🚀 Starting to send message: "$text"');

    setState(() => _isSending = true);

    try {
      // Воспроизводим анимацию отправки
      _animationController.forward(from: 0);

      final message = await _chatService.sendMessage(
        chatId: widget.chat.id,
        content: text,
        messageType: 'text',
        replyTo: _replyingToMessage?.id,
      );

      if (message != null) {
        _messageController.clear();
        _replyingToMessage = null;

        // Обновляем список сообщений с сохранением сортировки
        if (mounted) {
          setState(() {
            _messages = List<Message>.from(_messages)
              ..add(message)
              ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
          });
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToBottom();
        });

        _markMessageAsRead(message);

        // Вибрация для подтверждения отправки
        HapticFeedback.lightImpact();
      } else {
        _showError('Ошибка отправки сообщения');
      }
    } catch (e) {
      print('❌ Exception in _sendMessage: $e');
      _showError('Ошибка отправки: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _markMessageAsRead(Message message) async {
    if (!_chatIdValid) return;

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
    if (_scrollController.hasClients &&
        _scrollController.position.maxScrollExtent > 0) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_chatIdValid) {
      return _buildErrorScreen();
    }

    final isDarkMode = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final isDesktop = MediaQuery
        .of(context)
        .size
        .width > 768;

    return CupertinoPageScaffold(
      backgroundColor: CupertinoTheme
          .of(context)
          .scaffoldBackgroundColor,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: isDarkMode
            ? CupertinoColors.darkBackgroundGray
            : CupertinoColors.secondarySystemGroupedBackground,
        border: null,
        middle: _buildNavigationTitle(),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.pop(context),
          child: Icon(
            CupertinoIcons.chevron_left,
            color: CupertinoTheme
                .of(context)
                .primaryColor,
            size: 22,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isScrolling)
              GestureDetector(
                onTap: _scrollToBottom,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: CupertinoTheme
                        .of(context)
                        .primaryColor
                        .withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    CupertinoIcons.chevron_down,
                    size: 16,
                    color: CupertinoTheme
                        .of(context)
                        .primaryColor,
                  ),
                ),
              ),
            const SizedBox(width: 8),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _showChatInfo,
              child: Icon(
                CupertinoIcons.ellipsis_circle,
                color: CupertinoTheme
                    .of(context)
                    .primaryColor,
                size: 22,
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: GestureDetector(
          onTap: () => _focusNode.unfocus(),
          child: Container(
            constraints: BoxConstraints(
                maxWidth: isDesktop ? 800 : double.infinity),
            child: Column(
              children: [
                if (_replyingToMessage != null) _buildReplyPreview(),
                Expanded(
                  child: _buildMessagesList(),
                ),
                _buildMessageInput(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationTitle() {
    return GestureDetector(
      onTap: _showChatInfo,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: _getChatGradient(),
            ),
            child: Center(
              child: Text(
                widget.chat.name.isNotEmpty
                    ? widget.chat.name[0].toUpperCase()
                    : 'C',
                style: const TextStyle(
                  color: CupertinoColors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.chat.name.isNotEmpty ? widget.chat.name : 'Без названия',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                widget.chat.isPrivate ? 'Приватный чат' : 'Групповой чат',
                style: TextStyle(
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  fontSize: 12,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  LinearGradient _getChatGradient() {
    final colors = [
      [const Color(0xFF007AFF), const Color(0xFF5856D6)], // Blue to Purple
      [const Color(0xFF34C759), const Color(0xFF32D74B)], // Green
      [const Color(0xFFFF9500), const Color(0xFFFF2D55)], // Orange to Pink
      [const Color(0xFFAF52DE), const Color(0xFFBF5AF2)], // Purple
      [const Color(0xFFFF3B30), const Color(0xFFFF375F)], // Red to Pink
    ];

    final hash = widget.chat.id.hashCode.abs();
    return LinearGradient(
      colors: colors[hash % colors.length],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  Widget _buildReplyPreview() {
    final message = _replyingToMessage!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: CupertinoTheme
            .of(context)
            .barBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: CupertinoColors.separator.resolveFrom(context),
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  CupertinoTheme
                      .of(context)
                      .primaryColor,
                  CupertinoColors.systemPurple,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ответ ${message.sender.displayName}',
                  style: TextStyle(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message.content,
                  style: TextStyle(
                    color: CupertinoColors.label.resolveFrom(context),
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minSize: 0,
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _replyingToMessage = null);
            },
            child: Icon(
              CupertinoIcons.xmark_circle_fill,
              size: 20,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesList() {
    // FIX: Добавлена проверка на пустые сообщения при загрузке
    if (_messages.isEmpty && !_isLoading) {
      return _buildEmptyChatState();
    }

    // FIX: Добавлен индикатор загрузки
    if (_messages.isEmpty && _isLoading) {
      return const Center(
        child: CupertinoActivityIndicator(radius: 16),
      );
    }

    // FIX: Используем LayoutBuilder для гарантированной инициализации
    return LayoutBuilder(
      builder: (context, constraints) {
        // Даем время на инициализацию ScrollController
        return FutureBuilder<bool>(
          future: Future.delayed(Duration.zero, () => true),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(
                  child: CupertinoActivityIndicator(radius: 12));
            }

            return NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification) {
                  _focusNode.unfocus();
                }
                return false;
              },
              child: CupertinoScrollbar(
                controller: _scrollController,
                thumbVisibility: true,
                thickness: 3,
                thicknessWhileDragging: 6,
                radius: const Radius.circular(3),
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  reverse: false,
                  slivers: [
                    CupertinoSliverRefreshControl(
                      onRefresh: _loadMessages,
                      builder: (context, refreshState, pulledExtent,
                          refreshTriggerPullDistance, refreshIndicatorExtent) {
                        return Container(
                          height: refreshIndicatorExtent,
                          alignment: Alignment.bottomCenter,
                          child: CupertinoActivityIndicator(
                            radius: 12,
                            animating: refreshState ==
                                RefreshIndicatorMode.refresh ||
                                refreshState == RefreshIndicatorMode.drag,
                          ),
                        );
                      },
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.only(top: 16, bottom: 8),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                              (context, index) {
                            // FIX: Добавлена проверка на границы списка
                            if (index >= _messages.length)
                              return const SizedBox.shrink();

                            final message = _messages[index];
                            final isOwn = message.isMine;

                            // Проверяем, нужно ли показывать аватар
                            bool showAvatar = !isOwn;
                            if (index > 0) {
                              final prevMessage = _messages[index - 1];
                              showAvatar = showAvatar &&
                                  prevMessage.sender.id != message.sender.id;
                            }

                            return Padding(
                              padding: EdgeInsets.only(
                                bottom: 8,
                                left: isOwn ? 60 : 16,
                                right: isOwn ? 16 : 60,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisAlignment: isOwn
                                    ? MainAxisAlignment.end
                                    : MainAxisAlignment.start,
                                children: [
                                  if (!isOwn && showAvatar)
                                    Container(
                                      width: 32,
                                      height: 32,
                                      margin: const EdgeInsets.only(right: 8),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: [
                                            CupertinoColors.systemBlue,
                                            CupertinoColors.systemPurple,
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          message.sender.displayName.isNotEmpty
                                              ? message.sender.displayName[0]
                                              .toUpperCase()
                                              : '?',
                                          style: const TextStyle(
                                            color: CupertinoColors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    if (!isOwn)
                                      const SizedBox(width: 40),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: isOwn
                                          ? CrossAxisAlignment.end
                                          : CrossAxisAlignment.start,
                                      children: [
                                        if (!isOwn && showAvatar)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                left: 8, bottom: 4),
                                            child: Text(
                                              message.sender.displayName,
                                              style: TextStyle(
                                                color: CupertinoColors
                                                    .secondaryLabel.resolveFrom(
                                                    context),
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                                letterSpacing: -0.2,
                                              ),
                                            ),
                                          ),
                                        GestureDetector(
                                          onLongPress: () =>
                                              _onMessageLongPress(message),
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                          },
                                          child: Container(
                                            constraints: BoxConstraints(
                                              maxWidth: MediaQuery
                                                  .of(context)
                                                  .size
                                                  .width * 0.7,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 12,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isOwn
                                                  ? CupertinoTheme
                                                  .of(context)
                                                  .primaryColor
                                                  : CupertinoColors
                                                  .secondarySystemFill
                                                  .resolveFrom(context),
                                              borderRadius: BorderRadius.only(
                                                topLeft: const Radius.circular(
                                                    20),
                                                topRight: const Radius.circular(
                                                    20),
                                                bottomLeft: Radius.circular(
                                                    isOwn ? 20 : 4),
                                                bottomRight: Radius.circular(
                                                    isOwn ? 4 : 20),
                                              ),
                                            ),
                                            child: Text(
                                              message.content,
                                              style: TextStyle(
                                                color: isOwn
                                                    ? CupertinoColors.white
                                                    : CupertinoColors.label
                                                    .resolveFrom(context),
                                                fontSize: 16,
                                                fontWeight: FontWeight.w400,
                                                height: 1.4,
                                                letterSpacing: -0.3,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.only(
                                              top: 4, left: 12, right: 12),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                _formatMessageTime(
                                                    message.createdAt),
                                                style: TextStyle(
                                                  color: CupertinoColors
                                                      .secondaryLabel
                                                      .resolveFrom(context),
                                                  fontSize: 11,
                                                  letterSpacing: -0.2,
                                                ),
                                              ),
                                              if (isOwn) ...[
                                                const SizedBox(width: 4),
                                                _buildMessageStatusIcon(
                                                    message),
                                              ],
                                              if (message.edited) ...[
                                                const SizedBox(width: 4),
                                                Text(
                                                  'ред.',
                                                  style: TextStyle(
                                                    color: CupertinoColors
                                                        .secondaryLabel
                                                        .resolveFrom(context),
                                                    fontSize: 11,
                                                    fontStyle: FontStyle.italic,
                                                    letterSpacing: -0.2,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isOwn)
                                    const SizedBox(width: 40),
                                ],
                              ),
                            );
                          },
                          childCount: _messages.length,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMessageStatusIcon(Message message) {
    if (!message.isMine) return const SizedBox.shrink();

    Color iconColor;
    IconData icon;

    switch (message.status) {
      case 'read':
        iconColor = CupertinoColors.systemGreen;
        icon = CupertinoIcons.checkmark_alt_circle_fill;
        break;
      case 'delivered':
        iconColor = CupertinoColors.systemBlue;
        icon = CupertinoIcons.checkmark_alt_circle;
        break;
      case 'sending':
        iconColor = CupertinoColors.secondaryLabel.resolveFrom(context);
        icon = CupertinoIcons.clock_fill;
        break;
      case 'error':
        iconColor = CupertinoColors.systemRed;
        icon = CupertinoIcons.exclamationmark_circle_fill;
        break;
      default: // 'sent'
        iconColor = CupertinoColors.secondaryLabel.resolveFrom(context);
        icon = CupertinoIcons.checkmark_alt;
    }

    return Icon(
      icon,
      size: 12,
      color: iconColor,
    );
  }

  Widget _buildMessageInput() {
    final isDarkMode = CupertinoTheme.brightnessOf(context) == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: CupertinoTheme
            .of(context)
            .barBackgroundColor,
        border: Border(
          top: BorderSide(
            color: CupertinoColors.separator.resolveFrom(context),
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return Transform.scale(
                  scale: 1 + _animation.value * 0.1,
                  child: child,
                );
              },
              child: CupertinoButton(
                padding: const EdgeInsets.all(8),
                minSize: 0,
                onPressed: _showAttachmentMenu,
                child: Icon(
                  CupertinoIcons.plus_circle_fill,
                  size: 26,
                  color: CupertinoTheme
                      .of(context)
                      .primaryColor,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: isDarkMode
                      ? CupertinoColors.tertiarySystemFill
                      : CupertinoColors.secondarySystemFill,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: CupertinoTextField(
                  controller: _messageController,
                  focusNode: _focusNode,
                  placeholder: 'Сообщение...',
                  placeholderStyle: TextStyle(
                    color: CupertinoColors.tertiaryLabel.resolveFrom(context),
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.3,
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: null,
                  style: TextStyle(
                    color: CupertinoColors.label.resolveFrom(context),
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 5,
                  minLines: 1,
                  onChanged: (_) => _startTyping(),
                  onSubmitted: (_) => _sendMessage(),
                  onTap: () {
                    HapticFeedback.selectionClick();
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return Transform.scale(
                  scale: 1 + _animation.value * 0.1,
                  child: child,
                );
              },
              child: CupertinoButton(
                padding: const EdgeInsets.all(8),
                minSize: 0,
                onPressed: _isSending ? null : _sendMessage,
                child: _isSending
                    ? const CupertinoActivityIndicator(radius: 12)
                    : Icon(
                  CupertinoIcons.arrow_up_circle_fill,
                  size: 26,
                  color: _messageController.text
                      .trim()
                      .isEmpty
                      ? CupertinoColors.tertiaryLabel.resolveFrom(context)
                      : CupertinoTheme
                      .of(context)
                      .primaryColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChatState() {
    final isDarkMode = CupertinoTheme.brightnessOf(context) == Brightness.dark;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    CupertinoTheme
                        .of(context)
                        .primaryColor
                        .withOpacity(0.1),
                    CupertinoColors.systemPurple.withOpacity(0.1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  CupertinoIcons.chat_bubble_2_fill,
                  size: 56,
                  color: CupertinoTheme
                      .of(context)
                      .primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              widget.chat.isGroup ? 'Новый групповой чат' : 'Новый чат',
              style: const TextStyle(
                color: CupertinoColors.label,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              widget.chat.isGroup
                  ? 'Начните общение с участниками группы'
                  : widget.chat.name.isNotEmpty
                  ? 'Начните диалог с ${widget.chat.name}'
                  : 'Начните диалог',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
                fontSize: 17,
                fontWeight: FontWeight.w400,
                letterSpacing: -0.4,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 32),
            CupertinoButton.filled(
              onPressed: () {
                _focusNode.requestFocus();
                HapticFeedback.mediumImpact();
              },
              borderRadius: BorderRadius.circular(24),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              child: const Text(
                'Написать сообщение',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoTheme
          .of(context)
          .scaffoldBackgroundColor,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Ошибка'),
      ),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemRed.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.exclamationmark_triangle_fill,
                    size: 48,
                    color: CupertinoColors.systemRed,
                  ),
                ),
                const SizedBox(height: 32),
                const Text(
                  'Не удалось открыть чат',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  _errorMessage ?? 'ID чата недействителен',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                    fontSize: 17,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.4,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 32),
                CupertinoButton.filled(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    Navigator.pop(context);
                  },
                  borderRadius: BorderRadius.circular(24),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 14),
                  child: const Text(
                    'Вернуться назад',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onMessageLongPress(Message message) {
    HapticFeedback.mediumImpact();

    showCupertinoModalPopup(
      context: context,
      builder: (context) =>
          CupertinoActionSheet(
            actions: [
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _replyingToMessage = message);
                  _focusNode.requestFocus();
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(CupertinoIcons.reply, size: 20),
                    SizedBox(width: 8),
                    Text('Ответить'),
                  ],
                ),
              ),
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context);
                  _copyToClipboard(message.content);
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(CupertinoIcons.doc_on_clipboard, size: 20),
                    SizedBox(width: 8),
                    Text('Копировать'),
                  ],
                ),
              ),
              if (message.isMine)
                CupertinoActionSheetAction(
                  onPressed: () {
                    Navigator.pop(context);
                    _showDeleteDialog(message);
                  },
                  isDestructiveAction: true,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(CupertinoIcons.trash, size: 20),
                      SizedBox(width: 8),
                      Text('Удалить'),
                ],
                  ),
            ),
            ],
            cancelButton: CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
      ),
    );
  }

  void _showAttachmentMenu() {
    HapticFeedback.mediumImpact();

    showCupertinoModalPopup(
      context: context,
      builder: (context) =>
          CupertinoActionSheet(
            title: const Text('Прикрепить'),
            actions: [
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context);
                  _showNotImplemented('Отправка фото/видео');
                },
                child: const Row(
                  children: [
                    Icon(CupertinoIcons.photo_fill, size: 20),
                    SizedBox(width: 12),
                    Text('Фото и видео'),
                  ],
                ),
              ),
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context);
                  _showNotImplemented('Отправка документов');
                },
                child: const Row(
                  children: [
                    Icon(CupertinoIcons.doc_fill, size: 20),
                    SizedBox(width: 12),
                    Text('Документ'),
                  ],
                ),
              ),
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context);
                  _showNotImplemented('Отправка местоположения');
                },
                child: const Row(
                  children: [
                    Icon(CupertinoIcons.location_fill, size: 20),
                    SizedBox(width: 12),
                    Text('Местоположение'),
                  ],
                ),
              ),
            ],
            cancelButton: CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
        ),
      ),
    );
  }

  void _showChatInfo() {
    HapticFeedback.mediumImpact();

    showCupertinoModalPopup(
      context: context,
      builder: (context) =>
          CupertinoActionSheet(
            title: Text(
              widget.chat.name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            message: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            const SizedBox(height: 8),
                _buildInfoRow('Тип:',
                    widget.chat.isGroup ? 'Группа' : widget.chat.isPrivate
                        ? 'Приватный'
                        : 'Канал'),
                if (widget.chat.description != null &&
                    widget.chat.description!.isNotEmpty)
                  _buildInfoRow('Описание:', widget.chat.description!),
                _buildInfoRow(
                    'Участников:', widget.chat.participantsCount.toString()),
                _buildInfoRow('Статус:',
                    widget.chat.isPublic ? 'Публичный' : 'Приватный'),
                if (widget.chat.category != null)
                  _buildInfoRow('Категория:', widget.chat.category!),
                _buildInfoRow('Создан:', _formatDate(widget.chat.createdAt)),
              ],
            ),
            actions: [
              if (widget.chat.userRole != 'owner' && widget.chat.isMember)
                CupertinoActionSheetAction(
                  onPressed: () {
                    Navigator.pop(context);
                    _leaveChat();
                  },
                  isDestructiveAction: true,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(CupertinoIcons.person_crop_circle_badge_minus,
                          size: 20),
                      SizedBox(width: 8),
                      Text('Покинуть чат'),
                    ],
              ),
            ),
            ],
            cancelButton: CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context),
              child: const Text('Закрыть'),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
              fontSize: 15,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: CupertinoColors.label.resolveFrom(context),
                fontSize: 15,
                fontWeight: FontWeight.w400,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(Message message) {
    HapticFeedback.heavyImpact();

    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: const Text('Удалить сообщение?'),
            content: const Text('Сообщение будет удалено только для вас.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            onPressed: () async {
              Navigator.pop(context);
              _showNotImplemented('Удаление сообщений');
            },
            isDestructiveAction: true,
            child: const Text('Удалить'),
          ),
        ],
          ),
    );
  }

  Future<void> _leaveChat() async {
    try {
      final success = await _chatService.leaveChat(widget.chat.id);
      if (success) {
        HapticFeedback.selectionClick();
        Navigator.pop(context);
        Navigator.pop(context);
        _showSuccess('Вы вышли из чата');
      } else {
        _showError('Не удалось выйти из чата');
      }
    } catch (e) {
      _showError('Ошибка: ${e.toString()}');
    }
  }

  void _showSuccess(String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ScaffoldMessenger
          .of(context)
          .mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              message,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                letterSpacing: -0.3,
              ),
            ),
            backgroundColor: CupertinoColors.systemGreen,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
        );
      }
    });
  }

  void _showError(String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ScaffoldMessenger
          .of(context)
          .mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              message,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                letterSpacing: -0.3,
              ),
            ),
            backgroundColor: CupertinoColors.systemRed,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
        );
      }
    });
  }

  void _showNotImplemented(String feature) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ScaffoldMessenger
          .of(context)
          .mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$feature временно недоступен',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                letterSpacing: -0.3,
              ),
            ),
            backgroundColor: CupertinoColors.systemBlue,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
        );
      }
    });
  }

  void _copyToClipboard(String text) {
    HapticFeedback.selectionClick();
    Clipboard.setData(ClipboardData(text: text));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ScaffoldMessenger
          .of(context)
          .mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Сообщение скопировано',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                letterSpacing: -0.3,
              ),
            ),
            backgroundColor: CupertinoColors.systemGreen,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
        );
      }
    });
  }

  void _startTyping() {
    if (!_chatIdValid) return;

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