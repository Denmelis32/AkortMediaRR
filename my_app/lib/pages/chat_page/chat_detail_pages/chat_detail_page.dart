import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:my_app/pages/chat_page/chat_detail_pages/wigdets/chat_detail_appbar.dart';
import 'package:my_app/pages/chat_page/chat_detail_pages/wigdets/chat_detail_dialogs.dart';
import 'package:my_app/pages/chat_page/chat_detail_pages/wigdets/chat_detail_input.dart';
import 'package:my_app/pages/chat_page/chat_detail_pages/wigdets/chat_detail_messages.dart';
import 'package:provider/provider.dart';

import '../../../core/models/chat_models/chat.dart';
import '../../../core/models/chat_models/message.dart';
import '../../../core/models/user_model.dart';
import '../../../providers/chat_providers/chat_provider.dart';
import 'components/cross_post_dialog.dart';
import 'components/participants_panel.dart';
import 'utils/constants.dart';
import 'utils/chat_utils.dart';
import 'utils/private_chat_utils.dart'; // НОВЫЙ ИМПОРТ

class ChatDetailPage extends StatefulWidget {
  final String chatId;
  final Chat chat;
  final User currentUser;

  const ChatDetailPage({
    super.key,
    required this.chatId,
    required this.chat,
    required this.currentUser,
  });

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  // Контроллеры
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _crossPostController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final FocusNode _crossPostFocusNode = FocusNode();

  // UI состояния
  bool _isSending = false;
  bool _showParticipants = false;
  bool _showCrossPostDialog = false;
  bool _showSearchBar = false;
  bool _searchingMessages = false;
  Message? _replyingToMessage;
  Message? _crossPostingMessage;
  List<Message> _searchMessageResults = [];
  String? _searchQuery;
  User? _conversationPartner; // НОВОЕ: Собеседник для приватного чата

  // Провайдеры и анимации
  late ChatProvider _chatProvider;
  AnimationController? _replyPreviewController;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _replyPreviewController = AnimationController(
      vsync: this,
      duration: ChatDetailConstants.animationDuration,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        print('🔍 ChatDetailPage: Инициализация для чата ${widget.chat.id}');
        _scrollController.addListener(_onScroll);

        // ДЛЯ ПРИВАТНЫХ ЧАТОВ: Получаем информацию о собеседнике
        if (widget.chat.type == 'private') {
          _loadConversationPartner();
        }

        // Загружаем участников при открытии страницы
        _loadParticipants();

        // Загружаем сообщения
        _loadInitialMessages();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chatProvider = Provider.of<ChatProvider>(context, listen: false);
  }

  @override
  void dispose() {
    _replyPreviewController?.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _focusNode.dispose();
    _crossPostFocusNode.dispose();
    _messageController.dispose();
    _crossPostController.dispose();
    super.dispose();
  }

  // ========== НОВЫЕ МЕТОДЫ ДЛЯ ПРИВАТНЫХ ЧАТОВ ==========

  Future<void> _loadConversationPartner() async {
    try {
      print(
        '👤 ChatDetailPage: Загрузка собеседника для приватного чата ${widget.chat.id}',
      )final partner = await _chatProvider.getConversationPartner(
        chatId: widget.chat.id,
      );

      if (partner != null && mounted) {
        setState(() {
          _conversationPartner = partner;
        });
        print('✅ Собеседник загружен: ${partner.displayName}');
      }
    } catch (e) {
      print('❌ Ошибка загрузки собеседника: $e');
    }
  }

  Future<void> _loadInitialMessages() async {
    try {
      await _chatProvider.loadMessages(
        chatId: widget.chat.id,
        refresh: true,
      );
    } catch (e) {
      print('❌ Ошибка загрузки сообщений: $e');
    }
  }

