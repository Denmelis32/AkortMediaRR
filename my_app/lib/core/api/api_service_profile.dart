// lib/core/api/api_service_profile.dart - ИСПРАВЛЕННАЯ ВЕРСИЯ
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../utils/storage_manager.dart';
import 'api_service_auth.dart';

class ApiServiceProfile {
  static final ApiServiceProfile _instance = ApiServiceProfile._internal();

  factory ApiServiceProfile() => _instance;

  ApiServiceProfile._internal() {
    _init();
  }

  late Dio _dio;
  final StorageManager _storage = StorageManager();
  final ApiServiceAuth _authService = ApiServiceAuth();

  static const String _baseUrl =
      'https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net';
  static const Duration _timeout = Duration(seconds: kIsWeb ? 10 : 30);

  void _init() {
    print('🔧 Initializing ApiServiceProfile with baseUrl: $_baseUrl');

    final baseOptions = BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: _timeout,
      receiveTimeout: _timeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      validateStatus: (status) {
        return status != null && status < 500;
      },
    );

    _dio = Dio(baseOptions);

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          print('\n📤 === PROFILE API REQUEST ===');
          print('🚀 ${options.method} ${options.baseUrl}${options.path}');

          if (options.data != null && options.data is Map) {
            final data = Map<String, dynamic>.from(options.data as Map);
            // Маскируем пароли в теле запроса
            if (data.containsKey('current_password')) {
              data['current_password'] = '***';
            }
            if (data.containsKey('new_password')) {
              data['new_password'] = '***';
            }
            if (data.containsKey('password')) {
              data['password'] = '***';
            }
            if (data.containsKey('image') &&
                data['image'] is String &&
                data['image'].length > 50) {
              data['image'] = '${data['image'].substring(0, 50)}...';
            }
            print('📦 Body: $data');
          }
          print('📤 ============================\n');

