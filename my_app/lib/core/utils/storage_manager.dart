import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageManager {
  static final StorageManager _instance = StorageManager._internal();
  factory StorageManager() => _instance;

  StorageManager._internal();

  late SharedPreferences _prefs;
  bool _isInitialized = false;

  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      try {
        _prefs = await SharedPreferences.getInstance();
        _isInitialized = true;
        print('✅ StorageManager initialized');
      } catch (e) {
        print('❌ Error initializing StorageManager: $e');
        rethrow;
      }
    }
  }

  // Проверка токена на повреждения
  bool _isTokenCorrupted(String token) {
    // Проверка на недопустимые символы
    if (token.contains('�') || token.contains('�') || token.contains('�')) {
      print('⚠️ Token contains invalid characters');
      return true;
    }

    // Проверка на очень короткий токен
    if (token.length < 20) {
      print('⚠️ Token too short (${token.length} chars)');
      return true;
    }

    return false;
  }

  // Проверка JWT формата
  bool _isValidJwtFormat(String token) {
    final parts = token.split('.');
    if (parts.length != 3) {
      print('❌ Invalid JWT format: ${parts.length} parts instead of 3');
      return false;
    }

    try {
      // Проверяем base64 декодирование
      final payload = parts[1];
      String paddedPayload = payload;
      while (paddedPayload.length % 4 != 0) {
        paddedPayload += '=';
      }

      final decodedPayload = utf8.decode(base64Url.decode(paddedPayload));
      final jsonPayload = json.decode(decodedPayload);

      // Проверяем обязательные поля
      if (jsonPayload['user_id'] == null) {
        print('❌ JWT missing user_id field');
        return false;
      }

      // Проверяем expiration
      final exp = jsonPayload['exp'];
      if (exp != null) {
        final expiryTime = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
        if (expiryTime.isBefore(DateTime.now())) {
          print('❌ JWT expired at $expiryTime');
          return false;
        }
      }

      return true;
    } catch (e) {
      print('❌ JWT parsing error: $e');
      return false;
    }
  }

  // Декодирование токена для отладки
  Map<String, dynamic>? decodeToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final payload = parts[1];
      String paddedPayload = payload;
      while (paddedPayload.length % 4 != 0) {
        paddedPayload += '=';
      }

      final decodedPayload = utf8.decode(base64Url.decode(paddedPayload));
      return json.decode(decodedPayload);
    } catch (e) {
      print('❌ Error decoding token: $e');
      return null;
    }
  }

  // 🎯 Получение токена
  Future<String?> getToken() async {
    await _ensureInitialized();
    try {
      final token = _prefs.getString('auth_token');
      print('📱 Token found in storage: ${token != null}');

      if (token != null && token.isNotEmpty) {
        // ПРОВЕРКА НА ПОВРЕЖДЕННЫЙ ТОКЕН
        if (_isTokenCorrupted(token)) {
          print('❌ Token is corrupted, removing');
          await removeToken();
          return null;
        }

        // ПРОВЕРКА JWT ФОРМАТА
        if (!_isValidJwtFormat(token)) {
          print('❌ Invalid JWT format, removing token');
          await removeToken();
          return null;
        }

        // Декодируем для отладки
        final decoded = decodeToken(token);
        if (decoded != null) {
          print('🔑 Token user_id: ${decoded['user_id']}');
          print('🔑 Token email: ${decoded['email']}');
        }

        print('✅ Token is valid and fresh');
        return token;
      }

      return null;
    } catch (e) {
      print('❌ Error getting token: $e');
      return null;
    }
  }

  // 🎯 Сохранение токена
  Future<void> saveToken(String token) async {
    await _ensureInitialized();
    try {
      // Проверяем токен перед сохранением
      if (_isTokenCorrupted(token)) {
        print('❌ Cannot save corrupted token');
        return;
      }

      if (!_isValidJwtFormat(token)) {
        print('❌ Cannot save invalid JWT token');
        return;
      }

      await _prefs.setString('auth_token', token);
      print('💾 Token saved to storage');

      // Для отладки декодируем и показываем содержимое
      final decoded = decodeToken(token);
      if (decoded != null) {
        print('🔑 Token saved with user_id: ${decoded['user_id']}');
        print('🔑 Token email: ${decoded['email']}');
      }
    } catch (e) {
      print('❌ Error saving token: $e');
    }
  }

  // 🎯 Удаление токена
  Future<void> removeToken() async {
    await _ensureInitialized();
    try {
      await _prefs.remove('auth_token');
      print('🗑️ Token removed from storage');
    } catch (e) {
      print('❌ Error removing token: $e');
    }
  }

  // 🎯 Сохранение пользователя
  Future<void> saveUser(Map<String, dynamic> user) async {
    await _ensureInitialized();
    try {
      // Сохраняем полные данные пользователя
      await _prefs.setString('user_data', json.encode(user));

      // Сохраняем ключевые поля отдельно для быстрого доступа
      if (user['id'] != null) {
        await _prefs.setString('user_id', user['id'].toString());
      }
      if (user['email'] != null) {
        await _prefs.setString('user_email', user['email'].toString());
      }
      if (user['username'] != null) {
        await _prefs.setString('user_username', user['username'].toString());
      }

      print('✅ User data saved: ${user['email'] ?? 'Unknown'}');
      print('👤 User ID saved: ${user['id'] ?? 'Unknown'}');
    } catch (e) {
      print('❌ Error saving user: $e');
    }
  }

  // 🎯 Получение пользователя
  Future<Map<String, dynamic>?> getUser() async {
    await _ensureInitialized();
    try {
      final userData = _prefs.getString('user_data');
      if (userData != null) {
        final userJson = json.decode(userData) as Map<String, dynamic>;
        print('👤 User loaded from storage: ${userJson['email'] ?? 'Unknown'}');
        print('👤 User ID from storage: ${userJson['id'] ?? 'Unknown'}');
        return userJson;
      }
    } catch (e) {
      print('❌ Error getting user: $e');
    }

    return null;
  }

  // 🎯 Удаление пользователя
  Future<void> removeUser() async {
    await _ensureInitialized();
    try {
      await _prefs.remove('user_data');
      await _prefs.remove('user_id');
      await _prefs.remove('user_email');
      await _prefs.remove('user_username');
      print('👤 User data removed from storage');
    } catch (e) {
      print('❌ Error removing user: $e');
    }
  }

  // 🎯 Очистка всех данных
  Future<void> clearAll() async {
    await _ensureInitialized();
    try {
      await _prefs.clear();
      print('🧹 All storage data cleared');
    } catch (e) {
      print('❌ Error clearing storage: $e');
    }
  }

  // 🎯 Быстрая проверка аутентификации
  Future<bool> isAuthenticated() async {
    final token = await getToken();
    final user = await getUser();

    final isAuth = token != null && token.isNotEmpty && user != null;
    print('🔐 Quick auth check: $isAuth');

    return isAuth;
  }

  // 🎯 Получение только ID пользователя
  Future<String?> getUserId() async {
    await _ensureInitialized();
    try {
      final userId = _prefs.getString('user_id');
      if (userId != null && userId.isNotEmpty) {
        return userId;
      }

      // Если нет отдельного поля, пробуем получить из полных данных
      final userData = await getUser();
      if (userData != null && userData['id'] != null) {
        return userData['id'].toString();
      }

      return null;
    } catch (e) {
      print('❌ Error getting user ID: $e');
      return null;
    }
  }

  // 🎯 Получение только email пользователя
  Future<String?> getUserEmail() async {
    await _ensureInitialized();
    try {
      return _prefs.getString('user_email');
    } catch (e) {
      print('❌ Error getting user email: $e');
      return null;
    }
  }

  // 🎯 Получение debug информации
  Future<Map<String, dynamic>> getDebugInfo() async {
    await _ensureInitialized();
    try {
      final token = _prefs.getString('auth_token');

      Map<String, dynamic> tokenInfo = {};
      if (token != null && token.isNotEmpty) {
        tokenInfo['has_token'] = true;
        tokenInfo['token_length'] = token.length;

        final decoded = decodeToken(token);
        if (decoded != null) {
          tokenInfo['jwt_user_id'] = decoded['user_id'];
          tokenInfo['jwt_email'] = decoded['email'];
          tokenInfo['jwt_exp'] = decoded['exp'];
        }
      } else {
        tokenInfo['has_token'] = false;
      }

      return {
        'storage_initialized': _isInitialized,
        'token': tokenInfo,
        'user_id': _prefs.getString('user_id'),
        'user_email': _prefs.getString('user_email'),
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }
}