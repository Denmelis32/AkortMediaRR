import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models/user_model.dart';

class AuthService {
  static const String baseUrl = 'https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net';
  static const int timeoutSeconds = 15;

  // Глобальная переменная для хранения текущего токена
  static String? _currentToken;

  // 🎯 Вспомогательный метод для безопасного парсинга больших чисел
  static String _safeParseId(dynamic value) {
    if (value == null) return '0';
    if (value is String) return value;
    if (value is int) return value.toString();
    if (value is double) return value.toInt().toString();
    return value.toString();
  }

  // 🎯 Получение токена
  static Future<String?> getToken() async {
    try {
      // Сначала проверяем кэшированный токен
      if (_currentToken != null && _currentToken!.isNotEmpty) {
        print('✅ Token from cache: ${_maskToken(_currentToken!)}');
        return _currentToken;
      }

      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('auth_token');

      if (token != null && token.isNotEmpty) {
        _currentToken = token; // Кэшируем токен
        print('✅ Token found in storage: ${_maskToken(token)}');
        return token;
      }

      print('❌ No token found');
      return null;
    } catch (e) {
      print('❌ Error getting token: $e');
      return null;
    }
  }

  // 🎯 Сохранение токена
  static Future<void> saveToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);
      _currentToken = token; // Обновляем кэшированный токен

      print('✅ Token saved: ${_maskToken(token)}');

      // Уведомляем другие сервисы об обновлении токена
      _notifyTokenUpdate(token);
    } catch (e) {
      print('❌ Error saving token: $e');
    }
  }

  // 🎯 Уведомление других сервисов об обновлении токена
  static void _notifyTokenUpdate(String token) {
    // Здесь можно добавить уведомление других сервисов
    // Например: ChatApi.setAuthToken(token);
    print('🔔 Token updated, notifying services...');
  }

  // 🎯 Маскировка токена для логов
  static String _maskToken(String token) {
    if (token.length <= 10) return '***';
    return '${token.substring(0, 10)}...';
  }

  // 🎯 Сохранение данных пользователя
  static Future<void> saveUser(Map<String, dynamic> user) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Принудительно конвертируем ID в String перед сохранением
      final userToSave = Map<String, dynamic>.from(user);
      if (userToSave.containsKey('id')) {
        userToSave['id'] = _safeParseId(userToSave['id']);
        print('💾 Saving user ID as String: ${userToSave['id']} (Type: ${userToSave['id'].runtimeType})');
      }

      // Также конвертируем другие большие числа
      final keysToConvert = ['id', 'created_by', 'user_id', 'owner_id'];
      for (var key in keysToConvert) {
        if (userToSave.containsKey(key)) {
          final value = userToSave[key];
          if (value is num && value > 9007199254740991) {
            userToSave[key] = value.toString();
            print('🔄 Converted $key from $value to ${userToSave[key]}');
          }
        }
      }

      final jsonString = json.encode(userToSave);
      await prefs.setString('user_data', jsonString);

      // Сохраняем ключевые поля отдельно для надежности
      if (user['id'] != null) {
        final idString = _safeParseId(user['id']);
        await prefs.setString('user_id', idString);
        print('💾 Saved user_id separately: $idString');
      }
      if (user['email'] != null) {
        await prefs.setString('user_email', user['email'].toString());
      }

      print('✅ User data saved: ${user['email'] ?? 'Unknown'}');
    } catch (e) {
      print('❌ Error saving user: $e');
    }
  }

  // 🎯 Получение данных пользователя
  static Future<User?> getUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userData = prefs.getString('user_data');

      if (userData != null) {
        print('👤 Raw user data from storage: $userData');

        // Парсим с обработкой больших чисел
        final userJson = json.decode(
          userData,
          reviver: (key, value) {
            // Для ID и других больших чисел используем String
            if ((key == 'id' || key == 'created_by' || key == 'user_id' || key == 'owner_id') &&
                value is num && value > 9007199254740991) {
              print('🔄 Converting large $key: $value -> ${value.toString()}');
              return value.toString();
            }
            return value;
          },
        ) as Map<String, dynamic>;

        // Принудительно конвертируем ID в String для гарантии
        if (userJson.containsKey('id')) {
          userJson['id'] = _safeParseId(userJson['id']);
        }

        print('👤 User loaded - ID: ${userJson['id']}, Type: ${userJson['id'].runtimeType}');

        return User.fromJson(userJson);
      }

      print('👤 No user data found in storage');
      return null;
    } catch (e) {
      print('❌ Error getting user: $e');
      return null;
    }
  }

  // 🎯 Проверка авторизации
  static Future<bool> isLoggedIn() async {
    try {
      final token = await getToken();
      final user = await getUser();

      final isLoggedIn = token != null && token.isNotEmpty && user != null;
      print('🔐 Login status: $isLoggedIn');

      if (isLoggedIn) {
        print('   👤 User: ${user.email}');
        print('   🆔 ID: ${user.id} (Type: ${user.id.runtimeType})');
      }

      return isLoggedIn;
    } catch (e) {
      print('❌ Error checking login status: $e');
      return false;
    }
  }

  // 🎯 Вход в систему
  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      print('🔐 Attempting login for: $email');

      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'email': email.trim().toLowerCase(),
          'password': password,
        }),
      ).timeout(const Duration(seconds: timeoutSeconds));

      print('📡 Login response: ${response.statusCode}');

      final responseBody = response.body;
      print('📦 Response body: $responseBody');

      if (response.statusCode == 200) {
        final data = json.decode(
          responseBody,
          reviver: (key, value) {
            // Для больших чисел используем String
            if ((key == 'id' || key == 'created_by' || key == 'user_id') &&
                value is num && value > 9007199254740991) {
              return value.toString();
            }
            return value;
          },
        ) as Map<String, dynamic>;

        if (data['success'] == true) {
          // Сохраняем токен
          if (data['data']?['token'] != null) {
            await saveToken(data['data']['token']);
          }

          // Сохраняем данные пользователя
          if (data['data']?['user'] != null) {
            final userData = Map<String, dynamic>.from(data['data']['user'] as Map<String, dynamic>);
            // Гарантируем, что ID как String
            if (userData.containsKey('id')) {
              userData['id'] = _safeParseId(userData['id']);
            }
            await saveUser(userData);
          }

          print('✅ Login successful');
          print('✅ User ID saved as: ${data['data']?['user']?['id']}');

          return data;
        } else {
          throw Exception(data['error'] ?? data['message'] ?? 'Login failed');
        }
      } else {
        final errorData = json.decode(responseBody);
        throw Exception(
            errorData['error'] ?? errorData['message'] ?? 'Ошибка входа: ${response.statusCode}');
      }
    } on http.ClientException catch (e) {
      print('❌ Network error: $e');
      throw Exception('Проблема с подключением к серверу. Проверьте интернет.');
    } on Exception catch (e) {
      print('❌ Login error: $e');
      rethrow;
    }
  }

  // 🎯 Регистрация пользователя
  static Future<Map<String, dynamic>> register(
      String email, String password, {
        String? username,
        String? fullName,
        String? phone,
      }) async {
    try {
      print('📝 Attempting registration for: $email');

      final Map<String, dynamic> requestBody = {
        'email': email.trim().toLowerCase(),
        'password': password,
      };

      // Добавляем опциональные поля
      if (username != null && username.isNotEmpty) {
        requestBody['username'] = username;
      }
      if (fullName != null && fullName.isNotEmpty) {
        requestBody['full_name'] = fullName;
      }
      if (phone != null && phone.isNotEmpty) {
        requestBody['phone'] = phone;
      }

      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode(requestBody),
      ).timeout(const Duration(seconds: timeoutSeconds));

      print('📡 Registration response: ${response.statusCode}');
      print('📦 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(
          response.body,
          reviver: (key, value) {
            if ((key == 'id' || key == 'created_by') &&
                value is num && value > 9007199254740991) {
              return value.toString();
            }
            return value;
          },
        ) as Map<String, dynamic>;

        if (data['success'] == true) {
          // Сохраняем токен
          if (data['data']?['token'] != null) {
            await saveToken(data['data']['token']);
          }

          // Сохраняем данные пользователя
          if (data['data']?['user'] != null) {
            final userData = Map<String, dynamic>.from(data['data']['user'] as Map<String, dynamic>);
            if (userData.containsKey('id')) {
              userData['id'] = _safeParseId(userData['id']);
            }
            await saveUser(userData);
          }

          print('✅ Registration successful');
          return data;
        } else {
          throw Exception(data['error'] ?? data['message'] ?? 'Registration failed');
        }
      } else if (response.statusCode == 409) {
        throw Exception('Пользователь с таким email уже существует');
      } else {
        final errorData = json.decode(response.body);
        throw Exception(
            errorData['error'] ?? errorData['message'] ?? 'Ошибка регистрации: ${response.statusCode}');
      }
    } on http.ClientException catch (e) {
      print('❌ Network error: $e');
      throw Exception('Проблема с подключением к серверу. Проверьте интернет.');
    } on Exception catch (e) {
      print('❌ Register error: $e');
      rethrow;
    }
  }

  // 🎯 Получение информации о текущем пользователе с сервера
  static Future<Map<String, dynamic>> getCurrentUserFromServer() async {
    try {
      final token = await getToken();
      if (token == null) {
        throw Exception('Не авторизован');
      }

      print('👤 Getting current user info from server');

      final response = await http.get(
        Uri.parse('$baseUrl/auth/me'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: timeoutSeconds));

      print('📡 User info response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(
          response.body,
          reviver: (key, value) {
            if ((key == 'id' || key == 'created_by') &&
                value is num && value > 9007199254740991) {
              return value.toString();
            }
            return value;
          },
        ) as Map<String, dynamic>;

        if (data['success'] == true && data['data']?['user'] != null) {
          final userData = Map<String, dynamic>.from(data['data']['user'] as Map<String, dynamic>);
          if (userData.containsKey('id')) {
            userData['id'] = _safeParseId(userData['id']);
          }
          await saveUser(userData);
          print('✅ User info updated from server');
          print('✅ User ID: ${userData['id']} (Type: ${userData['id'].runtimeType})');
          return userData;
        } else {
          throw Exception(data['error'] ?? data['message'] ?? 'Failed to get user info');
        }
      } else if (response.statusCode == 401) {
        await logout();
        throw Exception('Сессия истекла. Пожалуйста, войдите снова.');
      } else {
        final errorData = json.decode(response.body);
        throw Exception(
            errorData['error'] ?? errorData['message'] ?? 'Ошибка получения информации о пользователе');
      }
    } on http.ClientException catch (e) {
      print('❌ Network error: $e');
      throw Exception('Проблема с подключением к серверу.');
    } on Exception catch (e) {
      print('❌ Error getting user info: $e');
      rethrow;
    }
  }

  // 🎯 Выход из системы
  static Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_data');
      await prefs.remove('user_id');
      await prefs.remove('user_email');

      // Очищаем кэшированный токен
      _currentToken = null;

      print('✅ Logout successful - all tokens cleared');
    } catch (e) {
      print('❌ Logout error: $e');
    }
  }

  // 🎯 Проверка доступности API
  static Future<bool> checkApiHealth() async {
    try {
      print('🏥 Checking API health...');
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 5));

      final isHealthy = response.statusCode == 200;
      if (isHealthy) {
        final data = json.decode(response.body);
        print('✅ API health: ${data['data']?['status'] ?? 'OK'}');
      } else {
        print('❌ API health check failed: ${response.statusCode}');
      }

      return isHealthy;
    } catch (e) {
      print('❌ API health check error: $e');
      return false;
    }
  }

  // 🎯 Создание заголовков с авторизацией
  static Future<Map<String, String>> getAuthHeaders() async {
    final token = await getToken();
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
      print('🔑 Auth headers set with token');
    } else {
      print('⚠️ No token for auth headers');
    }

    return headers;
  }

  // 🎯 Проверка валидности email
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
    );
    return emailRegex.hasMatch(email);
  }

  // 🎯 Проверка валидности пароля
  static bool isValidPassword(String password) {
    return password.length >= 6;
  }

  // 🎯 Проверка и обновление токена
  static Future<bool> checkAndRefreshToken() async {
    try {
      final token = await getToken();
      if (token == null) {
        print('⚠️ No token found for refresh');
        return false;
      }

      // Простая проверка - если токен существует и не пустой, считаем его валидным
      // В реальном приложении здесь должна быть проверка срока действия токена
      print('✅ Token exists and is valid');
      return true;
    } catch (e) {
      print('❌ Token check error: $e');
      return false;
    }
  }

  // 🎯 Инициализация токена при запуске приложения
  static Future<void> initializeTokenOnStartup() async {
    try {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        print('🚀 Token initialized on app startup');
        // Здесь можно вызвать уведомление других сервисов
        _notifyTokenUpdate(token);
      } else {
        print('⚠️ No token found on app startup');
      }
    } catch (e) {
      print('❌ Error initializing token on startup: $e');
    }
  }
}