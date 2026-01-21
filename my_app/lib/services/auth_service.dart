import 'dart:convert';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:my_app/core/models/auth_response.dart';
import 'package:my_app/core/models/user_model.dart';

import '../core/utils/storage_manager.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() => _instance;

  static final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net',
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));

  late StorageManager _storageManager;
  bool _isInitialized = false;
  User? _currentUser;

  AuthService._internal() {
    _init();
  }

  Future<void> _init() async {
    try {
      if (kDebugMode) {
        print('🔧 Initializing AuthService...');
      }

      _storageManager = StorageManager();

      // Добавляем интерцептор для логирования
      _dio.interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) {
          if (kDebugMode) {
            print('📤 ${options.method} ${options.baseUrl}${options.path}');
            if (options.data != null) {
              print('📦 Body: ${options.data}');
            }
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          if (kDebugMode) {
            print('✅ Response ${response.statusCode}: ${response.requestOptions
                .path}');
          }
          handler.next(response);
        },
        onError: (error, handler) {
          if (kDebugMode) {
            print('❌ Dio error: ${error.type}');
            print('❌ Error message: ${error.message}');
            if (error.response != null) {
              print('❌ Response status: ${error.response!.statusCode}');
              print('❌ Response data: ${error.response!.data}');
            }
          }
          handler.next(error);
        },
      ));

      _isInitialized = true;

      if (kDebugMode) {
        print('✅ AuthService initialized successfully');
      }
    } catch (e) {
      print('❌ Error initializing AuthService: $e');
      rethrow;
    }
  }

  // ========== ОСНОВНЫЕ МЕТОДЫ ==========

  // 🎯 Регистрация пользователя
  static Future<AuthResponse> register({
    required String username,
    required String email,
    required String password,
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    try {
      final instance = AuthService();
      await instance._ensureInitialized();

      if (kDebugMode) {
        print('👤 Registering user: $email');
      }

      final response = await _dio.post('/auth/register', data: {
        'username': username,
        'email': email,
        'password': password,
        if (firstName != null) 'first_name': firstName,
        if (lastName != null) 'last_name': lastName,
        if (phone != null) 'phone': phone,
      });

      final authResponse = AuthResponse.fromJson(response.data);

      if (authResponse.success) {
        // Сохраняем токен и пользователя
        if (authResponse.token != null) {
          await instance._storageManager.saveToken(authResponse.token!);
        }

        if (authResponse.user != null) {
          await instance._storageManager.saveUser(authResponse.user!.toJson());
          instance._currentUser = authResponse.user;
        }

        if (kDebugMode) {
          print('✅ Registration successful');
          print('👤 User ID: ${authResponse.user?.id}');
          print('🔑 Token saved: ${authResponse.token != null}');
        }
      }

      return authResponse;
    } on DioException catch (e) {
      print('❌ Registration error: ${e.message}');

      // Парсим ошибку из ответа
      String errorMessage = 'Network error';
      if (e.response != null && e.response!.data != null) {
        final errorData = e.response!.data as Map<String, dynamic>;
        errorMessage =
            errorData['message'] ?? errorData['error'] ?? e.message ??
                'Unknown error';
      }

      return AuthResponse(
        success: false,
        message: errorMessage,
      );
    } catch (e) {
      print('❌ Unexpected registration error: $e');
      return AuthResponse(
        success: false,
        message: 'Unexpected error: $e',
      );
    }
  }

  // 🎯 Вход пользователя
  static Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      final instance = AuthService();
      await instance._ensureInitialized();

      if (kDebugMode) {
        print('🔐 Logging in user: $email');
      }

      final response = await _dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });

      final authResponse = AuthResponse.fromJson(response.data);

      if (authResponse.success) {
        // Сохраняем токен и пользователя
        if (authResponse.token != null) {
          await instance._storageManager.saveToken(authResponse.token!);
        }

        if (authResponse.user != null) {
          await instance._storageManager.saveUser(authResponse.user!.toJson());
          instance._currentUser = authResponse.user;
        }

        if (kDebugMode) {
          print('✅ Login successful');
          print('👤 User ID: ${authResponse.user?.id}');
          print('🔑 Token saved: ${authResponse.token != null}');
        }
      } else {
        if (kDebugMode) {
          print('❌ Login failed: ${authResponse.message}');
        }
      }

      return authResponse;
    } on DioException catch (e) {
      print('❌ Login error: ${e.message}');

      // Парсим ошибку из ответа
      String errorMessage = 'Network error';
      if (e.response != null && e.response!.data != null) {
        final errorData = e.response!.data as Map<String, dynamic>;
        errorMessage =
            errorData['message'] ?? errorData['error'] ?? e.message ??
                'Unknown error';
      }

      return AuthResponse(
        success: false,
        message: errorMessage,
      );
    } catch (e) {
      print('❌ Unexpected login error: $e');
      return AuthResponse(
        success: false,
        message: 'Unexpected error: $e',
      );
    }
  }

  // 🎯 Выход пользователя
  static Future<bool> logout() async {
    try {
      final instance = AuthService();
      await instance._ensureInitialized();

      if (kDebugMode) {
        print('🚪 Logging out user...');
      }

      // Очищаем токен и данные пользователя
      await instance._storageManager.removeToken();
      await instance._storageManager.removeUser();
      instance._currentUser = null;

      if (kDebugMode) {
        print('✅ Logout successful');
      }

      return true;
    } catch (e) {
      print('❌ Logout error: $e');
      return false;
    }
  }

  // 🎯 Получить текущего пользователя
  static Future<User?> getUser() async {
    try {
      final instance = AuthService();
      await instance._ensureInitialized();

      // Возвращаем кэшированного пользователя если есть
      if (instance._currentUser != null) {
        if (kDebugMode) {
          print('👤 Returning cached user: ${instance._currentUser!.email}');
        }
        return instance._currentUser;
      }

      // Загружаем из хранилища
      final userData = await instance._storageManager.getUser();

      if (userData != null) {
        try {
          instance._currentUser = User.fromJson(userData);

          if (kDebugMode) {
            print(
                '👤 User loaded from storage: ${instance._currentUser!.email}');
            print('👤 User ID: ${instance._currentUser!.id}, Type: ${instance
                ._currentUser!.id.runtimeType}');
          }
        } catch (e) {
          print('❌ Error parsing user from storage: $e');
          instance._currentUser = null;
        }
      } else {
        if (kDebugMode) {
          print('👤 No user found in storage');
        }
      }

      return instance._currentUser;
    } catch (e) {
      print('❌ Error getting user: $e');
      return null;
    }
  }

  // 🎯 Получить токен
  static Future<String?> getToken() async {
    try {
      final instance = AuthService();
      await instance._ensureInitialized();

      final token = await instance._storageManager.getToken();

      if (kDebugMode) {
        print('🔑 Token found: ${token != null && token.isNotEmpty}');
        if (token != null && token.isNotEmpty) {
          print('🔑 Token preview: ${token.substring(
              0, min(token.length, 50))}...');
        }
      }

      return token;
    } catch (e) {
      print('❌ Error getting token: $e');
      return null;
    }
  }

  // 🎯 Проверить авторизацию
  static Future<bool> isLoggedIn() async {
    try {
      final token = await getToken();
      final user = await getUser();

      final isLoggedIn = token != null && token.isNotEmpty && user != null;

      if (kDebugMode) {
        print('🔐 User logged in: $isLoggedIn');
        print('🔐 Token exists: ${token != null && token.isNotEmpty}');
        print('🔐 User exists: ${user != null}');
      }

      return isLoggedIn;
    } catch (e) {
      print('❌ Error checking login status: $e');
      return false;
    }
  }

  // 🎯 Получить информацию о текущем пользователе с сервера
  static Future<AuthResponse> getMe() async {
    try {
      final instance = AuthService();
      await instance._ensureInitialized();

      final token = await getToken();

      if (token == null || token.isEmpty) {
        return AuthResponse(
          success: false,
          message: 'No authentication token',
        );
      }

      if (kDebugMode) {
        print('👤 Getting current user info from server...');
      }

      final response = await _dio.get('/auth/me', options: Options(
          headers: {'Authorization': 'Bearer $token'}
      ));

      final authResponse = AuthResponse.fromJson(response.data);

      if (authResponse.success && authResponse.user != null) {
        // Обновляем пользователя в хранилище
        await instance._storageManager.saveUser(authResponse.user!.toJson());
        instance._currentUser = authResponse.user;

        if (kDebugMode) {
          print('✅ User info updated from server');
          print('👤 User ID: ${authResponse.user!.id}');
        }
      }

      return authResponse;
    } on DioException catch (e) {
      print('❌ Get me error: ${e.message}');

      // Если 401 - токен недействителен
      if (e.response?.statusCode == 401) {
        print('🔐 Token invalid, logging out...');
        await logout();
      }

      String errorMessage = 'Network error';
      if (e.response != null && e.response!.data != null) {
        final errorData = e.response!.data as Map<String, dynamic>;
        errorMessage =
            errorData['message'] ?? errorData['error'] ?? e.message ??
                'Unknown error';
      }

      return AuthResponse(
        success: false,
        message: errorMessage,
      );
    } catch (e) {
      print('❌ Unexpected get me error: $e');
      return AuthResponse(
        success: false,
        message: 'Unexpected error: $e',
      );
    }
  }

  // 🎯 Валидация токена
  static Future<bool> validateToken() async {
    try {
      final token = await getToken();

      if (token == null || token.isEmpty) {
        if (kDebugMode) {
          print('🔐 No token to validate');
        }
        return false;
      }

      if (kDebugMode) {
        print('🔐 Validating token...');
      }

      final response = await _dio.get('/auth/me', options: Options(
          headers: {'Authorization': 'Bearer $token'}
      ));

      final isValid = response.data['success'] == true;

      if (kDebugMode) {
        print('🔐 Token validation result: $isValid');
      }

      return isValid;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        if (kDebugMode) {
          print('🔐 Token is invalid (401)');
        }
        return false;
      }

      if (kDebugMode) {
        print('❌ Token validation error: ${e.message}');
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Unexpected token validation error: $e');
      }
      return false;
    }
  }

  // 🎯 Инициализация токена при запуске
  static Future<void> initializeTokenOnStartup() async {
    try {
      final instance = AuthService();
      await instance._ensureInitialized();

      final token = await getToken();

      if (kDebugMode) {
        print('🚀 Initializing token on app startup...');
        print('🔑 Token exists: ${token != null && token.isNotEmpty}');
      }

      if (token != null && token.isNotEmpty) {
        // Проверяем валидность токена
        final isValid = await validateToken();

        if (isValid) {
          // Загружаем информацию о пользователе
          await getMe();

          if (kDebugMode) {
            print('✅ Token initialized and validated');
          }
        } else {
          // Токен невалиден, очищаем
          await logout();

          if (kDebugMode) {
            print('⚠️ Token invalid, cleared from storage');
          }
        }
      } else {
        if (kDebugMode) {
          print('ℹ️ No token found on startup');
        }
      }
    } catch (e) {
      print('❌ Error initializing token on startup: $e');
    }
  }

  // 🎯 Проверка здоровья API
  static Future<bool> checkApiHealth() async {
    try {
      final instance = AuthService();
      await instance._ensureInitialized();

      if (kDebugMode) {
        print('🌐 Checking API health...');
      }

      final response = await _dio.get('/');

      final isHealthy = response.statusCode == 200;

      if (kDebugMode) {
        print('🌐 API health: $isHealthy (${response.statusCode})');
      }

      return isHealthy;
    } catch (e) {
      if (kDebugMode) {
        print('❌ API health check failed: $e');
      }
      return false;
    }
  }

  // 🎯 Обновить данные пользователя
  static Future<AuthResponse> updateProfile({
    String? username,
    String? firstName,
    String? lastName,
    String? phone,
    String? avatarUrl,
  }) async {
    try {
      final instance = AuthService();
      await instance._ensureInitialized();

      final token = await getToken();

      if (token == null || token.isEmpty) {
        return AuthResponse(
          success: false,
          message: 'No authentication token',
        );
      }

      if (kDebugMode) {
        print('👤 Updating user profile...');
      }

      final response = await _dio.put('/auth/me', data: {
        if (username != null) 'username': username,
        if (firstName != null) 'first_name': firstName,
        if (lastName != null) 'last_name': lastName,
        if (phone != null) 'phone': phone,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
      }, options: Options(
          headers: {'Authorization': 'Bearer $token'}
      ));

      final authResponse = AuthResponse.fromJson(response.data);

      if (authResponse.success && authResponse.user != null) {
        // Обновляем пользователя в хранилище
        await instance._storageManager.saveUser(authResponse.user!.toJson());
        instance._currentUser = authResponse.user;

        if (kDebugMode) {
          print('✅ Profile updated successfully');
        }
      }

      return authResponse;
    } on DioException catch (e) {
      print('❌ Update profile error: ${e.message}');

      String errorMessage = 'Network error';
      if (e.response != null && e.response!.data != null) {
        final errorData = e.response!.data as Map<String, dynamic>;
        errorMessage =
            errorData['message'] ?? errorData['error'] ?? e.message ??
                'Unknown error';
      }

      return AuthResponse(
        success: false,
        message: errorMessage,
      );
    } catch (e) {
      print('❌ Unexpected update profile error: $e');
      return AuthResponse(
        success: false,
        message: 'Unexpected error: $e',
      );
    }
  }

  // 🎯 Сброс пароля
  static Future<AuthResponse> resetPassword({
    required String email,
  }) async {
    try {
      final instance = AuthService();
      await instance._ensureInitialized();

      if (kDebugMode) {
        print('🔐 Requesting password reset for: $email');
      }

      final response = await _dio.post('/auth/reset-password', data: {
        'email': email,
      });

      return AuthResponse.fromJson(response.data);
    } on DioException catch (e) {
      print('❌ Reset password error: ${e.message}');

      String errorMessage = 'Network error';
      if (e.response != null && e.response!.data != null) {
        final errorData = e.response!.data as Map<String, dynamic>;
        errorMessage =
            errorData['message'] ?? errorData['error'] ?? e.message ??
                'Unknown error';
      }

      return AuthResponse(
        success: false,
        message: errorMessage,
      );
    } catch (e) {
      print('❌ Unexpected reset password error: $e');
      return AuthResponse(
        success: false,
        message: 'Unexpected error: $e',
      );
    }
  }

  // ========== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ==========

  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      await _init();
    }
  }

  // Очистка всех данных
  static Future<void> clearAll() async {
    try {
      final instance = AuthService();
      await instance._ensureInitialized();

      await instance._storageManager.clearAll();
      instance._currentUser = null;

      if (kDebugMode) {
        print('🧹 All auth data cleared');
      }
    } catch (e) {
      print('❌ Error clearing auth data: $e');
    }
  }

  // Получить ID текущего пользователя как String
  static Future<String?> getUserId() async {
    try {
      final user = await getUser();
      return user?.id;
    } catch (e) {
      print('❌ Error getting user ID: $e');
      return null;
    }
  }

  // Проверка email
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  // Проверка пароля
  static bool isValidPassword(String password) {
    return password.length >= 6;
  }

  // Получить отладочную информацию
  static Future<Map<String, dynamic>> getDebugInfo() async {
    try {
      final token = await getToken();
      final user = await getUser();
      final isValid = await validateToken();
      final apiHealth = await checkApiHealth();

      return {
        'token_exists': token != null && token.isNotEmpty,
        'token_length': token?.length ?? 0,
        'user_exists': user != null,
        'user_id': user?.id,
        'user_email': user?.email,
        'token_valid': isValid,
        'api_healthy': apiHealth,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      return {
        'error': e.toString(),
        'timestamp': DateTime.now().toIso8601String(),
      };
    }
  }
}