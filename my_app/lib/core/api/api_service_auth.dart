import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../utils/storage_manager.dart';

class ApiServiceAuth {
  static final ApiServiceAuth _instance = ApiServiceAuth._internal();
  factory ApiServiceAuth() => _instance;

  ApiServiceAuth._internal() {
    _init();
  }

  late Dio _dio;
  final StorageManager _storage = StorageManager();

  static const String _baseUrl = 'https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net';
  static const Duration _timeout = Duration(seconds: kIsWeb ? 10 : 30);

  void _init() {
    print('🔧 Initializing ApiServiceAuth with baseUrl: $_baseUrl');

    final baseOptions = BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: _timeout,
      receiveTimeout: _timeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    _dio = Dio(baseOptions);

    // Интерцептор для обработки больших чисел
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        print('\n📤 === API REQUEST ===');
        print('🚀 ${options.method} ${options.baseUrl}${options.path}');

        if (options.data != null && options.data is Map) {
          final data = Map<String, dynamic>.from(options.data as Map);
          if (data.containsKey('password')) {
            data['password'] = '***';
          }
          print('📦 Body: $data');
        }
        print('📤 ==================\n');

        final token = await _storage.getToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
          print('🔑 Adding auth token to request');
        } else {
          print('⚠️ No auth token found');
        }

        handler.next(options);
      },
      onResponse: (response, handler) {
        print('\n✅ === API RESPONSE ===');
        print('📄 Status: ${response.statusCode}');

        if (response.data != null) {
          try {
            // Парсим JSON с обработкой больших чисел
            final jsonString = json.encode(response.data);
            final parsedData = json.decode(
              jsonString,
              reviver: (key, value) {
                if (value is num && value > 9007199254740991) {
                  print('🔄 Converting large number to String: $key = $value');
                  return value.toString();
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
        print('✅ ====================\n');
        handler.next(response);
      },
      onError: (error, handler) {
        print('\n❌ === API ERROR ===');
        print('🔴 Type: ${error.type}');
        print('🔴 Message: ${error.message}');
        print('🔴 URL: ${error.requestOptions.uri}');

        if (error.response != null) {
          print('🔴 Response Status: ${error.response!.statusCode}');
          print('🔴 Response Data: ${error.response!.data}');
        }

        handler.next(error);
      },
    ));
  }

  // Основной метод отправки запросов
  Future<Map<String, dynamic>> sendRequest({
    required String method,
    required String endpoint,
    Map<String, dynamic>? data,
  }) async {
    try {
      print('🎯 Sending $method request to $endpoint');

      // Убедимся, что endpoint начинается с /
      String path = endpoint.startsWith('/') ? endpoint : '/$endpoint';

      final response = await _dio.request(
        path,
        data: data,
        options: Options(method: method),
      );

      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      } else if (response.data != null) {
        return {'data': response.data};
      } else {
        return {
          'success': true,
          'message': 'Request successful',
        };
      }
    } on DioException catch (e) {
      print('💥 Dio error: ${e.message}');

      // Форматируем ошибку для единообразия
      Map<String, dynamic> errorResponse = {
        'success': false,
        'error': 'Network error',
        'statusCode': e.response?.statusCode,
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
      print('💥 Request failed: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // 🎯 Сохранение токена
  Future<void> saveToken(String token) async {
    await _storage.saveToken(token);
  }

  // 🎯 Получение токена
  Future<String?> getToken() async {
    return await _storage.getToken();
  }

  // 🎯 Удаление токена
  Future<void> removeToken() async {
    await _storage.removeToken();
  }

  // 🎯 Сохранение данных пользователя
  Future<void> saveUser(Map<String, dynamic> user) async {
    await _storage.saveUser(user);
  }

  // 🎯 Получение данных пользователя
  Future<Map<String, dynamic>?> getUser() async {
    return await _storage.getUser();
  }
}