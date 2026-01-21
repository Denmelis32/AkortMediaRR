import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../core/utils/screen_constants.dart';
import '../core/widgetes/app_bar.dart';

// ==================== ВИДЖЕТ ЗАГРУЗКИ ====================
class _LoadingScreen extends StatelessWidget {
  final String message;

  const _LoadingScreen({
    this.message = 'Загрузка...',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AkortMediaMainAppBar(
        backgroundColor: Colors.white,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CupertinoActivityIndicator(
              radius: 16,
              color: CupertinoColors.systemBlue,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                color: CupertinoColors.secondaryLabel,
                fontSize: 16,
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

class _HomeShellState extends State<HomeShell> {
  // SF Symbols иконки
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

  // Получаем текущий индекс на основе маршрута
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

  // Для определения типа макета
  FacebookLayoutType get _layoutType =>
      ScreenConstants.getLayoutType(context);

  // ==================== ГЛАВНЫЙ LAYOUT С ПОСТОЯННЫМ APPBAR ====================
  Widget _buildMainLayout(BuildContext context, Widget child) {
    return Scaffold(
      // ПОСТОЯННЫЙ APPBAR С ЛОГОТИПОМ СЛЕВА И КНОПКАМИ СПРАВА
      appBar: AkortMediaMainAppBar(
        backgroundColor: Colors.white,
        onNotificationsPressed: () {
          // TODO: Открыть уведомления
        },
        onSearchPressed: () {
          // TODO: Открыть поиск
        },
      ),
      body: _buildBodyWithNavigation(context, child),
      backgroundColor: Colors.white,
    );
  }

  // ==================== ТЕЛО С НАВИГАЦИЕЙ ====================
  Widget _buildBodyWithNavigation(BuildContext context, Widget child) {
    switch (_layoutType) {
      case FacebookLayoutType.mobile:
        return _buildMobileBody(child);
      case FacebookLayoutType.tablet:
        return _buildTabletBody(child);
      case FacebookLayoutType.desktop:
        return _buildDesktopBody(child);
    }
  }

  // ==================== MOBILE LAYOUT ====================
  Widget _buildMobileBody(Widget child) {
    return Column(
      children: [
        // Основной контент
        Expanded(
          child: Container(
            color: Colors.white,
            child: child,
          ),
        ),
        // Нижняя навигация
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
            color: CupertinoColors.systemFill,
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _buildBottomNavItems(),
          ),
        ),
      ),
    );
  }

  // ==================== TABLET LAYOUT ====================
  Widget _buildTabletBody(Widget child) {
    final navWidth = 72.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Левая компактная навигация
        Container(
          width: navWidth,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              right: BorderSide(
                color: CupertinoColors.systemFill,
                width: 0.5,
              ),
            ),
          ),
          child: _buildCompactSideNavigation(),
        ),
        // Основной контент
        Expanded(
          child: Container(
            color: Colors.white,
            child: child,
          ),
        ),
      ],
    );
  }

  // ==================== DESKTOP LAYOUT ====================
  Widget _buildDesktopBody(Widget child) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    final isLargeDesktop = screenWidth > 1600;

    return Container(
      color: Colors.white,
      constraints: BoxConstraints(
        maxWidth: isLargeDesktop ? 1920 : 1366,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Левый сайдбар с навигацией
          Container(
            width: ScreenConstants.sidebarWidth,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                right: BorderSide(
                  color: CupertinoColors.systemFill,
                  width: 0.5,
                ),
              ),
            ),
            child: _buildFullSideNavigation(),
          ),
          // Центральный контент
          Expanded(
            child: Container(
              color: Colors.white,
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== НАВИГАЦИОННЫЕ ЭЛЕМЕНТЫ ====================

  List<Widget> _buildBottomNavItems() {
    return List.generate(_tabIcons.length, (index) {
      final isSelected = _currentIndex == index;
      final primaryColor = CupertinoColors.systemBlue;

      return CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () {
          HapticFeedback.selectionClick();
          GoRouter.of(context).go(_tabRoutes[index]);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _tabIcons[index],
              color: isSelected
                  ? primaryColor
                  : CupertinoColors.secondaryLabel,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              _tabLabels[index],
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? primaryColor
                    : CupertinoColors.secondaryLabel,
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildCompactSideNavigation() {
    return Column(
      children: [
        // Логотип Akort Media
        Container(
          padding: const EdgeInsets.all(16),
          child: const Column(
            children: [
              Text(
                'Akort',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2196F3),
                ),
              ),
              Text(
                'Media',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
        // Навигация
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.zero,
            itemCount: _tabIcons.length,
            itemBuilder: (context, index) {
              final isSelected = _currentIndex == index;

              return Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: CupertinoButton(
                  padding: const EdgeInsets.all(16),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    GoRouter.of(context).go(_tabRoutes[index]);
                  },
                  color: isSelected
                      ? CupertinoColors.systemBlue.withOpacity(0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  pressedOpacity: 0.5,
                  child: Icon(
                    _tabIcons[index],
                    color: isSelected
                        ? CupertinoColors.systemBlue
                        : CupertinoColors.secondaryLabel,
                    size: 24,
                  ),
                ),
              );
            },
          ),
        ),
        // Кнопка профиля
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          child: CupertinoButton(
            padding: const EdgeInsets.all(16),
            onPressed: () {
              HapticFeedback.selectionClick();
              GoRouter.of(context).go('/profile');
            },
            child: Icon(
              CupertinoIcons.person_circle,
              color: _currentIndex == 3
                  ? CupertinoColors.systemBlue
                  : CupertinoColors.secondaryLabel,
              size: 24,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFullSideNavigation() {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Заголовок Akort Media
          Container(
            padding: const EdgeInsets.all(20),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Akort',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2196F3),
                  ),
                ),
                Text(
                  'Media',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w400,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          // Навигация
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            itemCount: _tabIcons.length,
            itemBuilder: (context, index) {
              final isSelected = _currentIndex == index;

              return Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 12),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    GoRouter.of(context).go(_tabRoutes[index]);
                  },
                  color: isSelected
                      ? CupertinoColors.systemBlue.withOpacity(0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  pressedOpacity: 0.5,
                  child: Row(
                    children: [
                      Icon(
                        _tabIcons[index],
                        color: isSelected
                            ? CupertinoColors.systemBlue
                            : CupertinoColors.secondaryLabel,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _tabLabels[index],
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                            color: isSelected
                                ? CupertinoColors.systemBlue
                                : CupertinoColors.label,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          // Разделитель
          Container(
            height: 0.5,
            color: CupertinoColors.systemFill,
          ),
          const SizedBox(height: 16),
          // Кнопка выхода
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: CupertinoButton(
              onPressed: () async {
                final authProvider = Provider.of<AuthProvider>(
                    context, listen: false);
                await authProvider.logout();
                GoRouter.of(context).go('/login');
              },
              padding: const EdgeInsets.symmetric(vertical: 12),
              color: CupertinoColors.systemRed.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.square_arrow_right,
                    color: CupertinoColors.systemRed,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Выйти',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: CupertinoColors.systemRed,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    if (authProvider.state == AuthState.loading) {
      return const _LoadingScreen();
    }

    // Основной Scaffold с постоянным AppBar
    return _buildMainLayout(context, widget.child);
  }
}