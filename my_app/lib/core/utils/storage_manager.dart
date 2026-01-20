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

  // 🎯 Получение токена
  Future<String?> getToken() async {
    await _ensureInitialized();
    try {
      final token = _prefs.getString('auth_token');
      print('📱 Token found in storage: ${token != null}');
      return token;
    } catch (e) {
      print('❌ Error getting token: $e');
      return null;
    }
  }

  // 🎯 Сохранение токена
  Future<void> saveToken(String token) async {
    await _ensureInitialized();
    try {
      await _prefs.setString('auth_token', token);
      print('💾 Token saved to storage');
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
      await _prefs.setString('user_data', json.encode(user));

      // Сохраняем ключевые поля отдельно
      if (user['id'] != null) {
        await _prefs.setString('user_id', user['id'].toString());
      }
      if (user['email'] != null) {
        await _prefs.setString('user_email', user['email'].toString());
      }

      print('✅ User data saved: ${user['email'] ?? 'Unknown'}');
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
    return token != null && token.isNotEmpty && user != null;
  }
}