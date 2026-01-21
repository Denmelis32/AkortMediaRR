import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/chat.dart';
import '../../../core/models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/chat_service.dart';
import '../../../providers/chat_providers/chat_provider.dart';
import '../chat_detail_pages/chat_detail_page.dart';
import 'new_chat_screen.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late ChatService _chatService;
  User? _currentUser;
  bool _isInitialized = false;
  Chat? _selectedChat;
  bool _isMobileLayout = false;
  String _searchQuery = '';
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;
  String _errorMessage = '';
  List<Chat> _chats = [];
  List<Chat> _publicChannels = [];
  int _currentTab = 0;
  late ChatProvider _chatProvider;
  StreamSubscription<List<Chat>>? _chatsSubscription;

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isMobileLayout = MediaQuery.of(context).size.width < 768;
    _chatProvider = Provider.of<ChatProvider>(context, listen: false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _chatsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initializeChat() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      _chatService = ChatService();
      _currentUser = await AuthService.getUser();

      if (_currentUser == null) {
        throw Exception('Пользователь не авторизован');
      }

      await _chatProvider.loadChats();
      _chats = _chatProvider.chats;
      await _loadPublicChannels();

      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Ошибка инициализации: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadPublicChannels() async {
    try {
      final channels = await _chatProvider.getPublicChannels(limit: 20);
      setState(() {
        _publicChannels = channels;
      });
    } catch (e) {
      print('❌ Error loading public channels: $e');
    }
  }

  Future<void> _refreshChats() async {
    if (_currentTab == 0) {
      await _chatProvider.loadChats();
      setState(() {
        _chats = _chatProvider.chats;
      });
    } else {
      await _loadPublicChannels();
    }
  }

  Widget _buildLoadingScreen() {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CupertinoActivityIndicator(radius: 16),
            const SizedBox(height: 16),
            Text(
              'Загрузка чатов...',
              style: TextStyle(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                CupertinoIcons.exclamationmark_triangle,
                size: 64,
                color: CupertinoColors.systemRed,
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _errorMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: CupertinoColors.label.resolveFrom(context),
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              CupertinoButton(
                onPressed: _initializeChat,
                color: CupertinoColors.systemBlue,
                borderRadius: BorderRadius.circular(12),
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized || _isLoading) {
      return _buildLoadingScreen();
    }

    if (_errorMessage.isNotEmpty) {
      return _buildErrorScreen();
    }

    return _buildMainContent();
  }

  Widget _buildMainContent() {
    if (_isMobileLayout) {
      return _buildMobileLayout();
    } else {
      return _buildDesktopLayout();
    }
  }

  // ================= МОБИЛЬНАЯ ВЕРСИЯ =================
  Widget _buildMobileLayout() {
    return DefaultTabController(
      length: 2,
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGroupedBackground,
        navigationBar: _buildMobileNavigationBar(),
        child: Column(
          children: [
            Container(
              color: CupertinoColors.secondarySystemGroupedBackground,
              child: TabBar(
                onTap: (index) {
                  setState(() {
                    _currentTab = index;
                  });
                },
                labelColor: CupertinoColors.systemBlue,
                unselectedLabelColor: CupertinoColors.secondaryLabel,
                indicatorColor: CupertinoColors.systemBlue,
                tabs: const [
                  Tab(text: 'Мои чаты'),
                  Tab(text: 'Публичные'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildChatsList(_chats, isPublic: false),
                  _buildChatsList(_publicChannels, isPublic: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  CupertinoNavigationBar _buildMobileNavigationBar() {
    return CupertinoNavigationBar(
      backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
      border: const Border(bottom: BorderSide.none),
      middle: _isSearching
          ? CupertinoTextField(
        controller: _searchController,
        autofocus: true,
        placeholder: 'Поиск',
        prefix: Icon(
          CupertinoIcons.search,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
        decoration: BoxDecoration(
          color: CupertinoColors.secondarySystemBackground,
          borderRadius: BorderRadius.circular(10),
        ),
        style: TextStyle(
          color: CupertinoColors.label.resolveFrom(context),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
        suffix: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () {
            setState(() {
              _isSearching = false;
              _searchQuery = '';
              _searchController.clear();
            });
          },
          child: Icon(
            CupertinoIcons.xmark_circle_fill,
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
            size: 18,
          ),
        ),
      )
          : Text(
        _currentTab == 0 ? 'Сообщения' : 'Публичные каналы',
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      leading: _isSearching
          ? CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () {
          setState(() {
            _isSearching = false;
            _searchQuery = '';
            _searchController.clear();
          });
        },
        child: Icon(
          CupertinoIcons.chevron_left,
          color: CupertinoColors.systemBlue,
        ),
      )
          : null,
      trailing: _isSearching
          ? null
          : Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _startNewChat(context),
            child: Icon(
              CupertinoIcons.pencil_outline,
              color: CupertinoColors.systemBlue,
            ),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              setState(() {
                _isSearching = true;
              });
            },
            child: Icon(
              CupertinoIcons.search,
              color: CupertinoColors.systemBlue,
            ),
          ),
        ],
      ),
    );
  }

  // ================= ДЕСКТОП ВЕРСИЯ =================
  Widget _buildDesktopLayout() {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
        border: const Border(bottom: BorderSide.none),
        middle: Text(
          'Чаты',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => _startNewChat(context),
              child: Icon(
                CupertinoIcons.pencil_outline,
                color: CupertinoColors.systemBlue,
              ),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () {
                setState(() {
                  _isSearching = true;
                });
              },
              child: Icon(
                CupertinoIcons.search,
                color: CupertinoColors.systemBlue,
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1200),
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Сайдбар
              Container(
                width: 320,
                margin: const EdgeInsets.only(top: 16),
                decoration: BoxDecoration(
                  color: CupertinoColors.secondarySystemGroupedBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    // Табы
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: CupertinoButton(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              borderRadius: BorderRadius.circular(10),
                              color: _currentTab == 0
                                  ? CupertinoColors.systemBlue.withOpacity(0.1)
                                  : Colors.transparent,
                              onPressed: () => setState(() => _currentTab = 0),
                              child: Text(
                                'Мои чаты',
                                style: TextStyle(
                                  color: _currentTab == 0
                                      ? CupertinoColors.systemBlue
                                      : CupertinoColors.secondaryLabel,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: CupertinoButton(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              borderRadius: BorderRadius.circular(10),
                              color: _currentTab == 1
                                  ? CupertinoColors.systemBlue.withOpacity(0.1)
                                  : Colors.transparent,
                              onPressed: () => setState(() => _currentTab = 1),
                              child: Text(
                                'Публичные',
                                style: TextStyle(
                                  color: _currentTab == 1
                                      ? CupertinoColors.systemBlue
                                      : CupertinoColors.secondaryLabel,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Поиск
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: CupertinoTextField(
                        controller: _searchController,
                        placeholder: 'Поиск чатов...',
                        prefix: Icon(
                          CupertinoIcons.search,
                          color: CupertinoColors.secondaryLabel.resolveFrom(
                              context),
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: CupertinoColors.secondarySystemBackground,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
                          });
                        },
                        suffix: _searchQuery.isNotEmpty
                            ? CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                          child: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            color: CupertinoColors.secondaryLabel.resolveFrom(
                                context),
                            size: 18,
                          ),
                        )
                            : null,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Список чатов
                    Expanded(
                      child: _buildChatsList(
                        _currentTab == 0 ? _chats : _publicChannels,
                        isPublic: _currentTab == 1,
                        isDesktop: true,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 16),

              // Основная область
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(top: 16),
                  decoration: BoxDecoration(
                    color: CupertinoColors.secondarySystemGroupedBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _selectedChat != null
                      ? ChatDetailPage(
                    chat: _selectedChat!,
                    currentUser: _currentUser!,
                  )
                      : _buildEmptyState(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatsList(List<Chat> chats,
      {bool isPublic = false, bool isDesktop = false}) {
    final filteredChats = _getFilteredChats(chats);

    if (filteredChats.isEmpty && !_isLoading) {
      return _buildEmptyChatList(isPublic: isPublic, isDesktop: isDesktop);
    }

    return RefreshIndicator.adaptive(
      onRefresh: _refreshChats,
      child: Scrollbar(
        thumbVisibility: true,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            CupertinoSliverRefreshControl(
              onRefresh: () => _refreshChats(),
            ),
            if (_isLoading && filteredChats.isEmpty)
              const SliverFillRemaining(
                child: Center(child: CupertinoActivityIndicator()),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final chat = filteredChats[index];
                    return isDesktop
                        ? _buildDesktopChatListItem(chat, isPublic: isPublic)
                        : _buildMobileChatListItem(chat, isPublic: isPublic);
                  },
                  childCount: filteredChats.length,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileChatListItem(Chat chat, {bool isPublic = false}) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onPressed: () => _handleChatTap(chat, isPublic: isPublic),
      pressedOpacity: 0.5,
      child: Row(
        children: [
          _buildChatAvatar(chat),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        chat.name,
                        style: TextStyle(
                          color: CupertinoColors.label.resolveFrom(context),
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (chat.lastMessageAt != null && !isPublic)
                      Text(
                        _formatTime(chat.lastMessageAt!),
                        style: TextStyle(
                          color: CupertinoColors.secondaryLabel.resolveFrom(context),
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _getChatPreview(chat, isPublic: isPublic),
                  style: TextStyle(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (chat.unreadCount > 0 && !isPublic) _buildUnreadBadge(
              chat.unreadCount),
          if (isPublic && chat.isPublic && !chat.isMember)
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              onPressed: () => _joinPublicChannel(chat),
              color: CupertinoColors.systemBlue,
              borderRadius: BorderRadius.circular(15),
              child: const Text(
                'Войти',
                style: TextStyle(fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDesktopChatListItem(Chat chat, {bool isPublic = false}) {
    final isSelected = _selectedChat?.id == chat.id;

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onPressed: () {
        setState(() => _selectedChat = chat);
        if (isPublic && chat.isPublic && !chat.isMember) {
          _joinPublicChannel(chat);
        }
      },
      color: isSelected
          ? CupertinoColors.secondarySystemBackground
          : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: Row(
        children: [
          _buildChatAvatar(chat, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        chat.name,
                        style: TextStyle(
                          color: CupertinoColors.label.resolveFrom(context),
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (chat.lastMessageAt != null && !isPublic)
                      Text(
                        _formatTime(chat.lastMessageAt!),
                        style: TextStyle(
                          color: CupertinoColors.secondaryLabel.resolveFrom(context),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _getChatPreview(chat, isPublic: isPublic),
                  style: TextStyle(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (chat.unreadCount > 0 && !isPublic) _buildUnreadBadge(
              chat.unreadCount),
          if (isPublic && chat.isPublic && !chat.isMember)
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              onPressed: () => _joinPublicChannel(chat),
              color: CupertinoColors.systemBlue,
              borderRadius: BorderRadius.circular(12),
              child: const Text(
                'Войти',
                style: TextStyle(fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  // Метод для получения градиентных цветов
  List<Color> _getGradientColors(Chat chat) {
    if (chat.isGroup) return [const Color(0xFF5856D6), const Color(0xFFAF52DE)];
    if (chat.isChannel)
      return [const Color(0xFF34C759), const Color(0xFF32D74B)];
    return [CupertinoColors.systemBlue, const Color(0xFF5AC8FA)];
  }

  // Метод для получения цвета чата
  Color _getChatColor(Chat chat) {
    if (chat.isGroup) return CupertinoColors.systemPurple;
    if (chat.isChannel) return CupertinoColors.systemGreen;
    return CupertinoColors.systemBlue;
  }

  Widget _buildChatAvatar(Chat chat, {double size = 56}) {
    return Stack(
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _getGradientColors(chat),
            ),
          ),
          child: Center(
            child: chat.avatarUrl != null && chat.avatarUrl!.isNotEmpty
                ? ClipRRect(
              borderRadius: BorderRadius.circular(size / 2),
              child: Image.network(
                chat.avatarUrl!,
                width: size,
                height: size,
                fit: BoxFit.cover,
              ),
            )
                : Text(
              chat.name.isNotEmpty ? chat.name[0].toUpperCase() : '?',
              style: TextStyle(
                color: CupertinoColors.white,
                fontSize: size * 0.36,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: Container(
            width: size * 0.36,
            height: size * 0.36,
            decoration: BoxDecoration(
              color: CupertinoColors.systemBackground,
              shape: BoxShape.circle,
              border: Border.all(
                color: _getChatColor(chat),
                width: 2,
              ),
            ),
            child: Icon(
              _getChatTypeIcon(chat.type),
              size: size * 0.18,
              color: _getChatColor(chat),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUnreadBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: CupertinoColors.systemRed,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        count > 99 ? '99+' : count.toString(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildEmptyChatList({bool isPublic = false, bool isDesktop = false}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isPublic ? CupertinoIcons.bookmark : CupertinoIcons.chat_bubble,
              size: 64,
              color: CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
            const SizedBox(height: 16),
            Text(
              isPublic ? 'Нет публичных каналов' : 'Нет сообщений',
              style: TextStyle(
                color: CupertinoColors.label.resolveFrom(context),
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isPublic
                  ? 'Найдите интересные публичные каналы для общения'
                  : 'Начните общение с друзьями и коллегами',
              style: TextStyle(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
            const SizedBox(height: 24),
            CupertinoButton(
              onPressed: () => _startNewChat(context),
              color: CupertinoColors.systemBlue,
              borderRadius: BorderRadius.circular(12),
              child: Text(isPublic ? 'Найти каналы' : 'Новое сообщение'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            CupertinoIcons.chat_bubble,
            size: 120,
            color: CupertinoColors.tertiaryLabel.resolveFrom(context),
          ),
          const SizedBox(height: 24),
          Text(
            _currentTab == 0 ? 'Сообщения' : 'Публичные каналы',
            style: TextStyle(
              color: CupertinoColors.label.resolveFrom(context),
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _currentTab == 0
                ? 'Начните общение с друзьями и коллегами'
                : 'Найдите интересные публичные каналы',
            style: TextStyle(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
          const SizedBox(height: 32),
          CupertinoButton(
            onPressed: () => _startNewChat(context),
            color: CupertinoColors.systemBlue,
            borderRadius: BorderRadius.circular(12),
            child: Text(_currentTab == 0 ? 'Новое сообщение' : 'Найти каналы'),
          ),
        ],
      ),
    );
  }

  // ================= ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ =================
  void _handleChatTap(Chat chat, {bool isPublic = false}) {
    if (isPublic && chat.isPublic && !chat.isMember) {
      _joinPublicChannel(chat);
      return;
    }

    if (!chat.isValid) {
      _showErrorDialog('Не удалось открыть чат');
      return;
    }

    if (_isMobileLayout) {
      Navigator.of(context).push(
        CupertinoPageRoute(
          builder: (context) =>
              ChatDetailPage(
                chat: chat,
                currentUser: _currentUser!,
              ),
        ),
      );
    } else {
      setState(() => _selectedChat = chat);
    }
  }

  Future<void> _joinPublicChannel(Chat chat) async {
    try {
      setState(() => _isLoading = true);
      final success = await _chatProvider.joinChat(chat.id);

      if (success) {
        await _refreshChats();
        // Используем ScaffoldMessenger из контекста
        if (mounted && ScaffoldMessenger
            .of(context)
            .mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Вы присоединились к каналу "${chat.name}"'),
              backgroundColor: CupertinoColors.systemGreen,
              duration: const Duration(seconds: 2),
            ),
          );
        }
        _handleChatTap(chat);
      } else {
        _showError('Не удалось присоединиться к каналу');
      }
    } catch (e) {
      _showError('Ошибка: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startNewChat(BuildContext context) {
    if (_currentTab == 1) {
      setState(() => _isSearching = true);
    } else {
      Navigator.of(context).push(
        CupertinoPageRoute(
          builder: (context) =>
              NewChatScreen(
                currentUser: _currentUser!,
                onChatCreated: (newChat) {
                  _refreshChats();
                  _handleChatTap(newChat);
                },
              ),
        ),
      );
    }
  }

  List<Chat> _getFilteredChats(List<Chat> chats) {
    List<Chat> filtered = List.from(chats);

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((chat) {
        final name = chat.name.toLowerCase();
        final description = chat.description?.toLowerCase() ?? '';
        final category = chat.category?.toLowerCase() ?? '';
        return name.contains(_searchQuery.toLowerCase()) ||
            description.contains(_searchQuery.toLowerCase()) ||
            category.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    filtered.sort((a, b) {
      if (a.unreadCount > 0 && b.unreadCount == 0) return -1;
      if (a.unreadCount == 0 && b.unreadCount > 0) return 1;
      return (b.lastMessageAt ?? b.createdAt).compareTo(a.lastMessageAt ?? a.createdAt);
    });

    return filtered;
  }

  String _getChatPreview(Chat chat, {bool isPublic = false}) {
    if (isPublic) {
      if (chat.isChannel) {
        return 'Канал • ${chat.participantsCount} участников${chat.category !=
            null ? ' • ${chat.category}' : ''}';
      } else if (chat.isGroup) {
        return 'Группа • ${chat.participantsCount} участников${chat.isPublic
            ? ' • Публичная'
            : ' • Приватная'}';
      }
    } else {
      if (chat.isPrivate) {
        return 'Приватный чат';
      } else if (chat.isGroup) {
        return 'Групповой чат • ${chat.participantsCount} участников';
      } else if (chat.isChannel) {
        return 'Канал • ${chat.participantsCount} подписчиков';
      }
    }
    return 'Начните общение';
  }

  IconData _getChatTypeIcon(String type) {
    switch (type) {
      case 'private':
        return CupertinoIcons.person_fill;
      case 'group':
        return CupertinoIcons.reply;
      case 'channel':
        return CupertinoIcons.fullscreen_exit;
      default:
        return CupertinoIcons.chat_bubble_fill;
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

  void _showErrorDialog(String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: const Text('Ошибка'),
            content: Text(message),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  void _showError(String message) {
    // Используем WidgetsBinding для безопасного показа SnackBar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ScaffoldMessenger
          .of(context)
          .mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: CupertinoColors.systemRed,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(20),
          ),
        );
      }
    });
  }
}