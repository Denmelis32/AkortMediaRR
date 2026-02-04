import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../core/utils/screen_constants.dart';
import '../core/widgetes/app_bar.dart';
import '../providers/news_providers/notification_provider.dart';
import 'package:my_app/core/models/feed_models/notification.dart';

// ==================== ВИДЖЕТ ЗАГРУЗКИ ====================
class _LoadingScreen extends StatelessWidget {
  final String message;

  const _LoadingScreen({
    this.message = 'Загружаем...',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: AkortMediaMainAppBar(
          backgroundColor: Colors.white,
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.blue.shade400,
                    Colors.purple.shade300,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              message,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Пожалуйста, подождите',
              style: TextStyle(
                color: Colors.grey.shade400,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== ОСНОВНОЙ ВИДЖЕТ HOME SHELL ====================
class HomeShell extends StatefulWidget {
  final Widget child;
  final Key? key;

  const HomeShell({
    this.key,
    required this.child,
  }) : super(key: key);

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final List<IconData> _tabIcons = [
    CupertinoIcons.news, // Лента
    CupertinoIcons.bubble_left_bubble_right, // Чат
    CupertinoIcons.folder, // Проекты
    CupertinoIcons.person_circle, // Профиль
  ];

  final List<String> _tabLabels = [
    'Лента',
    'Чат',
    'Проекты',
    'Профиль',
  ];

  final List<String> _tabRoutes = [
    '/',
    '/chat',
    '/projects',
    '/profile',
  ];

  static const double _maxContentWidth = 1200.0;
  static const double _tabletBreakpoint = 768.0;
  static const double _desktopBreakpoint = 1260.0;

  Timer? _notificationTimer;
  bool _isNotificationsOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startNotificationTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initNotificationProvider();
  }

  void _initNotificationProvider() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final notificationProvider = Provider.of<NotificationProvider>(
        context, listen: false);

    if (authProvider.isAuthenticated && !notificationProvider.hasAuthProvider) {
      notificationProvider.setAuthProvider(authProvider);
      _loadInitialNotifications();
    }
  }

  void _startNotificationTimer() {
    _notificationTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      if (mounted) {
        _updateUnreadCount();
      }
    });
  }

  Future<void> _loadInitialNotifications() async {
    final notificationProvider = Provider.of<NotificationProvider>(
        context, listen: false);
    if (notificationProvider.hasAuthProvider) {
      await notificationProvider.loadUnreadCount();
    }
  }

  Future<void> _updateUnreadCount() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final notificationProvider = Provider.of<NotificationProvider>(
        context, listen: false);

    if (authProvider.isAuthenticated && notificationProvider.hasAuthProvider) {
      await notificationProvider.loadUnreadCount();
    }
  }

  @override
  void dispose() {
    _notificationTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.resumed) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final notificationProvider = Provider.of<NotificationProvider>(
          context, listen: false);

