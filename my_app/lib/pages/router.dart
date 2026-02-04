import 'dart:async';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:my_app/pages/auth_pages/login_page.dart';
import 'package:my_app/pages/auth_pages/register_page.dart';
import 'package:my_app/pages/chat_page/chat_pages/chat_page.dart';
import 'package:my_app/pages/chat_page/chat_detail_pages/chat_detail_page.dart';
import 'package:my_app/pages/akortMedi_page/akort_project_page.dart';
import 'package:my_app/pages/profile_pages/profile_page.dart';
import 'package:my_app/providers/auth_provider.dart';
import 'package:my_app/providers/chat_providers/chat_provider.dart';
import 'package:my_app/providers/news_providers/notification_provider.dart';
import 'package:my_app/providers/news_providers/search_provider.dart';
import 'package:my_app/core/models/chat_models/chat.dart';
import 'package:my_app/core/models/user_model.dart';
import 'package:my_app/core/utils/storage_manager.dart'; // ✅ Для fallback
import '../core/models/model_parser.dart';
import '../features/feed/presentation/pages/feed_page.dart';
import 'home_shell.dart';

// ✅ Импортируем AppBar, где уже реализован NotificationBottomSheet
import 'package:my_app/core/widgetes/app_bar.dart';

class AppRouter {
  // ✅ КЕШ ПОЛЬЗОВАТЕЛЯ
  static User? _cachedUser;
  static DateTime? _lastCacheTime;

  // ✅ Геттер для проверки авторизации
  static Future<bool> _isAuthenticated(BuildContext context) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Проверяем состояние авторизации
      final isAuth = authProvider.isAuthenticated;

      // Если не авторизованы, проверим есть ли сохраненный токен
      if (!isAuth) {
        final token = authProvider.token;
        if (token != null && token.isNotEmpty) {
          // Если есть токен, проверим его валидность
          await authProvider.checkAuth();
          return authProvider.isAuthenticated;
        }
      }

