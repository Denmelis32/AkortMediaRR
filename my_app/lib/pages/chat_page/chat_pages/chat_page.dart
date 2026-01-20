import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/models/chat.dart';
import '../../../core/models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/chat_service.dart';
import '../chat_detail_pages/chat_detail_page.dart';

// =================================================================
// 📱 ГЛАВНЫЙ ЭКРАН ЧАТА (APPLE Cupertino СТИЛЬ)
// =================================================================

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
      // Используем Singleton экземпляр ChatService
      _chatService = ChatService();

      // Получаем текущего пользователя
      _currentUser = await AuthService.getUser();

      if (_currentUser == null) {
        throw Exception('Пользователь не авторизован. Пожалуйста, войдите снова.');
      }

      print('👤 Current user ID: ${_currentUser?.id}');
      print('👤 Current user email: ${_currentUser?.email}');

      // Загружаем чаты
      await _loadChats();

      // Подписываемся на обновления чатов
      _chatsSubscription = _chatService.chatsStream.listen((chats) {
        if (mounted) {
          setState(() {
            _chats = chats;
          });
        }
      });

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

  Future<void> _loadChats() async {
    try {
      print('📋 Loading chats for user: ${_currentUser?.id}');
      final chats = await _chatService.getChats();
      if (mounted) {
        setState(() {
          _chats = chats;
        });
      }
      print('✅ Chats loaded: ${chats.length}');
    } catch (e) {
      print('❌ Error loading chats: ${e.toString()}');
      if (mounted) {
        setState(() {
          _errorMessage = 'Ошибка загрузки чатов: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _refreshChats() async {
    await _loadChats();
  }

  Widget _buildLoadingScreen() {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CupertinoActivityIndicator(
              radius: 16,
            ),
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
                onPressed: () => _initializeChat(),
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

  // =================================================================
  // 📱 МОБИЛЬНАЯ ВЕРСИЯ
  // =================================================================

  Widget _buildMobileLayout() {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: _buildNavigationBar(),
      child: _buildMobileBody(),
    );
  }

  CupertinoNavigationBar _buildNavigationBar() {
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
          : const Text(
        'Сообщения',
        style: TextStyle(
          fontSize: 22,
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

  Widget _buildMobileBody() {
    final filteredChats = _getFilteredChats();

    if (filteredChats.isEmpty && !_isLoading) {
      return _buildEmptyChatList();
    }

    return CupertinoScrollbar(
      child: CustomScrollView(
        slivers: [
          CupertinoSliverRefreshControl(
            onRefresh: () => _refreshChats(),
          ),
          if (_isLoading && filteredChats.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: CupertinoActivityIndicator(),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  final chat = filteredChats[index];
                  return _buildChatListItem(chat);
                },
                childCount: filteredChats.length,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildChatListItem(Chat chat) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onPressed: () => _openChatDetailMobile(context, chat),
      pressedOpacity: 0.5,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Аватар чата
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: chat.isGroup ?
              CupertinoColors.systemPurple :
              CupertinoColors.systemBlue,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: chat.isGroup
                    ? [Color(0xFF5856D6), Color(0xFFAF52DE)]
                    : [CupertinoColors.systemBlue, Color(0xFF5AC8FA)],
              ),
            ),
            child: Center(
              child: Text(
                chat.name.isNotEmpty ? chat.name[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: CupertinoColors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Информация о чате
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
                    if (chat.lastMessageAt != null)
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
                  _getChatPreview(chat),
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

          // Badge для непрочитанных сообщений
          if (chat.unreadCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: CupertinoColors.systemRed,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                chat.unreadCount > 99 ? '99+' : chat.unreadCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // =================================================================
  // 🖥️ ДЕСКТОП ВЕРСИЯ
  // =================================================================

  Widget _buildDesktopLayout() {
    return Scaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      body: Column(
        children: [
          // AppBar
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: CupertinoColors.secondarySystemGroupedBackground,
              border: Border(
                bottom: BorderSide(
                  color: CupertinoColors.separator.resolveFrom(context),
                  width: 0.5,
                ),
              ),
            ),
            child: Row(
              children: [
                const Text(
                  'Сообщения',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(CupertinoIcons.pencil_outline),
                  onPressed: () => _startNewChat(context),
                ),
                IconButton(
                  icon: Icon(CupertinoIcons.search),
                  onPressed: () {
                    setState(() {
                      _isSearching = true;
                    });
                  },
                ),
              ],
            ),
          ),

          Expanded(
            child: Row(
              children: [
                // Список чатов
                Container(
                  width: 380,
                  decoration: BoxDecoration(
                    color: CupertinoColors.secondarySystemGroupedBackground,
                    border: Border(
                      right: BorderSide(
                        color: CupertinoColors.separator.resolveFrom(context),
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: _buildDesktopChatList(),
                ),

                // Детали чата
                Expanded(
                  child: _selectedChat != null
                      ? ChatDetailPage(
                    chat: _selectedChat!,
                    currentUser: _currentUser!,
                  )
                      : _buildEmptyState(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopChatList() {
    final filteredChats = _getFilteredChats();

    if (filteredChats.isEmpty && !_isLoading) {
      return _buildEmptyChatList();
    }

    return Column(
      children: [
        // Поиск (если включен)
        if (_isSearching)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: CupertinoColors.separator.resolveFrom(context),
                  width: 0.5,
                ),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(CupertinoIcons.chevron_left),
                  onPressed: () {
                    setState(() {
                      _isSearching = false;
                      _searchQuery = '';
                      _searchController.clear();
                    });
                  },
                ),
                Expanded(
                  child: CupertinoTextField(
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
                  ),
                ),
              ],
            ),
          ),

        Expanded(
          child: CupertinoScrollbar(
            child: ListView.builder(
              itemCount: filteredChats.length,
              itemBuilder: (context, index) {
                final chat = filteredChats[index];
                return _buildDesktopChatListItem(chat);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopChatListItem(Chat chat) {
    final isSelected = _selectedChat?.id == chat.id;
    final theme = Theme.of(context);

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onPressed: () => setState(() => _selectedChat = chat),
      pressedOpacity: 0.5,
      color: isSelected
          ? CupertinoColors.secondarySystemBackground
          : Colors.transparent,
      child: Row(
        children: [
          // Аватар
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: chat.isGroup
                    ? [Color(0xFF5856D6), Color(0xFFAF52DE)]
                    : [CupertinoColors.systemBlue, Color(0xFF5AC8FA)],
              ),
            ),
            child: Center(
              child: Text(
                chat.name.isNotEmpty ? chat.name[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: CupertinoColors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Информация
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
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (chat.lastMessageAt != null)
                      Text(
                        _formatTime(chat.lastMessageAt!),
                        style: TextStyle(
                          color: CupertinoColors.secondaryLabel.resolveFrom(context),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _getChatPreview(chat),
                  style: TextStyle(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Badge для непрочитанных
          if (chat.unreadCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: CupertinoColors.systemRed,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                chat.unreadCount > 99 ? '99+' : chat.unreadCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // =================================================================
  // 🎨 ВСПОМОГАТЕЛЬНЫЕ ВИДЖЕТЫ
  // =================================================================

  Widget _buildEmptyState() {
    return Container(
      color: CupertinoColors.systemGroupedBackground,
      child: Center(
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
              'Сообщения',
              style: TextStyle(
                color: CupertinoColors.label.resolveFrom(context),
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Начните общение с друзьями и коллегами',
              style: TextStyle(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
            const SizedBox(height: 32),
            CupertinoButton(
              onPressed: () => _startNewChat(context),
              color: CupertinoColors.systemBlue,
              borderRadius: BorderRadius.circular(12),
              child: const Text('Новое сообщение'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChatList() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            CupertinoIcons.chat_bubble,
            size: 80,
            color: CupertinoColors.tertiaryLabel.resolveFrom(context),
          ),
          const SizedBox(height: 16),
          Text(
            'Нет сообщений',
            style: TextStyle(
              color: CupertinoColors.label.resolveFrom(context),
              fontSize: 20,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Начните общение с друзьями и коллегами',
            style: TextStyle(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
          const SizedBox(height: 24),
          CupertinoButton(
            onPressed: () => _startNewChat(context),
            color: CupertinoColors.systemBlue,
            borderRadius: BorderRadius.circular(12),
            child: const Text('Новое сообщение'),
          ),
        ],
      ),
    );
  }

  // =================================================================
  // 🛠 ФУНКЦИОНАЛЬНЫЕ МЕТОДЫ
  // =================================================================

  void _openChatDetailMobile(BuildContext context, Chat chat) {
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (context) => ChatDetailPage(
          chat: chat,
          currentUser: _currentUser!,
        ),
      ),
    );
  }

  void _startNewChat(BuildContext context) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Новое сообщение'),
        message: const Text('Выберите тип чата'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _createGroupChat();
            },
            child: const Text('Новая группа'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _showComingSoon('Создание личных чатов');
            },
            child: const Text('Личный чат'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          isDefaultAction: true,
          child: const Text('Отмена'),
        ),
      ),
    );
  }

  void _createGroupChat() async {
    try {
      setState(() => _isLoading = true);

      final chat = await _chatService.createChat(
        type: 'group',
        name: 'Новая группа',
        description: 'Описание группы',
      );

      if (chat != null) {
        print('✅ Group chat created successfully');
        print('✅ Chat ID: ${chat.id}');
        print('✅ Chat Name: ${chat.name}');

        // Немедленно обновляем список чатов
        await _loadChats();

        if (_isMobileLayout) {
          _openChatDetailMobile(context, chat);
        } else {
          setState(() => _selectedChat = chat);
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showSuccess('Группа создана успешно');
        });
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showError('Не удалось создать группу');
        });
      }
    } catch (e) {
      print('❌ Error creating group chat: $e');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showError('Ошибка создания группы: ${e.toString()}');
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showComingSoon(String feature) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Скоро'),
        content: Text('$feature будет доступно в ближайшее время'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('ОК'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;

    try {
      showCupertinoDialog(
        context: context,
        builder: (context) => CupertinoAlertDialog(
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
    } catch (e) {
      print('❌ Error showing error dialog: $e');
    }
  }

  void _showSuccess(String message) {
    // Проверяем наличие контекста
    if (!mounted) return;

    try {
      // Используем ScaffoldMessenger для показа SnackBar
      ScaffoldMessenger.of(context).clearSnackBars(); // Очищаем предыдущие
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(20),
        ),
      );
    } catch (e) {
      print('❌ Error showing success: $e');
    }
  }

  List<Chat> _getFilteredChats() {
    List<Chat> filtered = _chats;

    // Фильтрация по поиску
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((chat) {
        final name = chat.name.toLowerCase();
        final description = chat.description?.toLowerCase() ?? '';
        return name.contains(_searchQuery.toLowerCase()) ||
            description.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Сортировка: сначала чаты с непрочитанными, потом по времени последнего сообщения
    filtered.sort((a, b) {
      if (a.unreadCount > 0 && b.unreadCount == 0) return -1;
      if (a.unreadCount == 0 && b.unreadCount > 0) return 1;
      return (b.lastMessageAt ?? b.createdAt).compareTo(a.lastMessageAt ?? a.createdAt);
    });

    return filtered;
  }

  String _getChatPreview(Chat chat) {
    if (chat.isPrivate) {
      return 'Приватный чат';
    } else if (chat.isGroup) {
      return 'Групповой чат • ${chat.participantsCount} участников';
    } else if (chat.isChannel) {
      return 'Канал • ${chat.participantsCount} подписчиков';
    }
    return 'Начните общение';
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
}