      if (authProvider.isAuthenticated &&
          notificationProvider.hasAuthProvider) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            notificationProvider.loadUnreadCount();
          }
        });
      }
    }
  }

  int get _currentIndex {
    final location = GoRouterState
        .of(context)
        .uri
        .path;

    for (int i = 0; i < _tabRoutes.length; i++) {
      if (i == 0 && location == '/') {
        return i;
      }
      if (i > 0 && location.startsWith(_tabRoutes[i])) {
        return i;
      }
    }
    return 0;
  }

  FacebookLayoutType get _layoutType =>
      ScreenConstants.getLayoutType(context);

  double get _sidebarWidth {
    final type = _layoutType;
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;

    switch (type) {
      case FacebookLayoutType.mobile:
        return 0;
      case FacebookLayoutType.tablet:
        return 72.0;
      case FacebookLayoutType.desktop:
        return screenWidth > 1400 ? 240.0 : 220.0;
    }
  }

  Widget _buildMainLayout(BuildContext context, Widget child) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;

    Widget content = _buildBodyWithNavigation(context, child);

    if (_layoutType == FacebookLayoutType.desktop &&
        screenWidth > _desktopBreakpoint) {
      content = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: _maxContentWidth,
          ),
          child: content,
        ),
      );
    }

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Consumer<NotificationProvider>(
          builder: (context, notificationProvider, child) {
            return AkortMediaMainAppBar(
              backgroundColor: Colors.white,
              onNotificationsPressed: () {
                _handleNotificationsTap(context, notificationProvider);
              },
              onSearchPressed: () {},
              maxContentWidth: _maxContentWidth,
              layoutType: _layoutType.toString(),
            );
          },
        ),
      ),
      body: content,
      backgroundColor: Colors.grey.shade50,
    );
  }

  void _handleNotificationsTap(BuildContext context,
      NotificationProvider notificationProvider) {
    HapticFeedback.lightImpact();

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (!authProvider.isAuthenticated) {
      _showAuthSnackbar(context);
      return;
    }

    if (!notificationProvider.hasAuthProvider) {
      notificationProvider.setAuthProvider(authProvider);
    }

    _openNotificationsAdaptive(context, notificationProvider);
  }

  void _showAuthSnackbar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Войдите в систему для просмотра уведомлений',
                style: TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  void _openNotificationsAdaptive(BuildContext context,
      NotificationProvider notificationProvider) {
    if (_isNotificationsOpen) return;

    setState(() => _isNotificationsOpen = true);

    if (_layoutType == FacebookLayoutType.desktop) {
      _showDesktopNotifications(context);
    } else {
      _showMobileNotifications(context);
    }
  }

  void _showDesktopNotifications(BuildContext context) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    final maxHeight = MediaQuery
        .of(context)
        .size
        .height * 0.75;
    final width = screenWidth >= 1260 ? 400.0 : 340.0;

    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) =>
          DesktopNotificationsDialog(
            width: width,
            maxHeight: maxHeight,
            onClose: () => setState(() => _isNotificationsOpen = false),
          ),
    ).then((_) => setState(() => _isNotificationsOpen = false));
  }

  void _showMobileNotifications(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          MobileNotificationsSheet(
            onClose: () => setState(() => _isNotificationsOpen = false),
          ),
      enableDrag: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ).then((_) => setState(() => _isNotificationsOpen = false));
  }

  Widget _buildBodyWithNavigation(BuildContext context, Widget child) {
    final layoutType = _layoutType;

    double getHorizontalPadding() {
      switch (layoutType) {
        case FacebookLayoutType.mobile:
          return 0;
        case FacebookLayoutType.tablet:
          return 16.0;
        case FacebookLayoutType.desktop:
          final screenWidth = MediaQuery
              .of(context)
              .size
              .width;
          if (screenWidth > 1600) return 32.0;
          if (screenWidth > 1400) return 24.0;
          return 20.0;
      }
    }

    switch (layoutType) {
      case FacebookLayoutType.mobile:
        return _buildMobileBody(child);
      case FacebookLayoutType.tablet:
        return _buildTabletBody(child);
      case FacebookLayoutType.desktop:
        return _buildDesktopBody(child, getHorizontalPadding());
    }
  }

  Widget _buildMobileBody(Widget child) {
    return Column(
      children: [
        Expanded(
          child: Container(
            color: Colors.grey.shade50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: child,
            ),
          ),
        ),
        _buildBottomNavigationBar(),
      ],
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Colors.grey.shade200,
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _buildBottomNavItems(),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildBottomNavItems() {
    final primaryColor = Colors.blue.shade600;
    final unselectedColor = Colors.grey.shade600;

    return List.generate(_tabIcons.length, (index) {
      final isSelected = _currentIndex == index;

      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          GoRouter.of(context).go(_tabRoutes[index]);
        },
        child: Container(
          width: 70,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSelected ? primaryColor.withOpacity(0.1) : Colors
                      .transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _tabIcons[index],
                  color: isSelected ? primaryColor : unselectedColor,
                  size: 22,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _tabLabels[index],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? primaryColor : unselectedColor,
                ),
              ),
              if (isSelected)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: primaryColor,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildTabletBody(Widget child) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: _sidebarWidth,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              right: BorderSide(
                color: Colors.grey.shade200,
                width: 1,
              ),
            ),
          ),
          child: _buildCompactSideNavigation(),
        ),
        Expanded(
          child: Container(
            color: Colors.grey.shade50,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16.0, vertical: 12.0),
              child: child,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopBody(Widget child, double horizontalPadding) {
    return Container(
      color: Colors.grey.shade50,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: _maxContentWidth),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: _sidebarWidth,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    right: BorderSide(
                      color: Colors.grey.shade200,
                      width: 1,
                    ),
                  ),
                ),
                child: _buildFullSideNavigation(),
              ),
              Expanded(
                child: Container(
                  color: Colors.grey.shade50,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 20.0,
                    ),
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactSideNavigation() {
    return Column(
      children: [
        const SizedBox(height: 16),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.zero,
            itemCount: _tabIcons.length,
            itemBuilder: (context, index) {
              final isSelected = _currentIndex == index;
              final primaryColor = Colors.blue.shade600;

              return Container(
                margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                child: CupertinoButton(
                  padding: const EdgeInsets.all(12),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    GoRouter.of(context).go(_tabRoutes[index]);
                  },
                  color: isSelected ? primaryColor.withOpacity(0.1) : Colors
                      .transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? primaryColor.withOpacity(0.15)
                              : Colors.grey.shade100,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _tabIcons[index],
                          color: isSelected ? primaryColor : Colors.grey
                              .shade600,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _tabLabels[index],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight
                              .w500,
                          color: isSelected ? primaryColor : Colors.grey
                              .shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        _buildLogoutButton(),
      ],
    );
  }

  Widget _buildFullSideNavigation() {
    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 20),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _tabIcons.length,
            itemBuilder: (context, index) {
              final isSelected = _currentIndex == index;
              final primaryColor = Colors.blue.shade600;

              return Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    GoRouter.of(context).go(_tabRoutes[index]);
                  },
                  color: isSelected ? primaryColor.withOpacity(0.1) : Colors
                      .transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? primaryColor.withOpacity(0.15)
                              : Colors.grey.shade100,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _tabIcons[index],
                          color: isSelected ? primaryColor : Colors.grey
                              .shade600,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _tabLabels[index],
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected ? primaryColor : Colors.grey
                                .shade800,
                          ),
                        ),
                      ),
                      if (isSelected)
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            color: Colors.grey.shade200,
          ),
          const SizedBox(height: 20),
          _buildLogoutButton(),
          SizedBox(height: MediaQuery
              .of(context)
              .padding
              .bottom + 20),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: CupertinoButton(
        onPressed: () async {
          final authProvider = Provider.of<AuthProvider>(
              context, listen: false);
          await authProvider.logout();
          GoRouter.of(context).go('/login');
        },
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                shape: BoxShape.circle,
              ),
              child: Icon(
                CupertinoIcons.arrow_right_square,
                color: Colors.grey.shade700,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Выйти',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    if (authProvider.state == AuthState.loading) {
      return const _LoadingScreen();
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<NotificationProvider>.value(
          value: NotificationProvider(),
        ),
      ],
      child: Consumer<NotificationProvider>(
        builder: (context, notificationProvider, child) {
          if (authProvider.isAuthenticated &&
              !notificationProvider.hasAuthProvider) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              notificationProvider.setAuthProvider(authProvider);
              notificationProvider.loadUnreadCount();
            });
          }

          return _buildMainLayout(context, widget.child);
        },
      ),
    );
  }
}

