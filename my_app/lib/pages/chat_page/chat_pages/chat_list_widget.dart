import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/chat_models/chat.dart';
import '../../../core/models/user_model.dart';
import '../../../providers/chat_providers/chat_provider.dart';
import '../../../providers/auth_provider.dart';
import '../chat_detail_pages/components/chat_info_dialog.dart';
import '../chat_detail_pages/utils/private_chat_utils.dart';
import '../chat_detail_pages/wigdets/message_status_widgets.dart';
import 'public_channels_widget.dart';

class ChatListWidget extends StatefulWidget {
  final ChatProvider chatProvider;
  final AuthProvider authProvider;
  final int currentTab;
  final ValueChanged<int> onTabChanged;
  final ValueChanged<Chat> onChatSelected;
  final Future<void> Function() onRefresh;
  final VoidCallback onStartNewChat;
  final VoidCallback onUserSearch;

  static const double kDesktopBreakpoint = 768.0;
  static const Duration kAnimationDuration = Duration(milliseconds: 300);

  const ChatListWidget({
    super.key,
    required this.chatProvider,
    required this.authProvider,
    required this.currentTab,
    required this.onTabChanged,
    required this.onChatSelected,
    required this.onRefresh,
    required this.onStartNewChat,
    required this.onUserSearch,
  });

  @override
  State<ChatListWidget> createState() => _ChatListWidgetState();
}

