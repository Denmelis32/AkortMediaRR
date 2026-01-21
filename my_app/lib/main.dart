import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:my_app/pages/router.dart';
import 'package:my_app/providers/akort_providers/project_provider.dart';
import 'package:my_app/providers/chat_providers/chat_provider.dart';
import 'package:provider/provider.dart';
import 'package:my_app/providers/news_providers/news_provider.dart';
import 'package:my_app/services/auth_service.dart';
import 'package:my_app/providers/auth_provider.dart';
import 'package:my_app/core/api/chat_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  print('🚀 Starting AkortMedia App...');

  try {
    // Инициализация SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    print('✅ SharedPreferences initialized');

    // Инициализация токена при запуске
    await AuthService.initializeTokenOnStartup();
    print('✅ AuthService token initialized');

    // Получаем токен и устанавливаем его в ChatApi
    final token = await AuthService.getToken();
    if (token != null && token.isNotEmpty) {
      ChatApi.setAuthToken(token);
      print('✅ Token set in ChatApi on app startup');
    } else {
      print('⚠️ No token found on app startup');
    }

    final isLoggedIn = await AuthService.isLoggedIn();
    print('🔐 User logged in: $isLoggedIn');

    // Проверяем здоровье API (опционально)
    final apiHealth = await AuthService.checkApiHealth();
    print('🌐 API Health: $apiHealth');

    runApp(MyApp());
  } catch (e) {
    print('❌ Error during app initialization: $e');
    // Запускаем приложение даже при ошибке инициализации
    runApp(ErrorApp(error: e.toString()));
  }
}

class MyApp extends StatelessWidget {
  MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    print('🏗️ Building MyApp widget...');

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider(
          create: (context) {
            final chatProvider = ChatProvider();
            // Инициализируем ChatProvider после создания
            WidgetsBinding.instance.addPostFrameCallback((_) {
              print('🔄 Initializing ChatProvider...');
              chatProvider.initialize().catchError((e) {
                print('❌ Error initializing ChatProvider: $e');
              });
            });
            return chatProvider;
          },
        ),
        ChangeNotifierProvider(
          create: (_) => NewsProvider(),
        ),
        ChangeNotifierProvider(
          create: (context) {
            final projectProvider = ProjectProvider();
            // Инициализируем ProjectProvider после создания и проверки авторизации
            WidgetsBinding.instance.addPostFrameCallback((_) {
              print('🔄 Initializing ProjectProvider...');
              final authProvider = Provider.of<AuthProvider>(
                  context, listen: false);

              if (authProvider.isAuthenticated) {
                print('👤 User authenticated, initializing projects...');
                projectProvider.initialize().then((_) {
                  print('✅ ProjectProvider initialized successfully');
                }).catchError((e) {
                  print('❌ Error initializing ProjectProvider: $e');
                });
              } else {
                print(
                    '👤 User not authenticated, ProjectProvider ready but not loaded');
                // Инициализируем без загрузки данных
                projectProvider.loadProjectTypes().catchError((e) {
                  print('❌ Error loading project types: $e');
                });
              }
            });
            return projectProvider;
          },
        ),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          print('🎨 Building MaterialApp with AuthProvider...');

          // После успешной аутентификации загружаем данные
          if (authProvider.isAuthenticated && authProvider.user != null) {
            print('🔍 User authenticated, loading data...');
            WidgetsBinding.instance.addPostFrameCallback((_) {
              // Загружаем чаты
              final chatProvider = Provider.of<ChatProvider>(context, listen: false);
              chatProvider.loadChats().catchError((e) {
                print('❌ Error loading chats after auth: $e');
              });

              // Загружаем проекты
              final projectProvider = Provider.of<ProjectProvider>(
                  context, listen: false);
              projectProvider.initialize().then((_) {
                print('✅ Projects loaded successfully');
              }).catchError((e) {
                print('❌ Error loading projects after auth: $e');
              });
            });
          }

          return MaterialApp.router(
            routerConfig: AppRouter.router,
            title: 'AkortMedia',
            theme: _buildAppTheme(),
            darkTheme: _buildDarkTheme(),
            themeMode: ThemeMode.light,
            debugShowCheckedModeBanner: false,

            // Настройки для отладки
            showPerformanceOverlay: false,
            checkerboardRasterCacheImages: false,
            checkerboardOffscreenLayers: false,
            showSemanticsDebugger: false,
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
      tabBarTheme: TabBarThemeData(
        indicator: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: const Color(0xFF2196F3),
              width: 2.0,
            ),
          ),
        ),
        labelColor: const Color(0xFF2196F3),
        unselectedLabelColor: const Color(0xFF8E8E93),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          fontFamily: 'Arial',
        ),
        unselectedLabelStyle: const TextStyle(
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
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF1E1E1E),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          fontFamily: 'Arial',
          letterSpacing: -0.41,
        ),
        shape: const Border(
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
      tabBarTheme: TabBarThemeData(
        indicator: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: const Color(0xFF2196F3),
              width: 2.0,
            ),
          ),
        ),
        labelColor: const Color(0xFF2196F3),
        unselectedLabelColor: const Color(0xFF8E8E93),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          fontFamily: 'Arial',
        ),
        unselectedLabelStyle: const TextStyle(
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
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.red,
                ),
                const SizedBox(height: 24),
                Text(
                  'Ошибка запуска приложения',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Произошла ошибка при инициализации приложения:',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[700],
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
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[800],
                      fontFamily: 'monospace',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () {
                    // Попробовать перезапустить приложение
                    runApp(MyApp());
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