      return isAuth;
    } catch (e) {
      print('❌ Error checking authentication: $e');
      return false;
    }
  }

  // ✅ Получить текущего пользователя - УЛУЧШЕННАЯ ВЕРСИЯ
  static User _getCurrentUser(BuildContext context) {
    return _getCurrentUserImproved(context);
  }

  // ✅ УЛУЧШЕННЫЙ МЕТОД С КЕШИРОВАНИЕМ
  static User _getCurrentUserImproved(BuildContext context) {
    try {
      // Проверяем кеш (кешируем на 10 секунд)
      if (_cachedUser != null && _lastCacheTime != null) {
        final cacheAge = DateTime.now().difference(_lastCacheTime!);
        if (cacheAge < Duration(seconds: 10)) {
          return _cachedUser!;
        }
      }

      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // 1. Получаем пользователя напрямую из AuthProvider
      final providerUser = authProvider.user;

      User resultUser;

      // 2. Если пользователь уже в правильном формате
      if (providerUser is User) {
        resultUser = providerUser;
      }
      // 3. Если пользователь есть, но в другом формате
      else if (providerUser != null) {
        resultUser = _convertToUser(providerUser);
      }
      // 4. Если пользователя нет вообще
      else {
        print('⚠️ No user in AuthProvider, checking storage...');

        // Пробуем получить из хранилища синхронно
        try {
          final storageManager = StorageManager();
          final userJson = storageManager
              .getUserSync(); // Используем синхронный метод

          if (userJson != null) {
            resultUser = ModelParser.parseUser(userJson);
            // Обновляем AuthProvider
            authProvider.updateUser(resultUser);
          } else {
            resultUser = User.empty;
          }
        } catch (e) {
          print('⚠️ Error getting user from storage: $e');
          resultUser = User.empty;
        }
      }

      // 5. Проверяем, что пользователь валидный
      if (resultUser.id.isEmpty) {
        print('⚠️ Invalid user data (empty ID), returning empty user');
        resultUser = User.empty;
      }

      // 6. Обновляем кеш
      _cachedUser = resultUser;
      _lastCacheTime = DateTime.now();

      return resultUser;
    } catch (e) {
      print('❌ Error in _getCurrentUserImproved: $e');
      return User.empty;
    }
  }

  // ✅ Вспомогательный метод для преобразования данных
  static User _convertToUser(dynamic data) {
    try {
      if (data == null) return User.empty;

      // Если это уже User
      if (data is User) return data;

      // Если это Map<String, dynamic>
      if (data is Map<String, dynamic>) {
        return ModelParser.parseUser(data);
      }

      // Если это Map (любой тип ключей)
      if (data is Map) {
        final converted = <String, dynamic>{};
        data.forEach((key, value) {
          converted[key.toString()] = value;
        });
        return ModelParser.parseUser(converted);
      }

      // Если это строка, пробуем распарсить как JSON
      if (data is String) {
        try {
          final jsonData = json.decode(data);
          return ModelParser.parseUser(jsonData);
        } catch (e) {
          // Если не JSON, создаем пользователя с ID из строки
          return User(
            id: data,
            username: 'Пользователь',
            email: '',
          );
        }
      }

      // Если это что-то другое, создаем базового пользователя
      return User(
        id: data.toString(),
        username: 'Пользователь',
        email: '',
      );
    } catch (e) {
      print('❌ Error converting to User: $e');
      return User.empty;
    }
  }

  // ✅ Метод для принудительного обновления кеша
  static void clearUserCache() {
    _cachedUser = null;
    _lastCacheTime = null;
    print('🗑️ User cache cleared');
  }

  // ✅ Метод для получения пользователя с гарантией
  static User getUserWithFallback(BuildContext context, {User? fallbackUser}) {
    try {
      final user = _getCurrentUser(context);

      // Проверяем валидность пользователя
      if (user.id.isEmpty || user.id == '0') {
        print('⚠️ Invalid user, using fallback');
        return fallbackUser ?? User.empty;
      }

      return user;
    } catch (e) {
      print('❌ Error in getUserWithFallback: $e');
      return fallbackUser ?? User.empty;
    }
  }

  // ✅ Метод для инициализации провайдеров при входе в приложение
  static Future<void> _initializeProviders(BuildContext context) async {
    try {
      print('🔧 Initializing providers...');

      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Инициализируем NotificationProvider
      final notificationProvider = Provider.of<NotificationProvider>(
          context, listen: false);
      notificationProvider.setAuthProvider(authProvider);

      print('✅ NotificationProvider initialized with AuthProvider');

      // Если пользователь авторизован, загружаем уведомления
      if (authProvider.isAuthenticated) {
        print('📥 Loading notifications for authenticated user...');
        await notificationProvider.loadNotifications(refresh: true);

        // Также загружаем количество непрочитанных
        await notificationProvider.loadUnreadCount();
      }

      // Инициализируем SearchProvider
      final searchProvider = Provider.of<SearchProvider>(
          context, listen: false);
      print('✅ SearchProvider initialized');

      // Загружаем историю поиска
      await searchProvider.loadSearchHistory();
      print('✅ Search history loaded');
    } catch (e) {
      print('⚠️ Error initializing providers: $e');
    }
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

      // 💬 ДЕТАЛЬНАЯ СТРАНИЦА ЧАТА (адаптивная - мобильная версия)
      GoRoute(
        path: '/chat/:chatId',
        name: 'chatDetail',
        pageBuilder: (context, state) {
          final chatId = state.pathParameters['chatId'] ?? '';

          // Проверяем, если это мобильное устройство
          final isDesktop = MediaQuery
              .of(context)
              .size
              .width >= 768;

          if (!isDesktop) {
            // На мобильных - отдельный экран
            return _buildPageWithTransition(
              key: state.pageKey,
              child: _buildChatDetailScreen(context, chatId),
              transitionType: TransitionType.slide,
            );
          } else {
            // На десктопе - возвращаем null (обрабатывается в ChatPage)
            return MaterialPage(
              key: state.pageKey,
              child: const SizedBox.shrink(),
            );
          }
        },
      ),

      // 🏠 Главная оболочка с табами (только для авторизованных)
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

              // ✅ ИНИЦИАЛИЗИРУЕМ ПРОВАЙДЕРЫ ПРИ УСПЕШНОЙ АВТОРИЗАЦИИ
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _initializeProviders(context);
              });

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
                child: const FeedPage(),
                transitionType: TransitionType.fade,
              );
            },
          ),

          // 💬 ТАБ: ЧАТ (адаптивная версия)
          GoRoute(
            path: '/chat',
            name: 'chat',
            pageBuilder: (context, state) {
              // Получаем параметры из URL
              final chatId = state.uri.queryParameters['chat'];

              return _buildPageWithTransition(
                key: state.pageKey,
                child: ChatPage(selectedChatId: chatId),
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
              // ✅ ИСПОЛЬЗУЕМ УЛУЧШЕННЫЙ МЕТОД С FALLBACK
              final user = getUserWithFallback(context);
              return _buildPageWithTransition(
                key: state.pageKey,
                child: ProfilePage(
                  onLogout: () => _handleLogout(context),
                ),
                transitionType: TransitionType.fade,
              );
            },
          ),
        ],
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

      // Если открываем детальную страницу чата на десктопе,
      // перенаправляем на страницу чатов с параметром
      final isDesktop = MediaQuery
          .of(context)
          .size
          .width >= 768;
      final isChatDetailRoute = currentLocation.startsWith('/chat/') &&
          !currentLocation.contains('/chat/create');

      if (isChatDetailRoute && isDesktop) {
        final chatId = currentLocation.replaceFirst('/chat/', '');
        print(
            '🖥️ Desktop: Redirecting chat detail to chat page with chat=$chatId');
        return '/chat?chat=$chatId';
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

  // 💬 Экран деталей чата
  static Widget _buildChatDetailScreen(BuildContext context, String chatId) {
    if (chatId.isEmpty) {
      return Scaffold(
        body: Center(
          child: Text('Неверный ID чата'),
        ),
      );
    }

    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    // Ищем чат в списке
    final chat = chatProvider.chats.firstWhere(
          (c) => c.id == chatId,
      orElse: () => Chat.empty,
    );

    if (chat.id.isEmpty || chat.id == '0') {
      return Scaffold(
        body: Center(
          child: Text('Чат не найден'),
        ),
      );
    }

    // Получаем текущего пользователя - ИСПОЛЬЗУЕМ УЛУЧШЕННЫЙ МЕТОД
    final user = getUserWithFallback(context);

    return ChatDetailPage(
      chatId: chatId,
      chat: chat,
      currentUser: user,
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
        // Очищаем кеш пользователя при создании нового чата
        clearUserCache();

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
    final notificationProvider = Provider.of<NotificationProvider>(
        context, listen: false);
    final searchProvider = Provider.of<SearchProvider>(context, listen: false);

    // Очищаем кеш перед выходом
    clearUserCache();

    // Очищаем данные провайдеров
    notificationProvider.clear();
    searchProvider.clear();

    await authProvider.logout();

    // Очищаем историю навигации и переходим на логин
    WidgetsBinding.instance.addPostFrameCallback((_) {
      GoRouter.of(context).go('/login');
    });

    print('✅ Logout completed - all providers cleared');
  }

  // 🔔 Метод для открытия диалогового окна уведомлений (используя уже существующий NotificationBottomSheet)
  static Future<void> openNotificationDialog(BuildContext context) async {
    // Проверяем авторизацию
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (!authProvider.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Для просмотра уведомлений необходимо войти в систему'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Получаем NotificationProvider
    final notificationProvider = Provider.of<NotificationProvider>(
        context, listen: false);

    // Если провайдер не инициализирован, инициализируем его
    if (!notificationProvider.hasAuthProvider) {
      notificationProvider.setAuthProvider(authProvider);
    }

    // Загружаем уведомления перед открытием
    await notificationProvider.loadNotifications(refresh: true);

    // ✅ ИСПОЛЬЗУЕМ УЖЕ СУЩЕСТВУЮЩИЙ NotificationBottomSheet из app_bar.dart
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          DraggableScrollableSheet(
            initialChildSize: 0.9,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            snap: true,
            builder: (context, scrollController) {
              return NotificationBottomSheet(
                scrollController: scrollController,
                onClose: () => Navigator.pop(context),
              );
            },
          ),
    );
  }
}

enum TransitionType {
  fade,
  slide,
  scale,
  slideUp,
}

// 🎯 Утилита для навигации
class AppNavigation {
  // 🔔 Открытие диалогового окна уведомлений
  static Future<void> openNotifications(BuildContext context) async {
    await AppRouter.openNotificationDialog(context);
  }

  static void openChat(BuildContext context, String chatId) {
    final isDesktop = MediaQuery
        .of(context)
        .size
        .width >= 768;

    if (isDesktop) {
      // На десктопе: используем query параметр
      context.go('/chat?chat=$chatId');
    } else {
      // На мобильных: отдельный экран
      context.push('/chat/$chatId');
    }
  }

  static void createNewChat(BuildContext context) {
    context.push('/chat/create');
  }

  static void goToChatList(BuildContext context) {
    context.go('/chat');
  }

  // ✅ Очистка кеша при навигации
  static void clearCache() {
    AppRouter.clearUserCache();
  }

  // ✅ Навигация назад с обработкой истории
  static void goBack(BuildContext context) {
    if (GoRouter.of(context).canPop()) {
      GoRouter.of(context).pop();
    } else {
      GoRouter.of(context).go('/');
    }
  }

  // ✅ Открытие профиля пользователя
  static void openUserProfile(BuildContext context, String userId) {
    // Здесь можно добавить логику открытия профиля другого пользователя
    context.go('/profile'); // Пока открываем свой профиль
  }

  // ✅ Открытие поста
  static void openPost(BuildContext context, String postId) {
    // Здесь можно добавить логику открытия детальной страницы поста
    // Пока просто переходим в ленту
    context.go('/');
  }

  // ✅ Открытие комментариев
  static void openComments(BuildContext context, String postId) {
    // Навигация к комментариям поста
    context.go('/post/$postId/comments');
  }
}