class _ChatListWidgetState extends State<ChatListWidget>
    with TickerProviderStateMixin {
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  TabController? _tabController;

  AnimationController? _fabAnimationController;
  bool _fabVisible = true;
  double _lastScrollOffset = 0;

  final ScrollController _scrollController = ScrollController();
  final ScrollController _publicChannelsScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fabAnimationController = AnimationController(
      vsync: this,
      duration: ChatListWidget.kAnimationDuration,
    );
    _fabAnimationController!.forward();

    _scrollController.addListener(_onScroll);
    _publicChannelsScrollController.addListener(_onPublicChannelsScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController?.dispose();
    _fabAnimationController?.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _publicChannelsScrollController.removeListener(_onPublicChannelsScroll);
    _publicChannelsScrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final currentScroll = _scrollController.position.pixels;
    final scrollingDown = currentScroll > _lastScrollOffset;

    if (scrollingDown && _fabVisible && currentScroll > 100) {
      setState(() {
        _fabVisible = false;
        _fabAnimationController?.reverse();
      });
    } else if (!scrollingDown && !_fabVisible && currentScroll <= 100) {
      setState(() {
        _fabVisible = true;
        _fabAnimationController?.forward();
      });
    }

    _lastScrollOffset = currentScroll;

    final maxScroll = _scrollController.position.maxScrollExtent;
    if (currentScroll >= maxScroll - 300 &&
        !_isSearching &&
        widget.chatProvider.hasMoreChats &&
        !widget.chatProvider.chatsLoadingMore) {
      widget.chatProvider.loadMoreChats();
    }
  }

  void _onPublicChannelsScroll() {
    if (!_publicChannelsScrollController.hasClients) return;

    final currentScroll = _publicChannelsScrollController.position.pixels;
    final maxScroll = _publicChannelsScrollController.position.maxScrollExtent;

    if (currentScroll >= maxScroll - 300 && widget.currentTab == 1) {
      widget.chatProvider.refreshPublicChannels();
    }
  }

  void _performGlobalSearch(String query) {
    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    widget.chatProvider.globalSearch(query: query);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).colorScheme.surface,
            Theme.of(context).colorScheme.background,
          ],
        ),
      ),
      child: Column(
        children: [
          // Верхняя панель с заголовком и поиском
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: _isSearching
                              ? _buildSearchField()
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Чаты',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Все ваши диалоги в одном месте',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.5),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      _buildHeaderActions(),
                    ],
                  ),
                ),
                _buildTabBar(),
              ],
            ),
          ),

          // Контент с вкладками
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Theme.of(context).colorScheme.surface.withOpacity(0.5),
                    Theme.of(context).colorScheme.background,
                  ],
                ),
              ),
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Вкладка "Мои чаты"
                  Consumer<ChatProvider>(
                    builder: (context, chatProvider, child) {
                      return _buildChatsList(
                        chatProvider.chats,
                        scrollController: _scrollController,
                        hasMore: chatProvider.hasMoreChats,
                        isLoadingMore: chatProvider.chatsLoadingMore,
                      );
                    },
                  ),
                  // Вкладка "Публичные"
                  PublicChatsWidget(
                    chatProvider: widget.chatProvider,
                    onChatSelected: widget.onChatSelected,
                    onRefresh: widget.onRefresh,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(
            Icons.search_rounded,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Поиск чатов, сообщений...',
                hintStyle: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.5),
                  fontSize: 14,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 14,
              ),
              onChanged: (value) {
                if (widget.currentTab == 0) {
                  widget.chatProvider.setSearchQuery(value);
                }
              },
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.5),
                      size: 18,
                    ),
                    onPressed: () {
                      setState(() {
                        _isSearching = false;
                      });
                      _searchController.clear();
                      widget.chatProvider.clearSearch();
                    },
                  )
                : const SizedBox(width: 8),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderActions() {
    return Row(
      children: [
        // Кнопка поиска
        if (!_isSearching)
          _buildHeaderIconButton(
            icon: Icons.search_rounded,
            tooltip: 'Поиск чатов',
            onPressed: () {
              setState(() {
                _isSearching = true;
              });
            },
          ),

        // Кнопка добавления пользователя
        if (widget.currentTab == 0 && !_isSearching)
          _buildHeaderIconButton(
            icon: Icons.person_add_alt_1_rounded,
            tooltip: 'Найти пользователя',
            onPressed: widget.onUserSearch,
          ),

        // Кнопка обновления
        if (!_isSearching)
          _buildHeaderIconButton(
            icon: Icons.refresh_rounded,
            tooltip: 'Обновить',
            onPressed: () async {
              await widget.onRefresh();
            },
          ),

        // ✅ ОБНОВЛЕНО: Кнопка отметки прочитанных
        if (widget.currentTab == 0 && !_isSearching)
          _buildHeaderIconButton(
            icon: Icons.mark_chat_read_rounded,
            tooltip: 'Отметить все как прочитанные',
            onPressed: _markAllReadWithConfirmation,
          ),
      ],
    );
  }

  // ✅ НОВЫЙ МЕТОД: Подтверждение отметки всех как прочитанных
  Future<void> _markAllReadWithConfirmation() async {
    final chatProvider = widget.chatProvider;
    final unreadChats = chatProvider.chats
        .where((chat) => chat.hasUnread)
        .toList();

    if (unreadChats.isEmpty) {
      _showSuccessSnackbar('Нет непрочитанных чатов');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Отметить все как прочитанные?'),
        content: Text(
          'Вы отметите ${unreadChats.length} чатов как прочитанные.',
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
      await _markAllRead();
    }
  }

  Widget _buildHeaderIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Theme.of(
                context,
              ).colorScheme.surfaceVariant.withOpacity(0.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _markAllRead() async {
    try {
      await widget.chatProvider.markAllRead();
      _showSuccessSnackbar('Все чаты отмечены как прочитанные');
    } catch (e) {
      _showErrorSnackbar('Ошибка');
    }
  }

  Widget _buildTabBar() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withOpacity(0.1),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton(
              'Мои чаты',
              0,
              Icons.chat_bubble_outline_rounded,
            ),
          ),
          Expanded(
            child: _buildTabButton('Публичные', 1, Icons.group_outlined),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String label, int index, IconData icon) {
    final isActive = widget.currentTab == index;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _tabController!.animateTo(index);
          widget.onTabChanged(index);
          setState(() {
            _isSearching = false;
            _searchController.clear();
          });
        },
        highlightColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: isActive
                ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isActive
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: isActive
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatsList(
    List<Chat> chats, {
    required ScrollController scrollController,
    bool isPublic = false,
    bool isLoadingMore = false,
    bool hasMore = false,
  }) {
    if (chats.isEmpty && !isLoadingMore && !_isSearching) {
      return _buildEmptyChatList(isPublic: isPublic);
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: () => widget.onRefresh(),
          color: Theme.of(context).colorScheme.primary,
          backgroundColor: Theme.of(context).colorScheme.surface,
          displacement: 40,
          child: ListView.separated(
            controller: scrollController,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            separatorBuilder: (context, index) => Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: Theme.of(context).dividerColor.withOpacity(0.05),
            ),
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chat = chats[index];
              final isSelected =
                  widget.chatProvider.selectedChat?.id == chat.id;
              return _buildChatListItem(chat, isSelected, isPublic: isPublic);
            },
          ),
        ),

        // FAB для создания чата
        if (widget.currentTab == 0 && _fabVisible)
          Positioned(
            bottom: 16,
            right: 16,
            child: ScaleTransition(
              scale: _fabAnimationController!,
              child: FloatingActionButton(
                onPressed: widget.onStartNewChat,
                tooltip: 'Создать чат',
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                mini: true,
                child: const Icon(Icons.add_rounded, size: 20),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildChatListItem(
    Chat chat,
    bool isSelected, {
    bool isPublic = false,
  }) {
    final isPrivateChat = chat.type == 'private';
    final isGroup = chat.type == 'group';
    final isChannel = chat.type == 'channel';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isSelected
            ? Theme.of(context).colorScheme.primary.withOpacity(0.08)
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected
              ? Theme.of(context).colorScheme.primary.withOpacity(0.2)
              : Colors.transparent,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isSelected ? 0.04 : 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => widget.onChatSelected(chat),
          onLongPress: () => _showChatOptions(context, chat, isPublic),
          borderRadius: BorderRadius.circular(14),
          splashColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
          highlightColor: Theme.of(
            context,
          ).colorScheme.primary.withOpacity(0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                // Аватар с онлайн статусом
                Stack(
                  children: [
                    _buildChatAvatar(chat),
                    // Онлайн статус для приватных чатов
                    if (isPrivateChat && chat.isOnline)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: OnlineStatusBadge(isOnline: true, size: 10),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ✅ ОБНОВЛЕНО: Первая строка - название чата и время
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              chat.displayName,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: chat.hasUnread
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // Время последнего сообщения
                          if (chat.lastMessageAt != null && !isPublic)
                            Text(
                              _formatTime(chat.lastMessageAt!),
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withOpacity(0.4),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // ✅ ОБНОВЛЕНО: Вторая строка - последнее сообщение и счетчик
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: _buildLastMessagePreview(chat)),
                          // ✅ НОВОЕ: Счетчик непрочитанных (справа снизу)
                          if (!isPublic && chat.unreadCount > 0)
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: UnreadMessagesCounter(
                                count: chat.unreadCount,
                                size: 18,
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                textColor: Colors.white,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isPublic && !chat.isMember && chat.type != 'private')
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _buildJoinButton(chat),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLastMessagePreview(Chat chat) {
    final subtitleStyle = TextStyle(
      fontSize: 12,
      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
    );

    final currentUsername = widget.authProvider.user?.username ?? '';
    final preview = chat.safeLastMessagePreview;
    final sender = chat.safeLastMessageSender;

    // 🔥 Если нет сообщения
    if (preview == null || preview.isEmpty || preview == 'null') {
      if (chat.isPrivate) {
        final partner = chat.privateChatPartner?.displayName ?? 'пользователем';
        return Text(
          'Приватный чат с $partner',
          style: subtitleStyle,
          maxLines: 1,
        );
      } else if (chat.isGroup) {
        return Text(
          'Группа • ${chat.participantsCount} участников',
          style: subtitleStyle,
          maxLines: 1,
        );
      } else if (chat.isChannel) {
        return Text(
          'Канал • ${chat.participantsCount} подписчиков',
          style: subtitleStyle,
          maxLines: 1,
        );
      }
      return Text('Начните общение', style: subtitleStyle, maxLines: 1);
    }

    // 🔥 КАНАЛЫ: всегда только текст сообщения
    if (chat.isChannel) {
      return Text(preview, style: subtitleStyle, maxLines: 1);
    }

    // 🔥 Если нет отправителя для приватных/групп
    if (sender == null || sender.isEmpty || sender == 'null') {
      return Text(preview, style: subtitleStyle, maxLines: 1);
    }

    // 🔥 Определяем, мое ли сообщение
    final isMyMessage = sender == currentUsername;

    if (chat.isPrivate) {
      // 🔥 ПРИВАТНЫЕ: "Вы: сообщение" или просто "сообщение"
      return Text(
        isMyMessage ? 'Вы: $preview' : preview,
        style: subtitleStyle,
        maxLines: 1,
      );
    } else {
      // 🔥 ГРУППЫ: "Вы: сообщение" или "Ник: сообщение"
      return Text(
        isMyMessage ? 'Вы: $preview' : '$sender: $preview',
        style: subtitleStyle,
        maxLines: 1,
      );
    }
  }

  Widget _buildUnreadBadge(int unreadCount) {
    final badgeSize = unreadCount > 99 ? 22.0 : 18.0;
    final fontSize = unreadCount > 9 ? 9.0 : 10.0;

    return Container(
      width: badgeSize,
      height: badgeSize,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.primary.withOpacity(0.9),
          ],
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          unreadCount > 99 ? '99+' : unreadCount.toString(),
          style: TextStyle(
            fontSize: fontSize,
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildChatAvatar(Chat chat) {
    final isPrivateChat = chat.type == 'private';
    final partner = chat.privateChatPartner;

    return Stack(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.primary.withOpacity(0.2),
                Theme.of(context).colorScheme.primary.withOpacity(0.1),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipOval(
            child: _buildAvatarContent(chat, isPrivateChat, partner),
          ),
        ),
        // ✅ ОБНОВЛЕНО: Используем OnlineStatusBadge
        if (isPrivateChat && partner?.isOnline == true)
          Positioned(
            right: 0,
            bottom: 0,
            child: OnlineStatusBadge(isOnline: true, size: 10),
          ),
      ],
    );
  }

  Widget _buildAvatarContent(Chat chat, bool isPrivateChat, User? partner) {
    // Проверяем сначала displayAvatarUrl из модели Chat
    final avatarUrl = chat.displayAvatarUrl;

    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      return Image.network(
        avatarUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _buildAvatarFallback(chat, partner),
      );
    }

    // Если URL нет, используем запасной вариант
    return _buildAvatarFallback(chat, partner);
  }

  Widget _buildAvatarFallback(Chat chat, User? partner) {
    if (chat.type == 'private' && partner != null) {
      // Для приватных чатов показываем первую букву имени собеседника
      return Center(
        child: Text(
          partner.displayName.isNotEmpty
              ? partner.displayName[0].toUpperCase()
              : '?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    }

    IconData icon;
    Color color;

    switch (chat.type) {
      case 'group':
        icon = Icons.group_rounded;
        color = Theme.of(context).colorScheme.secondary;
        break;
      case 'channel':
        icon = Icons.campaign_rounded;
        color = Theme.of(context).colorScheme.tertiary;
        break;
      default:
        icon = Icons.chat_rounded;
        color = Theme.of(context).colorScheme.onSurfaceVariant;
    }

    return Center(child: Icon(icon, size: 22, color: color.withOpacity(0.7)));
  }

  Widget _buildJoinButton(Chat chat) {
    final isMember = chat.isMember;

    if (isMember) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 12,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 4),
            Text(
              chat.type == 'channel' ? 'Подписан' : 'Участник',
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _joinGroupOrChannel(chat),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.primary.withOpacity(0.9),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                chat.type == 'channel'
                    ? Icons.add_rounded
                    : Icons.login_rounded,
                size: 12,
                color: Colors.white,
              ),
              const SizedBox(width: 4),
              Text(
                chat.type == 'channel' ? 'Подписаться' : 'Вступить',
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _joinGroupOrChannel(Chat chat) async {
    try {
      final success = await widget.chatProvider.joinChat(chat.id);

      if (success) {
        widget.onChatSelected(chat);
        _showSuccessSnackbar('Вы присоединились к "${chat.name}"');
      } else {
        _showErrorSnackbar('Не удалось присоединиться');
      }
    } catch (e) {
      _showErrorSnackbar('Ошибка присоединения');
    }
  }

  Widget _buildEmptyChatList({bool isPublic = false}) {
    return RefreshIndicator(
      onRefresh: () => widget.onRefresh(),
      color: Theme.of(context).colorScheme.primary,
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.7,
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).colorScheme.surfaceVariant,
                        Theme.of(
                          context,
                        ).colorScheme.surfaceVariant.withOpacity(0.5),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      isPublic ? Icons.group_outlined : Icons.chat_outlined,
                      size: 48,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.3),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Text(
                  isPublic ? 'Нет публичных каналов' : 'Нет чатов',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.8),
                  ),
                ),
                const SizedBox(height: 8),

                // ✅ ОБНОВЛЕНО: Показываем статистику непрочитанных
                if (!isPublic)
                  FutureBuilder(
                    future: widget.chatProvider.getUnreadStats(),
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        final stats = snapshot.data!;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            'Непрочитанных сообщений: ${stats['total_unread'] ?? 0}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                        );
                      }
                      return const SizedBox();
                    },
                  ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    isPublic
                        ? 'Создайте свой канал или дождитесь появления новых'
                        : 'Начните общение с друзьями и коллегами',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.6),
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                if (isPublic) ...[
                  ElevatedButton(
                    onPressed: widget.onStartNewChat,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: const Text(
                      'Создать канал',
                      style: TextStyle(fontSize: 14),
                    ),
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildEmptyStateButton(
                        icon: Icons.add_rounded,
                        label: 'Создать чат',
                        primary: true,
                        onPressed: widget.onStartNewChat,
                      ),
                      const SizedBox(width: 12),
                      _buildEmptyStateButton(
                        icon: Icons.person_search_rounded,
                        label: 'Найти',
                        primary: false,
                        onPressed: widget.onUserSearch,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ✅ НОВЫЙ МЕТОД: Отметить конкретный чат как прочитанный
  Future<void> _markChatAsRead(Chat chat) async {
    try {
      await widget.chatProvider.markAsRead(chatId: chat.id);

      // ✅ Обновляем локальное состояние
      setState(() {
        // Обновляем счетчик непрочитанных
        final index = widget.chatProvider.chats.indexWhere(
          (c) => c.id == chat.id,
        );
        if (index != -1) {
          widget.chatProvider.chats[index] = widget.chatProvider.chats[index]
              .copyWith(unreadCount: 0);
        }
      });

      _showSuccessSnackbar('Чат "${chat.displayName}" отмечен как прочитанный');
    } catch (e) {
      _showErrorSnackbar('Ошибка: $e');
    }
  }

  Widget _buildEmptyStateButton({
    required IconData icon,
    required String label,
    required bool primary,
    required VoidCallback onPressed,
  }) {
    return Material(
      borderRadius: BorderRadius.circular(12),
      color: primary
          ? Theme.of(context).colorScheme.primary
          : Theme.of(context).colorScheme.surface,
      elevation: primary ? 2 : 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: primary
                  ? Colors.transparent
                  : Theme.of(context).colorScheme.outline.withOpacity(0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: primary
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: primary
                      ? Colors.white
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChatOptions(BuildContext context, Chat chat, bool isPublic) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.only(top: 60),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 24,
                spreadRadius: -5,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 3,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 12),

                // Информация о чате
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      _buildChatAvatar(chat),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              chat.displayName,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 3),
                            // ✅ ОБНОВЛЕНО: Используем _buildLastMessagePreview для bottom sheet
                            _buildLastMessagePreview(chat),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1, thickness: 0.5),

                // Опции
                _buildOptionTile(
                  icon: Icons.info_outline_rounded,
                  title: 'Информация о чате',
                  color: Theme.of(context).colorScheme.onSurface,
                  onTap: () {
                    Navigator.pop(context);
                    _showChatInfo(chat);
                  },
                ),

                if (!isPublic)
                  _buildOptionTile(
                    icon: Icons.mark_chat_read_rounded,
                    title: 'Отметить как прочитанное',
                    color: Theme.of(context).colorScheme.onSurface,
                    onTap: () {
                      Navigator.pop(context);
                      _markChatAsRead(chat);
                    },
                  ),

                if (chat.isMember && chat.type != 'private')
                  _buildOptionTile(
                    icon: Icons.exit_to_app_rounded,
                    title: 'Покинуть чат',
                    color: Theme.of(context).colorScheme.error,
                    onTap: () {
                      Navigator.pop(context);
                      _showLeaveChatConfirmation(chat);
                    },
                  ),

                const SizedBox(height: 10),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.7),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.withOpacity(0.2),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Закрыть'),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 15, color: color),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.5)),
            ],
          ),
        ),
      ),
    );
  }

  void _showChatInfo(Chat chat) {
    showDialog(
      context: context,
      builder: (context) => ChatInfoDialog(chat: chat),
    );
  }

  Future<void> _markAsRead(Chat chat) async {
    try {
      await widget.chatProvider.markAsRead(chatId: chat.id);
      _showSuccessSnackbar('Чат отмечен как прочитанный');
    } catch (e) {
      _showErrorSnackbar('Ошибка');
    }
  }

  Future<void> _showLeaveChatConfirmation(Chat chat) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Покинуть чат?',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        content: Text(
          'Вы уверены, что хотите покинуть чат "${chat.name}"?',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
            fontSize: 15,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Отмена',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(
              'Покинуть',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await widget.chatProvider.leaveChat(chat.id);

      if (success) {
        _showSuccessSnackbar('Вы покинули чат "${chat.name}"');
      } else {
        _showErrorSnackbar('Не удалось покинуть чат');
      }
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (time.isAfter(today)) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else if (time.isAfter(yesterday)) {
      return 'Вчера';
    } else if (time.year == now.year) {
      return '${time.day.toString().padLeft(2, '0')}.${time.month.toString().padLeft(2, '0')}';
    } else {
      return '${time.day.toString().padLeft(2, '0')}.${time.month.toString().padLeft(2, '0')}.${time.year.toString().substring(2)}';
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(12),
        elevation: 3,
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(12),
        elevation: 3,
      ),
    );
  }
}