  // ========== ОСНОВНЫЕ ДЕЙСТВИЯ ==========
  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);

    try {
      // ДЛЯ ПРИВАТНЫХ ЧАТОВ: Отправляем статус "печатает"
      if (widget.chat.type == 'private') {
        _chatProvider.startTypingTimer(widget.chat.id);
      }

      final message = await _chatProvider.sendMessage(
        chatId: widget.chat.id,
        content: text,
        messageType: 'text',
        replyTo: _replyingToMessage?.id,
      );

      if (message != null) {
        _messageController.clear();
        _cancelReply();
        _scrollToBottom();
      }
    } catch (e) {
      _showErrorSnackbar('Ошибка отправки сообщения');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _cancelReply() {
    if (_replyingToMessage != null) {
      _replyPreviewController?.reverse().then((_) {
        if (mounted) setState(() => _replyingToMessage = null);
      });
    }
  }

  Future<void> _checkCrossPostEligibility(Message message) async {
    try {
      if (widget.chat.type == 'channel') {
        _showCrossPostDialogForMessage(message);
      } else {
        _showErrorSnackbar('Только сообщения из каналов можно публиковать');
      }
    } catch (e) {
      _showErrorSnackbar('Ошибка: $e');
    }
  }

  Future<void> _performCrossPost() async {
    if (_crossPostingMessage == null) return;

    final title = _crossPostController.text.trim();
    if (title.isEmpty) {
      _showErrorSnackbar('Введите заголовок для публикации');
      return;
    }

    try {
      final result = await _chatProvider.crossPostToFeed(
        chatId: widget.chat.id,
        messageId: _crossPostingMessage!.id,
        title: title,
        visibility: 'public',
      );

      if (result.isNotEmpty) {
        _showSuccessSnackbar('Сообщение опубликовано в ленте');
        _closeCrossPostDialog();
      } else {
        _showErrorSnackbar('Не удалось опубликовать сообщение');
      }
    } catch (e) {
      _showErrorSnackbar('Ошибка публикации: $e');
    }
  }

  // ========== МЕТОДЫ ДЛЯ УЧАСТНИКОВ ==========
  Future<void> _loadParticipants() async {
    print('🔍 ChatDetailPage: Загружаем участников для чата ${widget.chat.id}');
    try {
      await _chatProvider.loadParticipants(chatId: widget.chat.id);
      print('✅ ChatDetailPage: Участники загружены');
    } catch (e) {
      print('❌ Ошибка загрузки участников: $e');
    }
  }

  Future<void> _loadMoreParticipants() async {
    if (!_chatProvider.hasMoreParticipantsForSelectedChat ||
        _chatProvider.isLoadingMoreParticipantsForSelectedChat) {
      return;
    }

    try {
      await _chatProvider.loadParticipants(
        chatId: widget.chat.id,
        loadMore: true,
      );
    } catch (e) {
      _showErrorSnackbar('Ошибка загрузки участников: $e');
    }
  }

  // ========== UI МЕТОДЫ ==========
  void _showCrossPostDialogForMessage(Message message) {
    _crossPostingMessage = message;
    _crossPostController.text = message.content;

    setState(() {
      _showCrossPostDialog = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _crossPostFocusNode.requestFocus();
    });
  }

  void _closeCrossPostDialog() {
    setState(() {
      _showCrossPostDialog = false;
      _crossPostingMessage = null;
      _crossPostController.clear();
    });
    _crossPostFocusNode.unfocus();
  }

  void _toggleSearchBar() {
    setState(() {
      _showSearchBar = !_showSearchBar;
      if (!_showSearchBar) {
        _clearSearch();
      }
    });
  }

  void _clearSearch() {
    setState(() {
      _searchingMessages = false;
      _searchMessageResults.clear();
      _searchQuery = '';
    });
    _focusNode.unfocus();
  }

  Future<void> _searchMessages(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchingMessages = false;
        _searchMessageResults.clear();
        _searchQuery = '';
      });
      return;
    }

    setState(() {
      _searchingMessages = true;
      _searchQuery = query;
    });

    try {
      final results = await _chatProvider.searchMessagesInChat(
        chatId: widget.chat.id,
        searchTerm: query,
      );

      if (mounted) {
        setState(() {
          _searchMessageResults = results;
          _searchingMessages = false;
        });
      }
    } catch (e) {
      _showErrorSnackbar('Ошибка поиска: $e');
      if (mounted) {
        setState(() => _searchingMessages = false);
      }
    }
  }

  void _jumpToMessage(Message message) {
    final messages = _chatProvider.selectedChatMessages ?? [];
    final index = messages.indexWhere((m) => m.id == message.id);

    if (index != -1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          final scrollPosition = index * 100.0;
          _scrollController.animateTo(
            scrollPosition,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        }
      });

      _clearSearch();
    }
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        if (animated) {
          _scrollController.animateTo(
            0,
            duration: ChatDetailConstants.scrollDuration,
            curve: Curves.easeInOut,
          );
        } else {
          _scrollController.jumpTo(0);
        }
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final currentOffset = _scrollController.offset;

    // Логика показа кнопки скролла вниз может быть добавлена здесь
  }

  // ========== ВИДЖЕТЫ ==========
  @override
  Widget build(BuildContext context) {
    super.build(context);

    // ДЛЯ ПРИВАТНЫХ ЧАТОВ: Получаем имя собеседника
    final chatName = widget.chat.type == 'private'
        ? (_conversationPartner?.displayName ?? widget.chat.name)
        : widget.chat.name;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: Theme
              .of(context)
              .colorScheme
              .background,
          appBar: ChatDetailAppBar.build(
            context: context,
            chat: widget.chat,
            chatProvider: _chatProvider,
            showSearchBar: _showSearchBar,
            searchQuery: _searchQuery,
            searchingMessages: _searchingMessages,
            onSearchChanged: _searchMessages,
            onSearchToggled: _toggleSearchBar,
            onSearchCleared: _clearSearch,
            onBackPressed: () => context.pop(),
            conversationPartner: _conversationPartner, // НОВЫЙ ПАРАМЕТР
          ),
          body: _buildBody(),
        ),
        if (_showCrossPostDialog)
          CrossPostDialog(
            message: _crossPostingMessage!,
            controller: _crossPostController,
            focusNode: _crossPostFocusNode,
            onCancel: _closeCrossPostDialog,
            onSubmit: _performCrossPost,
          ),
        if (_showParticipants)
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: ParticipantsPanel(
              chat: widget.chat,
              currentUser: widget.currentUser,
              chatProvider: _chatProvider,
              onClose: () => setState(() => _showParticipants = false),
            ),
          ),
      ],
    );
  }

  Widget _buildBody() {
    return SafeArea(
      top: false,
      child: Column(
        children: [
          if (_showSearchBar)
            _buildSearchBar(),
          Expanded(
            child: ChatDetailMessages.buildContent(
              context: context,
              chatProvider: _chatProvider,
              scrollController: _scrollController,
              chat: widget.chat,
              currentUser: widget.currentUser,
              onCrossPost: _checkCrossPostEligibility,
              onEdit: _editMessage,
              onDelete: _deleteMessage,
              onReply: (message) {
                setState(() => _replyingToMessage = message);
                _replyPreviewController?.forward();
              },
              searchingMessages: _searchingMessages,
              searchMessageResults: _searchMessageResults,
              jumpToMessage: _jumpToMessage,
              focusNode: _focusNode,
            ),
          ),
          if (_replyingToMessage != null)
            SizeTransition(
              sizeFactor: _replyPreviewController!,
              axisAlignment: -1.0,
              child: ChatDetailInput.buildReplyPreview(
                context: context,
                message: _replyingToMessage!,
                onCancel: _cancelReply,
              ),
            ),
          ChatDetailInput.build(
            context: context,
            controller: _messageController,
            focusNode: _focusNode,
            isSending: _isSending,
            chat: widget.chat,
            currentUser: widget.currentUser,
            replyingToMessage: _replyingToMessage,
            onSend: _sendMessage,
            onCancelReply: _cancelReply,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(

        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outline.withOpacity(0.1),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Row(
          children: [
            const SizedBox(width: 20),
            Icon(
              Icons.search_rounded,
              size: 22,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                focusNode: _focusNode,
                decoration: InputDecoration(
                  hintText: 'Поиск сообщений...',
                  hintStyle: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 16,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                style: TextStyle(
                  fontSize: 16,
                  color: theme.colorScheme.onSurface,
                ),
                onChanged: _searchMessages,
                autofocus: true,
              ),
            ),
            if (_searchingMessages)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ========== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ==========
  Future<void> _editMessage(Message message) async {
    await ChatDetailDialogs.showEditMessageDialog(
      context: context,
      message: message,
      chatProvider: _chatProvider,
      showSuccessSnackbar: _showSuccessSnackbar,
      showErrorSnackbar: _showErrorSnackbar,
    );
  }

  Future<void> _deleteMessage(Message message) async {
    await ChatDetailDialogs.showDeleteMessageDialog(
      context: context,
      message: message,
      chatId: widget.chat.id,
      chatProvider: _chatProvider,
      showSuccessSnackbar: _showSuccessSnackbar,
      showErrorSnackbar: _showErrorSnackbar,
    );
  }

  void _toggleParticipants() {
    setState(() => _showParticipants = !_showParticipants);
  }

  // ========== УВЕДОМЛЕНИЯ ==========
  void _showSuccessSnackbar(String message) {
    ChatUtils.showSuccessSnackbar(context, message);
  }

  void _showErrorSnackbar(String message) {
    ChatUtils.showErrorSnackbar(context, message);
  }
}