          final token = await _storage.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
            print('🔑 Adding auth token to profile request');
          } else {
            print('⚠️ No auth token found for profile request');
            handler.reject(
              DioException(
                requestOptions: options,
                error: 'Authentication required',
                type: DioExceptionType.badResponse,
                response: Response(
                  requestOptions: options,
                  statusCode: 401,
                  data: {'success': false, 'error': 'Authentication required'},
                ),
              ),
            );
            return;
          }

          handler.next(options);
        },
        onResponse: (response, handler) {
          print('\n✅ === PROFILE API RESPONSE ===');
          print('📄 Status: ${response.statusCode}');

          if (response.statusCode! >= 400 && response.statusCode! < 500) {
            print('⚠️ Client error response: ${response.statusCode}');
            print('📄 Error Data: ${response.data}');
            handler.next(response);
            return;
          }

          if (response.data != null) {
            try {
              final jsonString = json.encode(response.data);
              final parsedData = json.decode(
                jsonString,
                reviver: (key, value) {
                  // ✅ ИСПРАВЛЕНИЕ: Проверяем тип key перед использованием endsWith
                  if (value is num && value > 9007199254740991) {
                    return value.toString();
                  }

                  // ✅ ИСПРАВЛЕНИЕ: Проверяем, что key - это строка
                  if (key is String) {
                    if (key == 'id' ||
                        key == 'user_id' ||
                        key.endsWith('_id')) {
                      if (value != null) {
                        return value.toString();
                      }
                    }

                    if (key == 'created_at' ||
                        key == 'updated_at' ||
                        key == 'last_login_at') {
                      if (value != null) {
                        return _parseDate(value);
                      }
                    }
                  }

                  return value;
                },
              );

              print('📄 Data: $parsedData');
              response.data = parsedData;
            } catch (e) {
              print('❌ Error parsing response: $e');
              print('📄 Raw Data: ${response.data}');
            }
          }
          print('✅ ============================\n');
          handler.next(response);
        },
        onError: (error, handler) {
          print('\n❌ === PROFILE API ERROR ===');
          print('🔴 Type: ${error.type}');
          print('🔴 Message: ${error.message}');
          print('🔴 URL: ${error.requestOptions.uri}');

          if (error.response != null) {
            print('🔴 Response Status: ${error.response!.statusCode}');
            print('🔴 Response Data: ${error.response!.data}');

            if (error.response!.statusCode! >= 400 &&
                error.response!.statusCode! < 500) {
              handler.resolve(error.response!);
              return;
            }
          }

          handler.next(error);
        },
      ),
    );
  }

  String? _parseDate(dynamic value) {
    try {
      if (value is String) {
        // Пробуем разные форматы дат
        if (value.contains('T')) {
          return value; // Уже ISO формат
        } else if (value.length == 16 && RegExp(r'^\d+$').hasMatch(value)) {
          // YDB timestamp в микросекундах
          final microseconds = int.tryParse(value);
          if (microseconds != null) {
            final seconds = microseconds / 1000000;
            final date = DateTime.fromMillisecondsSinceEpoch(
              (seconds * 1000).toInt(),
            );
            return date.toIso8601String();
          }
        }
      } else if (value is num) {
        // Числовой timestamp
        if (value > 1000000000000) {
          // Микросекунды YDB
          final seconds = value / 1000000;
          final date = DateTime.fromMillisecondsSinceEpoch(
            (seconds * 1000).toInt(),
          );
          return date.toIso8601String();
        } else {
          // Секунды с эпохи
          final date = DateTime.fromMillisecondsSinceEpoch(
            (value * 1000).toInt(),
          );
          return date.toIso8601String();
        }
      }
    } catch (e) {
      print('❌ Error parsing date $value: $e');
    }

    return value?.toString();
  }

  Future<Map<String, dynamic>> _sendRequest({
    required String method,
    required String endpoint,
    Map<String, dynamic>? data,
  }) async {
    try {
      print('🎯 Profile: Sending $method request to $endpoint');

      String path = endpoint.startsWith('/') ? endpoint : '/$endpoint';

      final response = await _dio.request(
        path,
        data: data,
        options: Options(method: method),
      );

      print('📥 Profile response status: ${response.statusCode}');

      final responseData = response.data;

      if (responseData is Map<String, dynamic>) {
        final result = Map<String, dynamic>.from(responseData);
        result['statusCode'] = response.statusCode;
        return result;
      } else if (responseData != null) {
        return {'data': responseData, 'statusCode': response.statusCode};
      } else {
        return {
          'success': true,
          'message': 'Request successful',
          'statusCode': response.statusCode,
        };
      }
    } on DioException catch (e) {
      print('💥 Profile Dio error: ${e.message}');

      Map<String, dynamic> errorResponse = {
        'success': false,
        'error': 'Network error',
        'statusCode': e.response?.statusCode ?? 500,
      };

      if (e.response?.data != null) {
        if (e.response!.data is Map) {
          errorResponse.addAll(e.response!.data as Map<String, dynamic>);
        } else {
          errorResponse['message'] = e.response!.data.toString();
        }
      }

      return errorResponse;
    } catch (e) {
      print('💥 Profile request failed: $e');
      return {'success': false, 'error': e.toString(), 'statusCode': 500};
    }
  }

  // ================ МЕТОДЫ ДЛЯ РАБОТЫ С ПРОФИЛЕМ ================

  /// Получение профиля текущего пользователя
  Future<Map<String, dynamic>> getProfile() async {
    return await _sendRequest(method: 'GET', endpoint: '/profile');
  }

  /// Обновление профиля пользователя
  Future<Map<String, dynamic>> updateProfile({
    String? username,
    String? email,
    String? firstName,
    String? lastName,
    String? phone,
    String? countryCode,
    String? timezone,
    String? dateOfBirth,
  }) async {
    final data = <String, dynamic>{};

    if (username != null) data['username'] = username;
    if (email != null) data['email'] = email;
    if (firstName != null) data['first_name'] = firstName;
    if (lastName != null) data['last_name'] = lastName;
    if (phone != null) data['phone'] = phone;
    if (countryCode != null) data['country_code'] = countryCode;
    if (timezone != null) data['timezone'] = timezone;
    if (dateOfBirth != null) data['date_of_birth'] = dateOfBirth;

    return await _sendRequest(
      method: 'PATCH',
      endpoint: '/profile',
      data: data,
    );
  }

  /// Смена пароля пользователя
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    return await _sendRequest(
      method: 'PUT',
      endpoint: '/profile/password',
      data: {'current_password': currentPassword, 'new_password': newPassword},
    );
  }

  /// Установка URL аватара
  Future<Map<String, dynamic>> setAvatarUrl(String avatarUrl) async {
    return await _sendRequest(
      method: 'POST',
      endpoint: '/profile/avatar/url',
      data: {'avatar_url': avatarUrl},
    );
  }

  /// Загрузка аватара в формате Base64
  Future<Map<String, dynamic>> uploadAvatarBase64(String base64Image) async {
    return await _sendRequest(
      method: 'POST',
      endpoint: '/profile/avatar/upload',
      data: {'image': base64Image},
    );
  }

  /// Получение предварительно подписанного URL для загрузки аватара
  Future<Map<String, dynamic>> getAvatarUploadUrl() async {
    return await _sendRequest(
      method: 'GET',
      endpoint: '/profile/avatar/upload-url',
    );
  }

  /// Удаление аватара
  Future<Map<String, dynamic>> deleteAvatar() async {
    return await _sendRequest(method: 'DELETE', endpoint: '/profile/avatar');
  }

  /// Деактивация/удаление профиля
  Future<Map<String, dynamic>> deleteProfile({String? password}) async {
    final data = <String, dynamic>{};
    if (password != null) {
      data['password'] = password;
    }

    return await _sendRequest(
      method: 'DELETE',
      endpoint: '/profile',
      data: data.isNotEmpty ? data : null,
    );
  }

  /// Вспомогательные методы для удобства

  /// Получение текущего пользователя из профиля
  Future<Map<String, dynamic>?> getCurrentUser() async {
    final response = await getProfile();

    if (response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>?;
      final user = data?['user'] as Map<String, dynamic>?;

      if (user != null) {
        await _storage.saveUser(user);
        return user;
      }
    }

    return null;
  }

  /// Обновление аватара через URL
  Future<Map<String, dynamic>> updateAvatar(String imagePath) async {
    if (imagePath.startsWith('http')) {
      // Внешний URL
      return await setAvatarUrl(imagePath);
    } else if (imagePath.startsWith('data:image')) {
      // Base64 изображение
      return await uploadAvatarBase64(imagePath);
    } else {
      // Локальный файл - конвертируем в Base64
      try {
        if (Platform.isIOS || Platform.isAndroid) {
          // Для мобильных платформ
          final file = File(imagePath);
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            final base64Image = base64Encode(bytes);
            final mimeType = _getMimeType(imagePath);
            final dataUri = 'data:$mimeType;base64,$base64Image';
            return await uploadAvatarBase64(dataUri);
          }
        }
        return {
          'success': false,
          'error': 'Unsupported image path format',
          'statusCode': 400,
        };
      } catch (e) {
        return {
          'success': false,
          'error': 'Failed to process image: $e',
          'statusCode': 500,
        };
      }
    }
  }

  String _getMimeType(String path) {
    final ext = path.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  /// Проверка, авторизован ли пользователь
  Future<bool> isAuthenticated() async {
    final token = await _storage.getToken();
    return token != null && token.isNotEmpty;
  }

  /// Обновление локального пользователя после изменения профиля
  Future<void> refreshLocalUser() async {
    final user = await getCurrentUser();
    if (user != null) {
      print('🔄 Local user data refreshed');
    }
  }
}
