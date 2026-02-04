// lib/providers/auth_provider.dart - ОБНОВЛЕННЫЙ
import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../core/models/model_parser.dart';
import '../core/models/user_model.dart';
import '../core/utils/storage_manager.dart';
import '../core/api/api_service_auth.dart';

// Состояния аутентификации
enum AuthState {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}

// Типы ошибок аутентификации
enum AuthErrorType {
  network,
  invalidCredentials,
  server,
  validation,
  unknown,
}

class AuthError {
  final AuthErrorType type;
  final String message;
  final int? statusCode;
  final dynamic data;

  AuthError({
    required this.type,
    required this.message,
    this.statusCode,
    this.data,
  });

  @override
  String toString() => 'AuthError($type): $message';
}

class AuthProvider extends ChangeNotifier {
  final ApiServiceAuth _api = ApiServiceAuth();
  final StorageManager _storage = StorageManager();
  final Connectivity _connectivity = Connectivity();

  AuthState _state = AuthState.initial;
  User? _user;
  AuthError? _error;
  String? _token;
  Timer? _autoRefreshTimer;
  bool _isOnline = true;
  bool _isLoading = false;
  bool _isInitialized = false;

  // Геттеры
  AuthState get state => _state;
  User? get user => _user;
  AuthError? get error => _error;
  String? get token => _token;
  bool get isAuthenticated => _state == AuthState.authenticated;
  bool get isLoading => _isLoading;
  bool get isOnline => _isOnline;
  bool get hasError => _error != null;

  AuthProvider() {
    // Используем Future.microtask для отложенной инициализации
    Future.microtask(() => _init());
  }

  Future<void> _init() async {
    if (_isInitialized) return;

    print('🔄 Initializing AuthProvider...');

    try {
      // Инициализируем подключение
      _initConnectivity();

      // Загружаем сохраненные данные
      await _loadStoredData();

      _isInitialized = true;
      print('✅ AuthProvider initialized, state: $_state');
    } catch (e) {
      print('❌ Error initializing AuthProvider: $e');
      _state = AuthState.unauthenticated;
      _safeNotifyListeners();
    }
  }

  Future<void> _initConnectivity() async {
    try {
      // Проверяем начальное состояние подключения
      final connectivityResult = await _connectivity.checkConnectivity();
      _isOnline = connectivityResult != ConnectivityResult.none;

      // Слушаем изменения подключения
      _connectivity.onConnectivityChanged.listen((result) {
        _isOnline = result != ConnectivityResult.none;
        print('🌐 Connectivity changed: $_isOnline');
        _safeNotifyListeners();
      });
    } catch (e) {
      print('❌ Connectivity check error: $e');
    }
  }

  Future<void> _loadStoredData() async {
    try {
      // Загружаем токен из хранилища
      _token = await _storage.getToken();
      print('📱 Token loaded: ${_token != null}');

      // Загружаем пользователя из хранилища
      final userJson = await _storage.getUser();

      if (userJson != null) {
        // ✅ ИСПРАВЛЕНИЕ: Используем ModelParser вместо User.fromJson
        _user = ModelParser.parseUser(userJson);
        _state = AuthState.authenticated;
        _startAutoRefresh();
        print('👤 User loaded from storage: ${_user?.email}');
      } else if (_token != null) {
        // Если есть токен, но нет пользователя, проверяем токен
        _state = AuthState.loading;
        await _validateToken();
      } else {
        _state = AuthState.unauthenticated;
        print('🔐 No stored credentials found');
      }
    } catch (e) {
      print('❌ Error loading stored data: $e');
      _state = AuthState.unauthenticated;
    }

    _safeNotifyListeners();
  }

