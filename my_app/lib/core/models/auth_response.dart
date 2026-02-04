// lib/core/models/auth_response.dart - ОБНОВЛЕННЫЙ
import 'dart:convert';

import 'package:my_app/core/models/user_model.dart';
import 'model_parser.dart'; // ✅ Добавляем ModelParser

class AuthResponse {
  final bool success;
  final String message;
  final String? token;
  final User? user;
  final Map<String, dynamic>? data;
  final int? statusCode;

  AuthResponse({
    required this.success,
    required this.message,
    this.token,
    this.user,
    this.data,
    this.statusCode,
  });

  // ✅ ОБНОВЛЕННЫЙ: Используем ModelParser
  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      token: json['token'] ?? json['data']?['token'],
      user: json['user'] != null
          ? ModelParser.parseUser(json['user']) // ✅ Используем ModelParser
          : json['data']?['user'] != null
          ? ModelParser.parseUser(
          json['data']['user']) // ✅ Используем ModelParser
          : null,
      data: json['data'] as Map<String, dynamic>?,
      statusCode: json['statusCode'] as int?,
    );
  }

  // ✅ НОВЫЙ МЕТОД: Парсинг из сырого ответа API
  static AuthResponse fromApiResponse(Map<String, dynamic> response) {
    try {
      final statusCode = response['statusCode'] ?? 200;
      final success = statusCode >= 200 && statusCode < 300;

      // Извлекаем данные
      final data = response['data'] ?? response;

      // Парсим пользователя если есть
      User? user;
      if (data['user'] != null) {
        user = ModelParser.parseUser(data['user']);
      } else if (response['user'] != null) {
        user = ModelParser.parseUser(response['user']);
      }

      // Парсим токен
      String? token;
      if (data['token'] != null) {
        token = data['token'] as String;
      } else if (response['token'] != null) {
        token = response['token'] as String;
      }

      return AuthResponse(
        success: success,
        message: response['message']?.toString() ??
            (success ? 'Успешно' : 'Ошибка'),
        token: token,
        user: user,
        data: data is Map<String, dynamic> ? data : {'raw': data},
        statusCode: statusCode,
      );
    } catch (e) {
      print('❌ Error creating AuthResponse: $e');
      return AuthResponse(
        success: false,
        message: 'Ошибка обработки ответа: $e',
        statusCode: 500,
      );
    }
  }

  // ✅ НОВЫЙ МЕТОД: Создание успешного ответа
  factory AuthResponse.success({
    String? token,
    User? user,
    Map<String, dynamic>? data,
    String message = 'Успешно',
  }) {
    return AuthResponse(
      success: true,
      message: message,
      token: token,
      user: user,
      data: data,
      statusCode: 200,
    );
  }

  // ✅ НОВЫЙ МЕТОД: Создание ошибки
  factory AuthResponse.error({
    required String message,
    int? statusCode,
    Map<String, dynamic>? data,
  }) {
    return AuthResponse(
      success: false,
      message: message,
      token: null,
      user: null,
      data: data,
      statusCode: statusCode ?? 500,
    );
  }

  // ✅ Геттеры
  bool get hasToken => token != null && token!.isNotEmpty;

  bool get hasUser => user != null;

  // Проверка валидности
  bool get isValid {
    if (!success) return false;
    if (token == null || token!.isEmpty) return false;
    return true;
  }

  // Для удобства использования
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'message': message,
      'token': token,
      'user': user?.toJson(),
      'data': data,
      'statusCode': statusCode,
    };
  }

  // Преобразование в строку для отладки
  @override
  String toString() {
    return 'AuthResponse{success: $success, message: "$message", token: ${token !=
        null ? "***" : "null"}, user: ${user?.email ??
        "null"}, statusCode: $statusCode}';
  }
}

// ✅ НОВЫЙ КЛАСС: Утилита для работы с аутентификацией
class AuthUtils {
  // Парсинг JWT токена
  static Map<String, dynamic>? decodeJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final payload = parts[1];
      String paddedPayload = payload;
      while (paddedPayload.length % 4 != 0) {
        paddedPayload += '=';
      }

      final decodedPayload = utf8.decode(base64Url.decode(paddedPayload));
      final jsonData = json.decode(decodedPayload);

      // ✅ STRING ID SUPPORT: Преобразуем user_id в string
      if (jsonData['user_id'] != null) {
        jsonData['user_id'] = jsonData['user_id'].toString();
      }

      return jsonData;
    } catch (e) {
      print('❌ Error decoding JWT: $e');
      return null;
    }
  }

  // Проверка срока действия токена
  static bool isTokenExpired(String token) {
    final decoded = decodeJwt(token);
    if (decoded == null) return true;

    final exp = decoded['exp'];
    if (exp != null) {
      final expiryTime = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      return expiryTime.isBefore(DateTime.now());
    }

    return false;
  }

  // Извлечение user_id из токена
  static String? getUserIdFromToken(String token) {
    final decoded = decodeJwt(token);
    return decoded?['user_id']?.toString();
  }

  // Валидация email
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email.trim());
  }

  // Валидация пароля
  static bool isValidPassword(String password) {
    // Минимум 8 символов, хотя бы одна цифра и одна буква
    return password.length >= 8 &&
        RegExp(r'[0-9]').hasMatch(password) &&
        RegExp(r'[a-zA-Z]').hasMatch(password);
  }

  // Генерация тестовых данных
  static AuthResponse createTestAuthResponse() {
    return AuthResponse.success(
      token: 'test_jwt_token_${DateTime
          .now()
          .millisecondsSinceEpoch}',
      user: User(
        id: 'test_user_123',
        username: 'testuser',
        email: 'test@example.com',
        firstName: 'Test',
        lastName: 'User',
      ),
      message: 'Тестовая аутентификация',
    );
  }
}