// ==================== ДЕСКТОПНЫЕ УВЕДОМЛЕНИЯ ====================
class DesktopNotificationsDialog extends StatefulWidget {
  final double width;
  final double maxHeight;
  final VoidCallback onClose;

  const DesktopNotificationsDialog({
    Key? key,
    required this.width,
    required this.maxHeight,
    required this.onClose,
  }) : super(key: key);

  @override
  State<DesktopNotificationsDialog> createState() =>
      _DesktopNotificationsDialogState();
}

class _DesktopNotificationsDialogState
    extends State<DesktopNotificationsDialog> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () {
              widget.onClose();
              Navigator.pop(context);
            },
            child: Container(
              color: Colors.black.withOpacity(0.2),
            ),
          ),
        ),
        Positioned(
          top: 60 + MediaQuery
              .of(context)
              .padding
              .top + 12,
          right: 20,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: widget.width,
              maxHeight: widget.maxHeight,
            ),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              elevation: 8,
              shadowColor: Colors.black.withOpacity(0.1),
              child: Container(
                width: widget.width,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildHeader(context),
                    _buildNotificationList(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          Text(
            'Уведомления',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade900,
            ),
          ),
          const SizedBox(width: 8),
          Consumer<NotificationProvider>(
            builder: (context, provider, child) {
              if (provider.unreadCount > 0) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade500,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${provider.unreadCount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }
              return const SizedBox();
            },
          ),
          const Spacer(),
          Consumer<NotificationProvider>(
            builder: (context, provider, child) {
              if (provider.unreadCount > 0) {
                return Tooltip(
                  message: 'Прочитать всё',
                  child: CupertinoButton(
                    padding: const EdgeInsets.all(8),
                    borderRadius: BorderRadius.circular(8),
                    minSize: 0,
                    onPressed: () async {
                      await provider.markAllAsRead();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Все уведомления отмечены как прочитанные',
                            style: TextStyle(fontSize: 14),
                          ),
                          backgroundColor: Colors.green.shade600,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          margin: const EdgeInsets.all(16),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade100),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.done_all_rounded,
                            color: Colors.blue.shade600,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Прочитать всё',
                            style: TextStyle(
                              color: Colors.blue.shade600,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }
              return const SizedBox();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, provider, child) {
        final authProvider = context.read<AuthProvider>();

        if (!authProvider.isAuthenticated) {
          return _buildEmptyState(
            icon: Icons.login_rounded,
            title: 'Необходима авторизация',
            subtitle: 'Войдите в систему, чтобы видеть уведомления',
            color: Colors.orange.shade100,
            iconColor: Colors.orange.shade600,
          );
        }

        if (provider.isLoading && provider.notifications.isEmpty) {
          return SizedBox(
            height: 200,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.blue.shade600),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Загружаем уведомления...',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final notifications = provider.notifications;

        if (notifications.isEmpty) {
          return _buildEmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'Уведомлений нет',
            subtitle: 'Здесь появятся новые уведомления',
            color: Colors.grey.shade100,
            iconColor: Colors.grey.shade400,
          );
        }

        return Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: EdgeInsets.zero,
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return _buildNotificationItem(notification, provider, context);
            },
          ),
        );
      },
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color iconColor,
  }) {
    return SizedBox(
      height: 200,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: iconColor),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationItem(FeedNotification notification,
      NotificationProvider provider, BuildContext context) {
    final username = notification.fromUser.username;
    final avatarUrl = notification.fromUser.avatarUrl ?? '';
    final message = notification.message;
    final timeAgo = notification.timeAgo;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () async {
          if (!notification.isRead) {
            await provider.markAsRead(notification.id);
          }
          _handleNotificationTap(context, notification);
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: notification.isRead ? Colors.white : Colors.blue.shade50,
            border: Border(
              bottom: BorderSide(color: Colors.grey.shade100),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildAvatar(avatarUrl, username),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: username,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade900,
                                    fontSize: 14,
                                  ),
                                ),
                                TextSpan(
                                  text: ' $message',
                                  style: TextStyle(
                                    color: Colors.grey.shade700,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: notification.isRead
                                ? Colors.grey.shade100
                                : Colors.blue.shade500,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            timeAgo,
                            style: TextStyle(
                              fontSize: 11,
                              color: notification.isRead
                                  ? Colors.grey.shade600
                                  : Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (!notification.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(top: 4),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade500,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(String avatarUrl, String username) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            Colors.blue.shade400,
            Colors.purple.shade300,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: avatarUrl.isNotEmpty
          ? ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.network(
          avatarUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              Center(
                child: Text(
                  username.isNotEmpty ? username[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ),
        ),
      )
          : Center(
        child: Text(
          username.isNotEmpty ? username[0].toUpperCase() : '?',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  void _handleNotificationTap(BuildContext context,
      FeedNotification notification) {
    Navigator.pop(context);
    widget.onClose();

    if (notification.hasEntity && notification.entityId != null) {
      if (notification.isPostLike || notification.isComment ||
          notification.isRepost) {
        context.go('/post/${notification.entityId}');
      } else if (notification.isCommentReply || notification.isCommentLike) {
        context.go('/comments/${notification.entityId}');
      }
    } else if (notification.isFollow) {
      context.go('/profile/${notification.fromUser.id}');
    }
  }
}

// ==================== МОБИЛЬНЫЕ УВЕДОМЛЕНИЯ ====================
class MobileNotificationsSheet extends StatelessWidget {
  final VoidCallback onClose;

  const MobileNotificationsSheet({
    Key? key,
    required this.onClose,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHandle(),
          _buildHeader(context),
          _buildNotificationList(context),
        ],
      ),
    );
  }

  Widget _buildHandle() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      child: Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          Text(
            'Уведомления',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade900,
            ),
          ),
          const SizedBox(width: 8),
          Consumer<NotificationProvider>(
            builder: (context, provider, child) {
              if (provider.unreadCount > 0) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade500,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${provider.unreadCount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }
              return const SizedBox();
            },
          ),
          const Spacer(),
          Consumer<NotificationProvider>(
            builder: (context, provider, child) {
              if (provider.unreadCount > 0) {
                return CupertinoButton(
                  padding: const EdgeInsets.all(8),
                  borderRadius: BorderRadius.circular(8),
                  minSize: 0,
                  onPressed: () async {
                    await provider.markAllAsRead();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Все уведомления отмечены как прочитанные',
                          style: TextStyle(fontSize: 14),
                        ),
                        backgroundColor: Colors.green.shade600,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        margin: const EdgeInsets.all(16),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.done_all_rounded,
                          color: Colors.blue.shade600,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Всё прочитано',
                          style: TextStyle(
                            color: Colors.blue.shade600,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return const SizedBox();
            },
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, color: Colors.grey.shade600),
            onPressed: () {
              onClose();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, provider, child) {
        final authProvider = context.read<AuthProvider>();

        if (!authProvider.isAuthenticated) {
          return _buildMobileEmptyState(
            icon: Icons.login_rounded,
            title: 'Необходима авторизация',
            subtitle: 'Войдите в систему, чтобы видеть уведомления',
          );
        }

        if (provider.isLoading && provider.notifications.isEmpty) {
          return SizedBox(
            height: 200,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.blue.shade600),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Загружаем...',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final notifications = provider.notifications;

        if (notifications.isEmpty) {
          return _buildMobileEmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'Уведомлений нет',
            subtitle: 'Здесь появятся новые уведомления',
          );
        }

        return SizedBox(
          height: MediaQuery
              .of(context)
              .size
              .height * 0.7,
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 20),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return _buildMobileNotificationItem(
                  notification, provider, context);
            },
          ),
        );
      },
    );
  }

  Widget _buildMobileEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileNotificationItem(FeedNotification notification,
      NotificationProvider provider, BuildContext context) {
    final username = notification.fromUser.username;
    final avatarUrl = notification.fromUser.avatarUrl ?? '';
    final message = notification.message;
    final timeAgo = notification.timeAgo;

    return InkWell(
      onTap: () async {
        if (!notification.isRead) {
          await provider.markAsRead(notification.id);
        }
        _handleMobileNotificationTap(context, notification);
      },
      splashColor: Colors.blue.shade50,
      highlightColor: Colors.blue.shade50.withOpacity(0.5),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: notification.isRead ? Colors.white : Colors.blue.shade50
              .withOpacity(0.3),
          border: Border(
            bottom: BorderSide(color: Colors.grey.shade100),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMobileAvatar(avatarUrl, username),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: '$username ',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade900,
                                  fontSize: 15,
                                ),
                              ),
                              TextSpan(
                                text: message,
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: notification.isRead
                              ? Colors.grey.shade100
                              : Colors.blue.shade500,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          timeAgo,
                          style: TextStyle(
                            fontSize: 11,
                            color: notification.isRead
                                ? Colors.grey.shade600
                                : Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (!notification.isRead)
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.blue.shade500,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Новое',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileAvatar(String avatarUrl, String username) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            Colors.blue.shade400,
            Colors.purple.shade300,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: avatarUrl.isNotEmpty
          ? ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Image.network(
          avatarUrl,
          fit: BoxFit.cover,
        ),
      )
          : Center(
        child: Text(
          username.isNotEmpty ? username[0].toUpperCase() : '?',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
      ),
    );
  }

  void _handleMobileNotificationTap(BuildContext context,
      FeedNotification notification) {
    Navigator.pop(context);
    onClose();

    if (notification.hasEntity && notification.entityId != null) {
      if (notification.isPostLike || notification.isComment ||
          notification.isRepost) {
        context.go('/post/${notification.entityId}');
      } else if (notification.isCommentReply || notification.isCommentLike) {
        context.go('/comments/${notification.entityId}');
      }
    } else if (notification.isFollow) {
      context.go('/profile/${notification.fromUser.id}');
    }
  }
}