  Future<void> _validateToken() async {
    if (!_isOnline) {
      print('⚠️ No internet connection, skipping token validation');
      _state = AuthState.unauthenticated;
      _safeNotifyListeners();
      return;
    }

    _isLoading = true;
    _safeNotifyListeners();

    try {
      final response = await _api.sendRequest(
        method: 'GET',
        endpoint: 'auth/me',
      );

      if (response['success'] == true && response['data']?['user'] != null) {
        // ✅ ИСПРАВЛЕНИЕ: Используем ModelParser
        _user = ModelParser.parseUser(response['data']['user']);
        await _storage.saveUser(_user!.toJson());
        _state = AuthState.authenticated;
        _startAutoRefresh();
        print('✅ Token validated, user: ${_user?.email}');
      } else {
        print('❌ Token validation failed: ${response['error']}');
        await _logoutLocally();
      }
    } catch (e) {
      print('❌ Token validation error: $e');
      await _logoutLocally();
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  Future<void> _logoutLocally() async {
    try {
      await _storage.clearAll();
      _token = null;
      _user = null;
      _state = AuthState.unauthenticated;
      _stopAutoRefresh();
      print('🔓 Local logout completed');
    } catch (e) {
      print('❌ Error during local logout: $e');
    }
  }

  // Безопасный вызов notifyListeners
  void _safeNotifyListeners() {
    if (WidgetsBinding.instance.lifecycleState != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }

  // ========== ПАРСИНГ ОТВЕТОВ API ==========

  // ✅ УНИВЕРСАЛЬНЫЙ ПАРСЕР ОТВЕТОВ АВТОРИЗАЦИИ
  Map<String, dynamic> _parseAuthResponse(Map<String, dynamic> response) {
    try {
      final statusCode = response['statusCode'] ?? 200;
      final success = statusCode >= 200 && statusCode < 300;

      // Извлекаем данные
      final data = response['data'] ?? response;

      // Парсим пользователя если есть
      User? user;
      if (data['user'] != null) {
        user = ModelParser.parseUser(data['user']);
      }

      // Парсим токен
      String? token;
      if (data['token'] != null) {
        token = data['token'] as String;
      } else if (response['token'] != null) {
        token = response['token'] as String;
      }

      return {
        'success': success,
        'statusCode': statusCode,
        'error': response['error'] ?? response['message'],
        'message': response['message'],
        'data': data,
        'user': user,
        'token': token,
      };
    } catch (e) {
      print('❌ Error parsing auth response: $e');
      return {
        'success': false,
        'statusCode': 500,
        'error': 'Ошибка обработки ответа: $e',
      };
    }
  }

  // ========== PUBLIC METHODS ==========

  // Логин
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    print('🔐 Login attempt: $email');

    if (!_isOnline) {
      final error = AuthError(
        type: AuthErrorType.network,
        message: 'Нет подключения к интернету',
      );
      _setError(error);
      return {'success': false, 'error': error.message, 'statusCode': 0};
    }

    _isLoading = true;
    _error = null;
    _safeNotifyListeners();

    try {
      print('📤 Sending login request to /auth/login');

      final response = await _api.sendRequest(
        method: 'POST',
        endpoint: 'auth/login',
        data: {
          'email': email.trim().toLowerCase(),
          'password': password,
        },
      );

      print(
          '📥 Login response: ${response['success']}, status: ${response['statusCode']}');

      // ✅ ПАРСИМ ОТВЕТ ЕДИНЫМ МЕТОДОМ
      final parsedResponse = _parseAuthResponse(response);

      // ✅ ВАЖНО: Проверяем статус код
      final statusCode = parsedResponse['statusCode'] ?? 200;

      if (statusCode == 200 || statusCode == 201) {
        final token = parsedResponse['token'] as String?;
        final user = parsedResponse['user'] as User?;

        if (token != null) {
          _token = token;
          await _api.saveToken(token);

          if (user != null) {
            _user = user;
            await _storage.saveUser(user.toJson());
          }

          _state = AuthState.authenticated;
          _startAutoRefresh();

          print('✅ Login successful, user: ${user?.email}');
          _safeNotifyListeners();

          return {
            'success': true,
            'message': 'Вход успешен',
            'user': user,
            'token': token,
          };
        } else {
          return {'success': false, 'error': 'Не получен токен от сервера'};
        }
      } else {
        // Ошибка (401, 403 и т.д.)
        _handleApiError(parsedResponse);
        return parsedResponse;
      }
    } catch (e) {
      print('❌ Login exception: $e');
      final error = AuthError(
        type: AuthErrorType.unknown,
        message: 'Ошибка входа: $e',
      );
      _setError(error);
      return {'success': false, 'error': error.message, 'statusCode': 500};
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  // В классе AuthProvider добавьте эти методы:

  Future<void> initialize() async {
    if (_isInitialized) return;

    print('🔄 Initializing AuthProvider...');

    try {
      // Устанавливаем таймаут на инициализацию (5 секунд максимум)
      await Future.any([
        _initializeInternal(),
        Future.delayed(Duration(seconds: 5)),
      ]);

      _isInitialized = true;
      print('✅ AuthProvider initialization complete');
    } catch (e) {
      print('⚠️ AuthProvider init warning: $e');
      _state = AuthState.unauthenticated;
      _safeNotifyListeners();
    }
  }

  Future<void> _initializeInternal() async {
    try {
      // Инициализируем подключение
      _initConnectivity();

      // Загружаем сохраненные данные с таймаутом
      await _loadStoredData();
    } catch (e) {
      print('❌ Error during AuthProvider init: $e');
      throw e;
    }
  }


  Future<void> _loadStoredDataInternal() async {
    // Загружаем токен из хранилища
    _token = await _storage.getToken();
    print('📱 Token loaded: ${_token != null}');

    // Загружаем пользователя из хранилища
    final userJson = await _storage.getUser();

    if (userJson != null) {
      _user = ModelParser.parseUser(userJson);
      _state = AuthState.authenticated;
      _startAutoRefresh();
      print('👤 User loaded from storage: ${_user?.email}');
    } else if (_token != null) {
      // Если есть токен, но нет пользователя, проверяем токен в фоне
      _state = AuthState.loading;
      _safeNotifyListeners();

      // Запускаем проверку токена в фоне, не ждем ее
      Future.delayed(Duration(milliseconds: 500), () {
        _validateToken();
      });
    } else {
      _state = AuthState.unauthenticated;
      print('🔐 No stored credentials found');
    }
  }

  // Регистрация
  Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password,
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    print('📝 Register attempt: $email ($username)');

    if (!_isOnline) {
      final error = AuthError(
        type: AuthErrorType.network,
        message: 'Нет подключения к интернету',
      );
      _setError(error);
      return {'success': false, 'error': error.message, 'statusCode': 0};
    }

    _isLoading = true;
    _error = null;
    _safeNotifyListeners();

    try {
      print('📤 Sending register request to /auth/register');

      final response = await _api.sendRequest(
        method: 'POST',
        endpoint: 'auth/register',
        data: {
          'username': username,
          'email': email.trim().toLowerCase(),
          'password': password,
          'first_name': firstName,
          'last_name': lastName,
          'phone': phone,
        },
      );

      print(
          '📥 Register response: ${response['success']}, status: ${response['statusCode']}');

      // ✅ ПАРСИМ ОТВЕТ ЕДИНЫМ МЕТОДОМ
      final parsedResponse = _parseAuthResponse(response);

      // ✅ ВАЖНО: Проверяем статус код
      final statusCode = parsedResponse['statusCode'] ?? 201;

      if (statusCode == 200 || statusCode == 201) {
        final token = parsedResponse['token'] as String?;
        final user = parsedResponse['user'] as User?;

        if (token != null) {
          _token = token;
          await _api.saveToken(token);

          if (user != null) {
            _user = user;
            await _storage.saveUser(user.toJson());
          }

          _state = AuthState.authenticated;
          _startAutoRefresh();

          print('✅ Register successful, user: ${user?.email}');
          _safeNotifyListeners();

          return {
            'success': true,
            'message': 'Регистрация успешна',
            'user': user,
            'token': token,
          };
        } else {
          return {'success': false, 'error': 'Не получен токен от сервера'};
        }
      } else {
        // Ошибка (400, 409 и т.д.)
        _handleApiError(parsedResponse);
        return parsedResponse;
      }
    } catch (e) {
      print('❌ Register exception: $e');
      final error = AuthError(
        type: AuthErrorType.unknown,
        message: 'Ошибка регистрации: $e',
      );
      _setError(error);
      return {'success': false, 'error': error.message, 'statusCode': 500};
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  // Получение профиля
  Future<Map<String, dynamic>> getProfile() async {
    if (!_isOnline) {
      return {
        'success': false,
        'error': 'Нет подключения к интернету',
        'statusCode': 0
      };
    }

    _isLoading = true;
    _safeNotifyListeners();

    try {
      final response = await _api.sendRequest(
        method: 'GET',
        endpoint: 'auth/me',
      );

      // ✅ ПАРСИМ ОТВЕТ ЕДИНЫМ МЕТОДОМ
      final parsedResponse = _parseAuthResponse(response);

      if (parsedResponse['success'] == true) {
        final user = parsedResponse['user'] as User?;
        if (user != null) {
          _user = user;
          await _storage.saveUser(user.toJson());
          _safeNotifyListeners();
        }
      }

      return parsedResponse;
    } catch (e) {
      return {
        'success': false,
        'error': 'Ошибка получения профиля: $e',
        'statusCode': 500
      };
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  // Обновление профиля
  Future<Map<String, dynamic>> updateProfile({
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    if (!_isOnline) {
      return {
        'success': false,
        'error': 'Нет подключения к интернету',
        'statusCode': 0
      };
    }

    _isLoading = true;
    _safeNotifyListeners();

    try {
      final response = await _api.sendRequest(
        method: 'PUT',
        endpoint: 'auth/me',
        data: {
          'first_name': firstName,
          'last_name': lastName,
          'phone': phone,
        },
      );

      // ✅ ПАРСИМ ОТВЕТ ЕДИНЫМ МЕТОДОМ
      final parsedResponse = _parseAuthResponse(response);

      if (parsedResponse['success'] == true) {
        final user = parsedResponse['user'] as User?;
        if (user != null) {
          _user = user;
          await _storage.saveUser(user.toJson());
          _safeNotifyListeners();
        }
      }

      return parsedResponse;
    } catch (e) {
      return {
        'success': false,
        'error': 'Ошибка обновления профиля: $e',
        'statusCode': 500
      };
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  // Выход
  Future<void> logout() async {
    _isLoading = true;
    _safeNotifyListeners();

    try {
      // Отправляем запрос на выход, если есть интернет
      if (_isOnline) {
        await _api.sendRequest(
          method: 'POST',
          endpoint: 'auth/logout',
        );
      }
    } catch (e) {
      // Игнорируем ошибки при выходе
      print('⚠️ Logout request error (ignored): $e');
    }

    // Всегда делаем локальный выход
    await _logoutLocally();
    _isLoading = false;
    _safeNotifyListeners();
  }

  // Обновление токена
  Future<bool> refreshToken() async {
    if (!_isOnline) return false;

    try {
      final response = await _api.sendRequest(
        method: 'POST',
        endpoint: 'auth/refresh',
      );

      // ✅ ПАРСИМ ОТВЕТ ЕДИНЫМ МЕТОДОМ
      final parsedResponse = _parseAuthResponse(response);

      if (parsedResponse['success'] == true) {
        final token = parsedResponse['token'] as String?;
        if (token != null) {
          _token = token;
          await _api.saveToken(token);
          return true;
        }
      }
    } catch (e) {
      print('❌ Token refresh error: $e');
    }

    return false;
  }

  // ========== ERROR HANDLING ==========

  void _handleApiError(Map<String, dynamic> response) {
    final errorMessage = response['error']?.toString() ??
        response['message']?.toString() ??
        'Неизвестная ошибка';
    final statusCode = response['statusCode'];

    AuthErrorType errorType;

    if (statusCode == 401) {
      errorType = AuthErrorType.invalidCredentials;
    } else if (statusCode == 403) {
      errorType = AuthErrorType.validation;
    } else if (statusCode == 409) {
      errorType = AuthErrorType.validation;
    } else if (statusCode == 422) {
      errorType = AuthErrorType.validation;
    } else if (statusCode != null && statusCode >= 500) {
      errorType = AuthErrorType.server;
    } else if (response['dioErrorType']?.contains('connection') == true) {
      errorType = AuthErrorType.network;
    } else {
      errorType = AuthErrorType.unknown;
    }

    _setError(AuthError(
      type: errorType,
      message: errorMessage,
      statusCode: statusCode,
      data: response,
    ));
  }

  void _setError(AuthError error) {
    _error = error;
    _state = AuthState.error;
    print('❌ Auth error set: ${error.message} (${error.statusCode})');
  }

  void clearError() {
    _error = null;
    if (_state == AuthState.error) {
      _state = isAuthenticated ? AuthState.authenticated : AuthState.unauthenticated;
    }
    _safeNotifyListeners();
  }

  // ========== AUTO REFRESH ==========

  void _startAutoRefresh() {
    _stopAutoRefresh();

    // Обновляем токен каждые 30 минут
    _autoRefreshTimer = Timer.periodic(const Duration(minutes: 30), (timer) async {
      if (isAuthenticated && _isOnline) {
        print('🔄 Auto-refreshing token');
        await refreshToken();
      }
    });
  }

  void _stopAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
  }

  // ========== UTILS ==========

  Future<bool> checkAuth() async {
    if (_token == null) {
      final token = await _storage.getToken();
      if (token != null) {
        _token = token;
        await _validateToken();
      }
    }

    return isAuthenticated;
  }

  void updateUser(User user) {
    _user = user;
    _storage.saveUser(user.toJson());
    _safeNotifyListeners();
  }

  @override
  void dispose() {
    _stopAutoRefresh();
    _connectivity.onConnectivityChanged.drain();
    super.dispose();
  }
}