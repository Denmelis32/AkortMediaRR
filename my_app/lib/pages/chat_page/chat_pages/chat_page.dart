import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/chat_models/chat.dart';
import '../../../core/models/user_model.dart';
import '../../../providers/chat_providers/chat_provider.dart';
import '../../../providers/auth_provider.dart';
import '../chat_detail_pages/chat_detail_page.dart' as chat_detail;
import 'new_chat_screen.dart';
import 'chat_list_widget.dart';
import 'user_search_widget.dart';

class ChatPage extends StatefulWidget {
  final String? selectedChatId;

  const ChatPage({super.key, this.selectedChatId});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late ChatProvider _chatProvider;
  late AuthProvider _authProvider;

  bool _isInitialized = false;
  int _currentTab = 0;
  bool _showChatDetail = false;
  User? _selectedUserForChat;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeChat();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chatProvider = Provider.of<ChatProvider>(context, listen: false);
    _authProvider = Provider.of<AuthProvider>(context, listen: false);
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _initializeChat() async {
    if (_isInitialized) return;

    try {
      if (_chatProvider.chatState == ChatLoadingState.idle) {
        await _chatProvider.initialize();
      }

      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      print('❌ Error initializing chat page: $e');
    }
  }

  void _selectChat(Chat chat) {
    setState(() {
      _showChatDetail = true;
    });

    _chatProvider.selectChat(chat);

    if (MediaQuery
        .of(context)
        .size
        .width < ChatListWidget.kDesktopBreakpoint) {
      context.push('/chat/${chat.id}', extra: chat);
    }
  }

  void _deselectChat() {
    setState(() {
      _showChatDetail = false;
    });
    _chatProvider.clearSelectedChat();
  }

  Future<void> _refreshChats() async {
    try {
      await _chatProvider.refreshChats();
    } catch (e) {
      print('❌ Error refreshing chats: $e');
    }
  }

