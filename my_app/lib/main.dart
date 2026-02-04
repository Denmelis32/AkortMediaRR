import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_app/pages/router.dart';
import 'package:my_app/providers/akort_providers/project_provider.dart';
import 'package:my_app/providers/chat_providers/chat_provider.dart';
import 'package:my_app/providers/news_providers/notification_provider.dart';
import 'package:my_app/providers/news_providers/search_provider.dart';
import 'package:my_app/providers/profile_providers/profile_provider.dart';
import 'package:provider/provider.dart';
import 'package:my_app/providers/auth_provider.dart';
import 'package:my_app/core/api/api_service_chat.dart';
import 'package:shared_preferences/shared_preferences.dart';

// BLoC импорты
import 'package:my_app/core/api/api_service_feed.dart';
import 'package:my_app/features/feed/data/datasources/feed_local_data_source.dart';
import 'package:my_app/features/feed/data/datasources/feed_remote_data_source.dart';
import 'package:my_app/features/feed/data/repositories/feed_repository_impl.dart';
import 'package:my_app/features/feed/domain/usecases/get_feed.dart';
import 'package:my_app/features/feed/domain/usecases/create_post.dart';
import 'package:my_app/features/feed/domain/usecases/toggle_like.dart';
import 'package:my_app/features/feed/domain/usecases/toggle_bookmark.dart';
import 'package:my_app/features/feed/domain/usecases/create_comment.dart';
import 'package:my_app/features/feed/domain/usecases/create_repost.dart';
import 'package:my_app/features/feed/domain/usecases/get_trending_hashtags.dart';
import 'package:my_app/features/feed/domain/usecases/get_notifications.dart';

// НОВЫЕ USE CASES ДЛЯ КОММЕНТАРИЕВ
import 'package:my_app/features/feed/domain/usecases/get_comments.dart';
import 'package:my_app/features/feed/domain/usecases/toggle_comment_like.dart';
import 'package:my_app/features/feed/domain/usecases/get_comment_replies.dart';

import 'package:my_app/features/feed/presentation/bloc/feed_bloc.dart';
import 'package:my_app/features/feed/presentation/bloc/feed_event.dart';

import 'core/utils/storage_manager.dart';
import 'features/feed/domain/usecases/toggle_follow.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  print('🚀 Starting AkortMedia App...');

  try {
    // Инициализация SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    print('✅ SharedPreferences initialized');

    // Создаем AuthProvider и инициализируем его СИНХРОННО
    final authProvider = AuthProvider();
    await authProvider.initialize(); // Ждем завершения инициализации

    // ✅ СОЗДАЕМ ProfileProvider
    final profileProvider = ProfileProvider();

    // Запускаем приложение сразу с провайдерами
    runApp(
      MyApp(
        authProvider: authProvider,
        profileProvider: profileProvider,
      ),
    );
  } catch (e) {
    print('❌ Error during app initialization: $e');
    runApp(ErrorApp(error: e.toString()));
  }
}

class MyApp extends StatefulWidget {
  final AuthProvider authProvider;
  final ProfileProvider profileProvider; // ✅ ДОБАВЛЕНО

  const MyApp({
    super.key,
    required this.authProvider,
    required this.profileProvider, // ✅ ДОБАВЛЕНО
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late ApiServiceFeed apiService;
  late FeedRemoteDataSourceImpl remoteDataSource;
  late FeedLocalDataSourceImpl localDataSource;
  late FeedRepositoryImpl feedRepository;
  late ToggleFollow toggleFollow;

  // Существующие use cases
  late GetFeed getFeed;
  late CreatePost createPost;
  late ToggleLike toggleLike;
  late ToggleBookmark toggleBookmark;
  late CreateComment createComment;
  late CreateRepost createRepost;
  late GetTrendingHashtags getTrendingHashtags;
  late GetNotifications getNotifications;

  // НОВЫЕ USE CASES ДЛЯ КОММЕНТАРИЕВ
  late GetComments getComments;
  late ToggleCommentLike toggleCommentLike;
  late GetCommentReplies getCommentReplies;

  @override
  void initState() {
    super.initState();

    // Устанавливаем токен в ChatApi если есть
    if (widget.authProvider.token != null) {
      ChatApi.setAuthToken(widget.authProvider.token!);
      print('✅ Token set in ChatApi from AuthProvider');
    }

    // ✅ ИНИЦИАЛИЗИРУЕМ ProfileProvider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.authProvider.user != null) {
        widget.profileProvider.updateUserFromAuth(widget.authProvider.user!);
        print('✅ User data synced from AuthProvider to ProfileProvider');
      }
    });

