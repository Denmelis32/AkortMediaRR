// lib/pages/home_page/home_shell.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

// ==================== ВИДЖЕТ ЗАГРУЗКИ ====================
class _LoadingScreen extends StatelessWidget {
  final String message;

  const _LoadingScreen({
    this.message = 'Загрузка...',
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground,
      child: Center(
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

// ==================== КАРТОЧКА НАВИГАЦИИ ====================
class _NavigationCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String route;
  final bool isSelected;
  final VoidCallback onTap;
  final Color accentColor;

  const _NavigationCard({
    required this.icon,
    required this.label,
    required this.route,
    required this.isSelected,
    required this.onTap,
    this.accentColor = CupertinoColors.systemBlue,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: isSelected
                ? accentColor.withOpacity(0.1)
                : CupertinoColors.secondarySystemBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? accentColor.withOpacity(0.3)
                  : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: isSelected
                ? [
              BoxShadow(
                color: accentColor.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ]
                : [
              BoxShadow(
                color: CupertinoColors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? accentColor
                      : CupertinoColors.tertiarySystemBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: isSelected
                      ? CupertinoColors.white
                      : CupertinoColors.secondaryLabel,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: isSelected ? accentColor : CupertinoColors.label,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getDescription(label),
                      style: TextStyle(
                        color: isSelected
                            ? accentColor.withOpacity(0.8)
                            : CupertinoColors.secondaryLabel,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  CupertinoIcons.checkmark_circle_fill,
                  color: accentColor,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _getDescription(String label) {
    switch (label) {
      case 'Лента':
        return 'Новости и обновления';
      case 'Чат':
        return 'Общение с командой';
      case 'Проекты':
        return 'Ваши рабочие проекты';
      case 'Профиль':
        return 'Настройки и аккаунт';
      default:
        return '';
    }
  }
}

// ==================== БОКОВАЯ ПАНЕЛЬ С КАРТОЧКАМИ ====================
class _CardNavigationSidebar extends StatelessWidget {
  final List<IconData> icons;
  final List<String> labels;
  final List<String> routes;
  final String currentRoute;
  final VoidCallback onLogout;
  final String appTitle;

  const _CardNavigationSidebar({
    required this.icons,
    required this.labels,
    required this.routes,
    required this.currentRoute,
    required this.onLogout,
    this.appTitle = 'AkortMedia',
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = CupertinoColors.systemBlue;

    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground,
        border: Border(
          right: BorderSide(
            color: CupertinoColors.separator,
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Заголовок в карточке
            _buildHeaderCard(primaryColor),
            const SizedBox(height: 8),
            // Навигационные карточки
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 12),
                itemCount: labels.length,
                itemBuilder: (context, index) {
                  final isSelected = currentRoute == routes[index];
                  return _NavigationCard(
                    icon: icons[index],
                    label: labels[index],
                    route: routes[index],
                    isSelected: isSelected,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      context.go(routes[index]);
                    },
                    accentColor: primaryColor,
                  );
                },
              ),
            ),
            // Кнопка выхода
            _buildLogoutButton(context),
            const SizedBox(height: 8),
            // Статус карточка
            _buildStatusCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(Color primaryColor) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primaryColor.withOpacity(0.8),
            CupertinoColors.systemIndigo.withOpacity(0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: CupertinoColors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              CupertinoIcons.news_solid,
              color: CupertinoColors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appTitle,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: CupertinoColors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Рабочее пространство',
                  style: TextStyle(
                    color: CupertinoColors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: CupertinoButton(
        onPressed: () async {
          HapticFeedback.mediumImpact();

          // Вызываем логаут
          onLogout();

          // Переходим на страницу логина
          context.go('/login');
        },
        borderRadius: BorderRadius.circular(12),
        color: CupertinoColors.systemRed.withOpacity(0.1),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.square_arrow_right,
              color: CupertinoColors.systemRed,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              'Выйти',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.systemRed,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: CupertinoColors.systemFill,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: CupertinoColors.systemGreen,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'В сети',
            style: TextStyle(
              color: CupertinoColors.label,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== МОБИЛЬНЫЙ НИЖНИЙ БАР ====================
class _MobileNavigation extends StatelessWidget {
  final List<IconData> icons;
  final List<String> labels;
  final List<String> routes;
  final String currentRoute;

  const _MobileNavigation({
    required this.icons,
    required this.labels,
    required this.routes,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: CupertinoColors.systemBackground,
          border: const Border(
            top: BorderSide(
              color: CupertinoColors.separator,
              width: 0.5,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(
            icons.length,
                (index) => _buildNavItem(
              context: context,
              index: index,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required int index,
  }) {
    final isSelected = currentRoute == routes[index];
    final primaryColor = CupertinoColors.systemBlue;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: () {
        HapticFeedback.selectionClick();
        context.go(routes[index]);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icons[index],
            color: isSelected ? primaryColor : CupertinoColors.secondaryLabel,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            labels[index],
            style: TextStyle(
              color: isSelected ? primaryColor : CupertinoColors.secondaryLabel,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== КАРТОЧКА ДЛЯ КОНТЕЙНЕРОВ ====================
class _CardContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;

  const _CardContainer({
    required this.child,
    this.margin = const EdgeInsets.all(16),
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: CupertinoColors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: CupertinoColors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: padding,
          child: child,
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
    final location = GoRouterState.of(context).uri.path;

    // Проверяем все маршруты
    for (int i = 0; i < _tabRoutes.length; i++) {
      // Для корневого маршрута проверяем точное совпадение
      if (i == 0 && location == '/') {
        return i;
      }
      // Для остальных проверяем начало маршрута
      if (i > 0 && location.startsWith(_tabRoutes[i])) {
        return i;
      }
    }
    return 0;
  }

  String get _currentRoute => GoRouterState.of(context).uri.path;

  // Для iPad используем MasterDetail navigation
  bool _isTablet = false;
  bool _isDesktop = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    _isTablet = screenWidth >= 768 && screenHeight >= 1024;
    _isDesktop = screenWidth > 1024;
  }

  // Логаут с очисткой данных
  Future<void> _handleLogout() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // Вызываем logout провайдера (он сам очищает токены)
    await authProvider.logout();
  }

  // Для Desktop - обе части в карточках
  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // Боковая панель в карточке
        _CardContainer(
          margin: const EdgeInsets.all(16),
          child: _CardNavigationSidebar(
            icons: _tabIcons,
            labels: _tabLabels,
            routes: _tabRoutes,
            currentRoute: _currentRoute,
            onLogout: _handleLogout,
          ),
        ),

        // Основной контент в карточке
        Expanded(
          child: _CardContainer(
            margin: const EdgeInsets.all(16),
            child: widget.child,
          ),
        ),
      ],
    );
  }

  // Для Tablet - обе части в карточках
  Widget _buildTabletLayout() {
    return Row(
      children: [
        // Левая панель в карточке
        _CardContainer(
          margin: const EdgeInsets.all(16),
          child: _CardNavigationSidebar(
            icons: _tabIcons,
            labels: _tabLabels,
            routes: _tabRoutes,
            currentRoute: _currentRoute,
            onLogout: _handleLogout,
          ),
        ),

        // Основной контент в карточке
        Expanded(
          child: _CardContainer(
            margin: const EdgeInsets.all(16),
            child: widget.child,
          ),
        ),
      ],
    );
  }

  // Для Mobile - чистый вид без оберток
  Widget _buildMobileLayout() {
    return Scaffold(
      backgroundColor: CupertinoColors.systemBackground,
      body: widget.child,
      bottomNavigationBar: _MobileNavigation(
        icons: _tabIcons,
        labels: _tabLabels,
        routes: _tabRoutes,
        currentRoute: _currentRoute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Если загрузка - показываем индикатор
    final authProvider = Provider.of<AuthProvider>(context);
    if (authProvider.state == AuthState.loading) {
      return const _LoadingScreen();
    }

    // Выбираем layout в зависимости от устройства
    if (_isDesktop) {
      return SafeArea(
        child: _buildDesktopLayout(),
      );
    } else if (_isTablet) {
      return SafeArea(
        child: _buildTabletLayout(),
      );
    } else {
      return SafeArea(
        child: _buildMobileLayout(),
      );
    }
  }
}