  // ========== НОВЫЙ МЕТОД: СОЗДАНИЕ ПРИВАТНОГО ЧАТА ==========
  Future<void> _createPrivateChatWithUser(User user) async {
    try {
      _showLoadingDialog('Создание приватного чата...');

      // Используем новый метод из ChatProvider для создания приватного чата
      final chat = await _chatProvider.createPrivateChat(
        otherUserId: user.id,
      );

      Navigator.of(context).pop(); // Закрыть диалог загрузки

      if (chat != null) {
        print('✅ Приватный чат создан: ${chat.id} с пользователем ${user
            .displayName}');

        _showSuccessSnackbar('Чат создан с ${user.displayName}');

        // Автоматически выбираем созданный чат
        _selectChat(chat);
      } else {
        _showErrorSnackbar('Не удалось создать чат');
      }
    } catch (e, stackTrace) {
      Navigator.of(context).pop(); // Закрыть диалог загрузки
      print('❌ Ошибка создания приватного чата: $e');
      print('❌ Stack trace: $stackTrace');
      _showErrorSnackbar('Ошибка создания чата: ${e.toString()}');
    }
  }

  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          Dialog(
            backgroundColor: Colors.transparent,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme
                      .of(context)
                      .colorScheme
                      .surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme
                              .of(context)
                              .colorScheme
                              .primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      message,
                      style: TextStyle(
                        color: Theme
                            .of(context)
                            .colorScheme
                            .onSurface,
                    fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout() {
    final selectedChat = _chatProvider.selectedChat;
    if (selectedChat != null && _showChatDetail) {
      return chat_detail.ChatDetailPage(
        chatId: selectedChat.id,
        chat: selectedChat,
        currentUser: _authProvider.user!,
      );
    }

    return ChatListWidget(
      chatProvider: _chatProvider,
      authProvider: _authProvider,
      currentTab: _currentTab,
      onTabChanged: (tab) => setState(() => _currentTab = tab),
      onChatSelected: _selectChat,
      onRefresh: _refreshChats,
      onStartNewChat: () => _startNewChat(context),
      onUserSearch: () => _startUserSearch(context),
    );
  }

  Widget _buildDesktopLayout() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme
                .of(context)
                .colorScheme
                .surface
                .withOpacity(0.95),
            Theme
                .of(context)
                .colorScheme
                .surfaceVariant
                .withOpacity(0.95),
          ],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Боковая панель с чатами
          Container(
            width: 320,
            height: MediaQuery
                .of(context)
                .size
                .height,
            decoration: BoxDecoration(
              color: Theme
                  .of(context)
                  .colorScheme
                  .surface,
              border: Border(
                right: BorderSide(
                  color: Theme
                      .of(context)
                      .dividerColor
                      .withOpacity(0.1),
                  width: 1,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 12,
                  spreadRadius: 1,
                  offset: const Offset(1, 0),
                ),
              ],
            ),
            child: ClipRRect(
              child: ChatListWidget(
                chatProvider: _chatProvider,
                authProvider: _authProvider,
                currentTab: _currentTab,
                onTabChanged: (tab) => setState(() => _currentTab = tab),
                onChatSelected: _selectChat,
                onRefresh: _refreshChats,
                onStartNewChat: () => _startNewChat(context),
                onUserSearch: () => _startUserSearch(context),
              ),
            ),
          ),

          // Область деталей чата
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Theme
                        .of(context)
                        .colorScheme
                        .surface
                        .withOpacity(0.97),
                    Theme
                        .of(context)
                        .colorScheme
                        .background
                        .withOpacity(0.97),
                  ],
                ),
              ),
              child: _chatProvider.selectedChat != null && _showChatDetail
                  ? Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                  ),
                  color: Theme
                      .of(context)
                      .colorScheme
                      .surface,
                ),
                child: chat_detail.ChatDetailPage(
                  chatId: _chatProvider.selectedChat!.id,
                  chat: _chatProvider.selectedChat!,
                  currentUser: _authProvider.user!,
                ),
              )
                  : _buildEmptyChatDetail(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyChatDetail() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme
                .of(context)
                .colorScheme
                .surface
                .withOpacity(0.3),
            Theme
                .of(context)
                .colorScheme
                .surfaceVariant
                .withOpacity(0.3),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Декор
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme
                        .of(context)
                        .colorScheme
                        .primary
                        .withOpacity(0.1),
                    Theme
                        .of(context)
                        .colorScheme
                        .secondary
                        .withOpacity(0.05),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme
                            .of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.15),
                        Theme
                            .of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.05),
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Theme
                            .of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.1),
                        blurRadius: 12,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 48,
                    color: Theme
                        .of(context)
                        .colorScheme
                        .primary
                        .withOpacity(0.7),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Заголовок
            Text(
              'Начните общение',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Theme
                    .of(context)
                    .colorScheme
                    .onSurface,
                height: 1.2,
              ),
            ),

            const SizedBox(height: 12),

            // Описание
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 60),
              child: Text(
                'Выберите существующий диалог или создайте новый для начала общения',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Theme
                      .of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.6),
                  height: 1.5,
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Кнопки действий
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Кнопка создания чата
                _buildActionButton(
                  icon: Icons.add_rounded,
                  label: 'Новый чат',
                  onPressed: () => _startNewChat(context),
                  primary: true,
                ),

                const SizedBox(width: 12),

                // Кнопка поиска пользователей
                _buildActionButton(
                  icon: Icons.person_search_rounded,
                  label: 'Найти пользователя',
                  onPressed: () => _startUserSearch(context),
                  primary: false,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Подсказка
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Theme
                    .of(context)
                    .colorScheme
                    .surfaceVariant
                    .withOpacity(0.3),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Theme
                      .of(context)
                      .colorScheme
                      .outline
                      .withOpacity(0.1),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: Theme
                        .of(context)
                        .colorScheme
                        .primary
                        .withOpacity(0.6),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Для приватного общения найдите пользователя по имени',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme
                            .of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required bool primary,
  }) {
    return Material(
      borderRadius: BorderRadius.circular(14),
      color: primary
          ? Theme
          .of(context)
          .colorScheme
          .primary
          : Theme
          .of(context)
          .colorScheme
          .surface,
      elevation: primary ? 2 : 0,
      shadowColor: primary
          ? Theme
          .of(context)
          .colorScheme
          .primary
          .withOpacity(0.2)
          : Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: primary
                  ? Colors.transparent
                  : Theme
                  .of(context)
                  .colorScheme
                  .outline
                  .withOpacity(0.2),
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
                    : Theme
                    .of(context)
                    .colorScheme
                    .onSurface,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: primary
                      ? Colors.white
                      : Theme
                      .of(context)
                      .colorScheme
                      .onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_chatProvider.chatState == ChatLoadingState.loading &&
        !_isInitialized) {
      return _buildLoadingScreen();
    }

    final isDesktop = MediaQuery
        .of(context)
        .size
        .width >= ChatListWidget.kDesktopBreakpoint;

    return Scaffold(
      backgroundColor: Theme
          .of(context)
          .colorScheme
          .background,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: isDesktop ? _buildDesktopLayout() : _buildMobileLayout(),
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: Theme
          .of(context)
          .colorScheme
          .background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Анимированный логотип
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme
                        .of(context)
                        .colorScheme
                        .primary
                        .withOpacity(0.1),
                    Theme
                        .of(context)
                        .colorScheme
                        .primary
                        .withOpacity(0.05),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Stack(
                children: [
                  Center(
                    child: Icon(
                      Icons.chat_rounded,
                      size: 30,
                      color: Theme
                          .of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.5),
                    ),
                  ),
                  Center(
                    child: SizedBox(
                      width: 45,
                      height: 45,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme
                              .of(context)
                              .colorScheme
                              .primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Текст загрузки
            Column(
              children: [
                Text(
                  'Загружаем ваши диалоги',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Theme
                        .of(context)
                        .colorScheme
                        .onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Подготовка к общению',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme
                        .of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.5),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Индикатор прогресса
            SizedBox(
              width: 160,
              child: LinearProgressIndicator(
                backgroundColor: Theme
                    .of(context)
                    .colorScheme
                    .surfaceVariant,
                color: Theme
                    .of(context)
                    .colorScheme
                    .primary,
                minHeight: 3,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startNewChat(BuildContext context) {
    if (_authProvider.user == null || _authProvider.user!.id.isEmpty) {
      _showErrorSnackbar('Войдите в систему, чтобы создать чат');
      return;
    }

    _navigateToNewChatScreen(context);
  }

  void _navigateToNewChatScreen(BuildContext context) {
    final isDesktop = MediaQuery
        .of(context)
        .size
        .width >= ChatListWidget.kDesktopBreakpoint;

    if (isDesktop) {
      showDialog(
        context: context,
        builder: (context) =>
            Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(40),
              child: Material(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  constraints: const BoxConstraints(
                      maxWidth: 500, maxHeight: 600),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Theme
                            .of(context)
                            .colorScheme
                            .surface,
                        Theme
                            .of(context)
                            .colorScheme
                            .background,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 30,
                        spreadRadius: -8,
                        offset: const Offset(0, 15),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: NewChatScreen(
                      onChatCreated: () {
                        _showSuccessSnackbar('Чат создан');
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                ),
              ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              NewChatScreen(
                onChatCreated: () {
                  _showSuccessSnackbar('Чат создан');
                },
              ),
        ),
      );
    }
  }

  void _startUserSearch(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            UserSearchWidget(
              chatProvider: _chatProvider,
              onChatCreated: _createPrivateChatWithUser, // ОБНОВЛЕНО: Используем новый метод
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Theme
            .of(context)
            .colorScheme
            .error,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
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
            Icon(
              Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Theme
            .of(context)
            .colorScheme
            .primary,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.all(12),
        elevation: 3,
      ),
    );
  }
}