    // Инициализация BLoC зависимостей
    _initializeBlocDependencies();

    print('🔍 AuthProvider state on app start: ${widget.authProvider.state}');
    print('🔍 Is authenticated: ${widget.authProvider.isAuthenticated}');
    print('🔍 Token exists: ${widget.authProvider.token != null}');
    print('🔍 User: ${widget.authProvider.user?.email}');
  }

  void _initializeBlocDependencies() {
    print('🔄 Initializing BLoC dependencies...');

    // Создаем StorageManager
    final storageManager = StorageManager();
    print('✅ StorageManager created');

    // Создаем зависимости для BLoC
    apiService = ApiServiceFeed();
    remoteDataSource = FeedRemoteDataSourceImpl(apiService: apiService);
    localDataSource = FeedLocalDataSourceImpl();

    // ✅ ИСПРАВЛЕНО: Добавляем StorageManager в FeedRepositoryImpl
    feedRepository = FeedRepositoryImpl(
      remoteDataSource: remoteDataSource,
      localDataSource: localDataSource,
      storageManager: storageManager, // ✅ ДОБАВЛЕНО
    );

    // СОЗДАЕМ ВСЕ USE CASES
    getFeed = GetFeed(feedRepository);
    createPost = CreatePost(feedRepository);
    toggleLike = ToggleLike(feedRepository);
    toggleBookmark = ToggleBookmark(feedRepository);
    createComment = CreateComment(feedRepository);
    createRepost = CreateRepost(feedRepository);
    getTrendingHashtags = GetTrendingHashtags(feedRepository);
    getNotifications = GetNotifications(feedRepository);
    toggleFollow = ToggleFollow(feedRepository);
    // НОВЫЕ USE CASES ДЛЯ КОММЕНТАРИЕВ
    getComments = GetComments(feedRepository);
    toggleCommentLike = ToggleCommentLike(feedRepository);
    getCommentReplies = GetCommentReplies(feedRepository);

    print('✅ BLoC dependencies initialized');
  }

  @override
  Widget build(BuildContext context) {
    print('🏗️ Building MyApp widget...');

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(
          value: widget.authProvider,
        ),
        // ✅ ДОБАВЛЕНО: ProfileProvider
        ChangeNotifierProvider<ProfileProvider>.value(
          value: widget.profileProvider,
        ),
        ChangeNotifierProxyProvider<AuthProvider, ChatProvider>(
          create: (context) =>
              ChatProvider(
                authProvider: Provider.of<AuthProvider>(context, listen: false),
              ),
          update: (context, authProvider, chatProvider) {
            if (chatProvider == null) {
              return ChatProvider(authProvider: authProvider);
            }
            return chatProvider;
          },
        ),
        ChangeNotifierProvider<ProjectProvider>(
          create: (context) => ProjectProvider(),
        ),
        ChangeNotifierProvider<NotificationProvider>(
          create: (_) => NotificationProvider(),
        ),
        ChangeNotifierProvider<SearchProvider>(
          create: (_) => SearchProvider(),
        ),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          print('🎨 Building MaterialApp with AuthProvider...');

          // ✅ СИНХРОНИЗАЦИЯ ДАННЫХ МЕЖДУ ПРОВАЙДЕРАМИ
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final profileProvider = Provider.of<ProfileProvider>(
                context, listen: false);
            if (authProvider.user != null && profileProvider.user == null) {
              profileProvider.updateUserFromAuth(authProvider.user!);
              print(
                  '🔄 User data synced from AuthProvider to ProfileProvider in build');
            }
          });

          // Для отладки
          print('🔍 Current auth state: ${authProvider.state}');

          return MultiBlocProvider(
            providers: [
              BlocProvider<FeedBloc>(
                create: (context) =>
                FeedBloc(
                  getFeed: getFeed,
                  createPost: createPost,
                  toggleLike: toggleLike,
                  toggleBookmark: toggleBookmark,
                  createRepost: createRepost,
                  getTrendingHashtags: getTrendingHashtags,
                  getComments: getComments,
                  toggleFollow: toggleFollow,
                  toggleCommentLike: toggleCommentLike,
                  getCommentReplies: getCommentReplies,
                  createComment: createComment,
                )
                  ..add(const LoadFeedEvent(refresh: true)),
              ),
            ],
            child: MaterialApp.router(
              routerConfig: AppRouter.router,
              title: 'AkortMedia',
              theme: _buildAppTheme(),
              darkTheme: _buildDarkTheme(),
              themeMode: ThemeMode.light,
              debugShowCheckedModeBanner: false,

              // Отключите все отладочные настройки
              showPerformanceOverlay: false,
              checkerboardRasterCacheImages: false,
              checkerboardOffscreenLayers: false,
              showSemanticsDebugger: false,
            ),
          );
        },
      ),
    );
  }

  static ThemeData _buildAppTheme() {
    return ThemeData(
      // ===== ЦВЕТОВАЯ СХЕМА =====
      brightness: Brightness.light,
      primarySwatch: Colors.blue,
      primaryColor: const Color(0xFF2196F3),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2196F3),
        brightness: Brightness.light,
        primary: const Color(0xFF2196F3),
        secondary: const Color(0xFFFF4081),
        background: Colors.white,
        surface: Colors.white,
      ),

      // ===== ШРИФТЫ =====
      fontFamily: 'Arial',
      fontFamilyFallback: ['Helvetica', 'Roboto', 'sans-serif'],

      // ===== APP BAR ===== (ОБНОВЛЕННЫЙ ДЛЯ БЕЛОГО APPBAR)
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: Colors.black),
        titleTextStyle: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: Colors.black,
          fontFamily: 'Arial',
          letterSpacing: -0.41,
        ),
        shape: const Border(
          bottom: BorderSide(
            color: Color(0xFFC6C6C8),
            width: 0.5,
          ),
        ),
      ),

      // ===== ФОН И КАРКАС =====
      scaffoldBackgroundColor: Colors.white,

      // ===== ТЕКСТ =====
      textTheme: const TextTheme(
        // Заголовки
        displayLarge: TextStyle(
          fontSize: 96,
          fontWeight: FontWeight.w300,
          fontFamily: 'Arial',
          color: Colors.black87,
        ),
        displayMedium: TextStyle(
          fontSize: 60,
          fontWeight: FontWeight.w300,
          fontFamily: 'Arial',
          color: Colors.black87,
        ),
        displaySmall: TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.w400,
          fontFamily: 'Arial',
          color: Colors.black87,
        ),
        headlineLarge: TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.w400,
          fontFamily: 'Arial',
          color: Colors.black87,
        ),
        headlineMedium: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w400,
          fontFamily: 'Arial',
          color: Colors.black87,
        ),
        headlineSmall: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w500,
          fontFamily: 'Arial',
          color: Colors.black87,
        ),

        // Заголовки секций
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          fontFamily: 'Arial',
          color: Colors.black87,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          fontFamily: 'Arial',
          color: Colors.black54,
        ),
        titleSmall: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          fontFamily: 'Arial',
          color: Colors.black54,
        ),

        // Основной текст
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          fontFamily: 'Arial',
          color: Colors.black87,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          fontFamily: 'Arial',
          color: Colors.black54,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          fontFamily: 'Arial',
          color: Colors.black45,
        ),

        // Кнопки и метки
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          fontFamily: 'Arial',
          color: Color(0xFF2196F3),
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          fontFamily: 'Arial',
          color: Color(0xFF2196F3),
        ),
        labelSmall: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w400,
          fontFamily: 'Arial',
          color: Color(0xFF2196F3),
        ),
      ),

      // ===== КНОПКИ =====
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2196F3),
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
            fontFamily: 'Arial',
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          minimumSize: const Size(88, 44),
        ),
      ),

      // ===== ТЕКСТОВЫЕ ПОЛЯ =====
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Color(0xFFF5F5F5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide(color: Color(0xFFE0E0E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide(color: Color(0xFF2196F3), width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide(color: Colors.red, width: 2),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: TextStyle(
          fontFamily: 'Arial',
          color: Colors.black54,
        ),
        hintStyle: TextStyle(
          fontFamily: 'Arial',
          color: Colors.black45,
        ),
        errorStyle: TextStyle(
          fontFamily: 'Arial',
          color: Colors.red,
        ),
      ),

      // ===== ИКОНКИ =====
      iconTheme: const IconThemeData(
        color: Color(0xFF2196F3),
      ),

      // ===== КАРТОЧКИ =====
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
          side: const BorderSide(
            color: Color(0xFFE0E0E0),
            width: 0.5,
          ),
        ),
        color: Colors.white,
        margin: const EdgeInsets.all(8),
      ),

      // ===== СПИСКИ =====
      listTileTheme: const ListTileThemeData(
        tileColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12.0)),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        iconColor: Color(0xFF2196F3),
      ),

      // ===== ПРОЧЕЕ =====
      visualDensity: VisualDensity.adaptivePlatformDensity,
      useMaterial3: false,
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
        ),
      ),

      // ===== СНАКБАР =====
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.0),
        ),
        backgroundColor: Colors.grey[800],
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontFamily: 'Arial',
        ),
      ),

      // ===== БАННЕР ОШИБОК =====
      bannerTheme: const MaterialBannerThemeData(
        backgroundColor: Color(0xFFEF5350),
        contentTextStyle: TextStyle(
          color: Colors.white,
          fontFamily: 'Arial',
        ),
      ),

      // ===== ТАБЫ =====
      tabBarTheme: const TabBarThemeData(
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(
            color: Color(0xFF2196F3),
            width: 2.0,
          ),
        ),
        labelColor: Color(0xFF2196F3),
        unselectedLabelColor: Color(0xFF8E8E93),
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          fontFamily: 'Arial',
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          fontFamily: 'Arial',
        ),
      ),
    );
  }

  static ThemeData _buildDarkTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      primarySwatch: Colors.blue,
      primaryColor: const Color(0xFF2196F3),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2196F3),
        brightness: Brightness.dark,
        primary: const Color(0xFF2196F3),
        secondary: const Color(0xFFFF4081),
        background: const Color(0xFF121212),
        surface: const Color(0xFF1E1E1E),
      ),

      // ===== APP BAR ДЛЯ ТЕМНОЙ ТЕМЫ =====
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1E1E1E),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          fontFamily: 'Arial',
          letterSpacing: -0.41,
        ),
        shape: Border(
          bottom: BorderSide(
            color: Color(0xFF333333),
            width: 0.5,
          ),
        ),
      ),

      scaffoldBackgroundColor: const Color(0xFF121212),

      cardTheme: CardThemeData(
        color: const Color(0xFF1E1E1E),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
          side: const BorderSide(
            color: Color(0xFF333333),
            width: 0.5,
          ),
        ),
      ),

      // ===== СПИСКИ ДЛЯ ТЕМНОЙ ТЕМЫ =====
      listTileTheme: const ListTileThemeData(
        tileColor: Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12.0)),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        iconColor: Color(0xFF2196F3),
      ),

      // ===== ТАБЫ ДЛЯ ТЕМНОЙ ТЕМЫ =====
      tabBarTheme: const TabBarThemeData(
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(
            color: Color(0xFF2196F3),
            width: 2.0,
          ),
        ),
        labelColor: Color(0xFF2196F3),
        unselectedLabelColor: Color(0xFF8E8E93),
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          fontFamily: 'Arial',
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          fontFamily: 'Arial',
        ),
      ),
    );
  }
}

// Виджет для отображения ошибки при сбое инициализации
class ErrorApp extends StatelessWidget {
  final String error;

  const ErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          title: const Text(
            'Akort Media',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
          shape: const Border(
            bottom: BorderSide(
              color: Color(0xFFC6C6C8),
              width: 0.5,
            ),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.red,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Ошибка запуска приложения',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Произошла ошибка при инициализации приложения:',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    error,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                      fontFamily: 'monospace',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () {
                    // Перезапускаем приложение
                    main();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                  ),
                  child: const Text('Попробовать снова'),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    // Выход из приложения
                    // Note: Для мобильных платформ может потребоваться другой подход
                  },
                  child: const Text('Выйти'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}