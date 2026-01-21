import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:my_app/pages/auth_pages/login_page.dart';
import 'package:my_app/pages/auth_pages/register_page.dart';
import 'package:my_app/pages/news_page/news_pages/news_page.dart';
import 'package:my_app/pages/chat_page/chat_pages/chat_page.dart';
import 'package:my_app/pages/chat_page/chat_detail_pages/chat_detail_page.dart';
import 'package:my_app/pages/akortMedi_page/akort_project_page.dart';
import 'package:my_app/pages/profile_pages/profile_page.dart';
import 'package:my_app/providers/auth_provider.dart';
import 'package:my_app/providers/chat_providers/chat_provider.dart';
import 'package:my_app/core/models/chat.dart';
import 'package:my_app/core/models/user_model.dart';
import 'package:my_app/services/auth_service.dart';
import 'home_shell.dart';

class AppRouter {
  // ✅ Геттер для проверки авторизации
  static Future<bool> _isAuthenticated(BuildContext context) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    return authProvider.isAuthenticated || await AuthService.isLoggedIn();
  }

  // ✅ Главный роутер
  static final GoRouter router = GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    routes: [
      // 🔐 ЛОГИН (публичная страница)
      GoRoute(
        path: '/login',
        name: 'login',
        pageBuilder: (context, state) {
          return _buildPageWithTransition(
            key: state.pageKey,
            child: const LoginPage(),
            transitionType: TransitionType.fade,
          );
        },
      ),

      // 📝 РЕГИСТРАЦИЯ (публичная страница)
      GoRoute(
        path: '/register',
        name: 'register',
        pageBuilder: (context, state) {
          return _buildPageWithTransition(
            key: state.pageKey,
            child: const RegisterPage(),
            transitionType: TransitionType.fade,
          );
        },
      ),

      // 💬 ДЕТАЛЬНАЯ СТРАНИЦА ЧАТА (только для авторизованных)
      GoRoute(
        path: '/chat/:chatId',
        name: 'chatDetail',
        builder: (context, state) {
          final chatId = int.tryParse(state.pathParameters['chatId'] ?? '');
          if (chatId == null) {
            return Scaffold(
              body: Center(
                child: Text('Неверный ID чата'),
              ),
            );
          }

          final chatProvider = Provider.of<ChatProvider>(context, listen: false);
          final authProvider = Provider.of<AuthProvider>(context, listen: false);

          // Ищем чат в списке
          final chat = chatProvider.chats.firstWhere(
                (c) => c.id == chatId,
            orElse: () => Chat.empty,
          );

          if (chat.id == 0) {
            return Scaffold(
              body: Center(
                child: Text('Чат не найден'),
              ),
            );
          }

          final user = authProvider.user;

          return ChatDetailPage(
            chat: chat,
            currentUser: user ?? User.empty,
          );
        },
      ),

      // ➕ СОЗДАНИЕ НОВОГО ЧАТА (модальное окно)
      GoRoute(
        path: '/chat/create',
        name: 'createChat',
        pageBuilder: (context, state) {
          return _buildModalPage(
            key: state.pageKey,
            child: _buildCreateChatModal(context),
            transitionType: TransitionType.slideUp,
          );
        },
      ),

      // 🏠 Главная оболочка с табами (только для авторизованных)
      // AppBar БУДЕТ В HomeShell
      ShellRoute(
        builder: (context, state, child) {
          // Асинхронная проверка авторизации
          return FutureBuilder<bool>(
            future: _isAuthenticated(context),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final isAuthenticated = snapshot.data ?? false;

              if (!isAuthenticated) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  GoRouter.of(context).go('/login');
                });
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              return HomeShell(
                key: state.pageKey,
                child: child,
              );
            },
          );
        },
        routes: [
          // 📰 ТАБ: ЛЕНТА
          GoRoute(
            path: '/',
            name: 'news',
            pageBuilder: (context, state) {
              return _buildPageWithTransition(
                key: state.pageKey,
                child: NewsPage(onLogout: () => _handleLogout(context)),
                transitionType: TransitionType.fade,
              );
            },
          ),

          // 💬 ТАБ: ЧАТ
          GoRoute(
            path: '/chat',
            name: 'chat',
            pageBuilder: (context, state) {
              return _buildPageWithTransition(
                key: state.pageKey,
                child: const ChatPage(),
                transitionType: TransitionType.fade,
              );
            },
          ),

          // 📁 ТАБ: ПРОЕКТЫ
          GoRoute(
            path: '/projects',
            name: 'projects',
            pageBuilder: (context, state) {
              return _buildPageWithTransition(
                key: state.pageKey,
                child: const AkortProjectsPage(),
                transitionType: TransitionType.fade,
              );
            },
          ),

          // 👤 ТАБ: ПРОФИЛЬ
          GoRoute(
            path: '/profile',
            name: 'profile',
            pageBuilder: (context, state) {
              final authProvider = Provider.of<AuthProvider>(context, listen: false);
              return _buildPageWithTransition(
                key: state.pageKey,
                child: ProfilePage(
                  userName: authProvider.user?.displayName ?? 'Пользователь',
                  userEmail: authProvider.user?.email ?? '',
                  onLogout: () => _handleLogout(context),
                ),
                transitionType: TransitionType.fade,
              );
            },
          ),
        ],
      ),
    ],

    // 🔄 Логика перенаправления
    redirect: (context, state) async {
      final isAuthenticated = await _isAuthenticated(context);
      final currentLocation = state.uri.toString();

      // Список публичных маршрутов (не требующих авторизации)
      final publicRoutes = ['/login', '/register'];
      final isPublicRoute = publicRoutes.any((route) => currentLocation.startsWith(route));

      // 🔍 Логирование для отладки
      if (state.uri.toString() == '/') {
        print('🚀 AppRouter - Initial Location: $currentLocation');
      }

      print('📍 Location: $currentLocation');
      print('🔐 Is Authenticated: $isAuthenticated');
      print('🌐 Is Public Route: $isPublicRoute');

      // Если не авторизован и идет не на публичный маршрут -> на логин
      if (!isAuthenticated && !isPublicRoute) {
        print('⏩ Redirecting to /login');
        return '/login';
      }

      // Если авторизован и идет на логин/регистрацию -> на главную
      if (isAuthenticated && isPublicRoute) {
        print('⏩ Redirecting to /');
        return '/';
      }

      // Во всех остальных случаях не перенаправляем
      print('✅ No redirection needed');
      return null;
    },

    // 🚫 Страница ошибки
    errorBuilder: (context, state) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.blue.shade50,
                Colors.purple.shade50,
              ],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  CupertinoIcons.exclamationmark_triangle,
                  size: 80,
                  color: Colors.orange.shade600,
                ),
                const SizedBox(height: 24),
                Text(
                  'Ой! Страница не найдена',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    'Кажется, вы пытаетесь перейти на страницу, которой не существует',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CupertinoButton(
                      onPressed: () => GoRouter.of(context).go('/'),
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      child: const Text(
                        'На главную',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                    const SizedBox(width: 16),
                    CupertinoButton(
                      onPressed: () => GoRouter.of(context).go('/login'),
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      child: Text(
                        'Войти',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Кнопка "Назад", если есть история
                if (GoRouter.of(context).canPop())
                  CupertinoButton(
                    onPressed: () => GoRouter.of(context).pop(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    child: const Text(
                      'Назад',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  // 🎨 Красивые анимации переходов
  static CustomTransitionPage _buildPageWithTransition({
    required LocalKey key,
    required Widget child,
    required TransitionType transitionType,
  }) {
    return CustomTransitionPage(
      key: key,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        switch (transitionType) {
          case TransitionType.fade:
            return FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              ),
              child: child,
            );
          case TransitionType.slide:
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.3, 0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                ),
              ),
              child: child,
            );
          case TransitionType.scale:
            return ScaleTransition(
              scale: Tween<double>(begin: 0.9, end: 1.0).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutBack,
                ),
              ),
              child: child,
            );
          case TransitionType.slideUp:
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.3),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                ),
              ),
              child: child,
            );
        }
      },
      transitionDuration: const Duration(milliseconds: 350),
      reverseTransitionDuration: const Duration(milliseconds: 250),
    );
  }

  // 🪟 Модальные страницы
  static CustomTransitionPage _buildModalPage({
    required LocalKey key,
    required Widget child,
    required TransitionType transitionType,
  }) {
    return CustomTransitionPage(
      key: key,
      child: child,
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              ),
            ),
            child: child,
          ),
        );
      },
    );
  }

  // ➕ Модальное окно создания чата
  static Widget _buildCreateChatModal(BuildContext context) {
    final isDesktop = MediaQuery
        .of(context)
        .size
        .width > 768;

    return Material(
      color: Colors.transparent,
      child: Container(
        margin: EdgeInsets.all(isDesktop ? 40 : 20),
        decoration: BoxDecoration(
          color: CupertinoDynamicColor.resolve(
            CupertinoColors.systemBackground,
            context,
          ),
          borderRadius: BorderRadius.circular(isDesktop ? 20 : 16),
          boxShadow: [
            BoxShadow(
              color: CupertinoColors.black.withOpacity(0.2),
              blurRadius: isDesktop ? 30 : 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Заголовок с кнопкой закрытия
            Container(
              padding: EdgeInsets.all(isDesktop ? 24 : 20),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.black),
                    onPressed: () => GoRouter.of(context).pop(),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Создать чат',
                      style: TextStyle(
                        fontSize: isDesktop ? 24 : 22,
                        fontWeight: FontWeight.w600,
                        color: CupertinoDynamicColor.resolve(
                          CupertinoColors.label,
                          context,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: CupertinoColors.systemFill),

            _buildModalOption(
              context,
              icon: CupertinoIcons.group,
              title: 'Новая группа',
              subtitle: 'Создать групповой чат',
              onTap: () => _createGroupChat(context),
              isDesktop: isDesktop,
            ),

            Divider(height: 1, color: CupertinoColors.systemFill),

            _buildModalOption(
              context,
              icon: CupertinoIcons.person,
              title: 'Личный чат',
              subtitle: 'Начать приватную переписку',
              onTap: () => _showComingSoon(context, 'Личные чаты'),
              isDesktop: isDesktop,
            ),

            Divider(height: 1, color: CupertinoColors.systemFill),

            _buildModalOption(
              context,
              icon: CupertinoIcons.bubble_right,
              title: 'Канал',
              subtitle: 'Создать канал для публикаций',
              onTap: () => _showComingSoon(context, 'Каналы'),
              isDesktop: isDesktop,
            ),

            const SizedBox(height: 8),

            Padding(
              padding: EdgeInsets.all(isDesktop ? 20 : 16),
              child: CupertinoButton(
                onPressed: () => GoRouter.of(context).pop(),
                color: CupertinoColors.secondarySystemBackground,
                borderRadius: BorderRadius.circular(isDesktop ? 12 : 10),
                child: Text(
                  'Отмена',
                  style: TextStyle(
                    fontSize: isDesktop ? 16 : 14,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.label,
                      context,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildModalOption(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String subtitle,
        required VoidCallback onTap,
        required bool isDesktop,
      }) {
    return CupertinoButton(
      onPressed: onTap,
      pressedOpacity: 0.7,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 24 : 20,
        vertical: isDesktop ? 20 : 16,
      ),
      child: Row(
        children: [
          Container(
            width: isDesktop ? 56 : 44,
            height: isDesktop ? 56 : 44,
            decoration: BoxDecoration(
              color: CupertinoColors.systemBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(isDesktop ? 16 : 12),
            ),
            child: Icon(
              icon,
              color: CupertinoColors.systemBlue,
              size: isDesktop ? 28 : 24,
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: isDesktop ? 18 : 17,
                    fontWeight: FontWeight.w500,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.label,
                      context,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: isDesktop ? 15 : 14,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.secondaryLabel,
                      context,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Icon(
            CupertinoIcons.chevron_right,
            color: CupertinoDynamicColor.resolve(
              CupertinoColors.tertiaryLabel,
              context,
            ),
            size: isDesktop ? 24 : 20,
          ),
        ],
      ),
    );
  }

  // 🛠 Вспомогательные методы
  static Future<void> _createGroupChat(BuildContext context) async {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    try {
      GoRouter.of(context).pop(); // Закрываем модальное окно

      final chat = await chatProvider.createChat(
        type: 'group',
        name: 'Новая группа',
        description: 'Групповой чат',
      );

      if (chat != null) {
        // Открываем созданный чат
        WidgetsBinding.instance.addPostFrameCallback((_) {
          GoRouter.of(context).push('/chat/${chat.id}');
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка создания группы: ${e.toString()}'),
          backgroundColor: CupertinoColors.systemRed,
        ),
      );
    }
  }

  static void _showComingSoon(BuildContext context, String feature) {
    GoRouter.of(context).pop(); // Закрываем модальное окно

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature скоро будут доступны'),
        backgroundColor: CupertinoColors.systemBlue,
      ),
    );
  }

  static Future<void> _handleLogout(BuildContext context) async {
    print('🔓 Logging out...');

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    await authProvider.logout();

    // Очищаем историю навигации и переходим на логин
    WidgetsBinding.instance.addPostFrameCallback((_) {
      GoRouter.of(context).go('/login');
    });

    print('✅ Logout completed');
  }
}

enum TransitionType {
  fade,
  slide,
  scale,
  slideUp,
}