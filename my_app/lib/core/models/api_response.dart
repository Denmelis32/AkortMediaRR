// lib/core/models/api_response.dart

import 'dart:convert';
import 'package:dio/dio.dart';

class ApiResponse<T> {
  final T? data;
  final String? error;
  final int statusCode;
  final bool success;
  final String? message;
  final int? total;
  final Map<String, dynamic>? meta;

  ApiResponse({
    this.data,
    this.error,
    required this.statusCode,
    required this.success,
    this.message,
    this.total,
    this.meta,
  });

  // ГЕТТЕРЫ ДЛЯ УДОБСТВА
  Map<String, dynamic> get asMap {
    if (data is Map<String, dynamic>) {
      return data as Map<String, dynamic>;
    } else if (data is Map) {
      return Map<String, dynamic>.from(data as Map);
    }
    return {};
  }

  List<dynamic> get asList {
    if (data is List) {
      return data as List<dynamic>;
    }
    return [];
  }

  // Проверка типов
  bool get isMap => data is Map<String, dynamic> || data is Map;

  bool get isList => data is List;

  // Фабрика для создания из JSON с одним объектом
  factory ApiResponse.fromJson(
      Map<String, dynamic> json,
      T Function(Map<String, dynamic>) fromJson,
      ) {
    return ApiResponse<T>(
      data: json['data'] != null ? fromJson(json['data']) : null,
      error: json['error'] ?? json['message'],
      statusCode: json['statusCode'] ?? 200,
      success: json['success'] ?? true,
      message: json['message'],
      total: json['total']?.toInt(),
      meta: json['meta'],
    );
  }

  // Фабрика для создания из JSON со списком объектов
  static ApiResponse<List<T>> fromJsonList<T>(
      Map<String, dynamic> json,
      T Function(Map<String, dynamic>) fromJson,
      ) {
    Map<String, dynamic>? meta;
    List<dynamic> dataList = [];

    if (json['data'] is List) {
      dataList = json['data'] as List<dynamic>;
      meta = json['meta'] as Map<String, dynamic>?;
    } else if (json['data'] is Map<String, dynamic>) {
      final dataMap = json['data'] as Map<String, dynamic>;

      if (dataMap['projects'] is List) {
        dataList = dataMap['projects'] as List<dynamic>;
        meta = dataMap['pagination'] as Map<String, dynamic>?;
      } else if (dataMap['types'] is List) {
        dataList = dataMap['types'] as List<dynamic>;
      } else if (dataMap['categories'] is List) {
        dataList = dataMap['categories'] as List<dynamic>;
      } else if (dataMap['data'] is List) {
        dataList = dataMap['data'] as List<dynamic>;
      }
    }

    final List<T> convertedList = dataList
        .map((item) => fromJson(item as Map<String, dynamic>))
        .toList();

    return ApiResponse<List<T>>(
      data: convertedList,
      error: json['error'] ?? json['message'],
      statusCode: json['statusCode'] ?? 200,
      success: json['success'] ?? true,
      message: json['message'],
      total: json['total']?.toInt() ?? convertedList.length,
      meta: meta,
    );
  }

  // Создание из Dio Response с одним объектом
  static ApiResponse<T> fromDioResponse<T>(
    Response<dynamic> response,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final int statusCode = response.statusCode ?? 500;
    final bool success = statusCode >= 200 && statusCode < 300;

    print('🔍 fromDioResponse: status=$statusCode, success=$success');
    print('🔍 Response data type: ${response.data?.runtimeType}');
    print('🔍 Response data: ${response.data}');

    if (response.data == null) {
      print('❌ Empty response');
      return ApiResponse<T>(
        data: null,
        error: 'Empty response',
        statusCode: statusCode,
        success: false,
        message: 'No data received',
      );
    }

    try {
      Map<String, dynamic> json;

      if (response.data is String) {
        print('🔍 Parsing String response');
        json = jsonDecode(response.data as String) as Map<String, dynamic>;
      } else if (response.data is Map<String, dynamic>) {
        print('🔍 Parsing Map<String, dynamic> response');
        json = response.data as Map<String, dynamic>;
      } else if (response.data is Map) {
        print('🔍 Parsing Map response');
        json = Map<String, dynamic>.from(response.data as Map);
      } else {
        print('❌ Invalid response format: ${response.data.runtimeType}');
        return ApiResponse<T>(
          data: null,
          error: 'Invalid response format',
          statusCode: statusCode,
          success: false,
          message: 'Expected JSON but got ${response.data.runtimeType}',
        );
      }

      print('🔍 Parsed JSON keys: ${json.keys}');
      print('🔍 Success field: ${json['success']}');
      print('🔍 Data field: ${json['data']}');

      if (json['data'] != null) {
        print('🔍 Data field type: ${json['data'].runtimeType}');
      }

      return ApiResponse<T>(
        data: json['data'] != null ? fromJson(json['data']) : null,
        error: json['error'] ?? json['message'],
        statusCode: statusCode,
        success: success,
        message: json['message'],
        total: json['total']?.toInt(),
        meta: json['meta'],
      );
    } catch (e) {
      print('❌ Failed to parse response: $e');
      return ApiResponse<T>(
        data: null,
        error: 'Failed to parse response: $e',
        statusCode: statusCode,
        success: false,
        message: 'Invalid JSON format',
      );
    }
  }

  // Создание из Dio Response со списком объектов
  static ApiResponse<List<T>> fromDioResponseList<T>(
    Response<dynamic> response,
    T Function(Map<String, dynamic>) fromJson,
      ) {
    final int statusCode = response.statusCode ?? 500;
    final bool success = statusCode >= 200 && statusCode < 300;

    if (response.data == null) {
      return ApiResponse<List<T>>(
        data: [],
        error: 'Empty response',
        statusCode: statusCode,
        success: false,
        message: 'No data received',
      );
    }

    try {
      Map<String, dynamic> json;

      if (response.data is String) {
        json = jsonDecode(response.data as String) as Map<String, dynamic>;
      } else if (response.data is Map<String, dynamic>) {
        json = response.data as Map<String, dynamic>;
      } else if (response.data is Map) {
        json = Map<String, dynamic>.from(response.data as Map);
      } else {
        return ApiResponse<List<T>>(
          data: [],
          error: 'Invalid response format',
          statusCode: statusCode,
          success: false,
          message: 'Expected JSON but got ${response.data.runtimeType}',
        );
      }

      // Вместо рекурсивного вызова, обрабатываем прямо здесь
      Map<String, dynamic>? meta;
      List<dynamic> dataList = [];

      if (json['data'] is List) {
        dataList = json['data'] as List<dynamic>;
        meta = json['meta'] as Map<String, dynamic>?;
      } else if (json['data'] is Map<String, dynamic>) {
        final dataMap = json['data'] as Map<String, dynamic>;

        if (dataMap['projects'] is List) {
          dataList = dataMap['projects'] as List<dynamic>;
          meta = dataMap['pagination'] as Map<String, dynamic>?;
        } else if (dataMap['types'] is List) {
          dataList = dataMap['types'] as List<dynamic>;
        } else if (dataMap['categories'] is List) {
          dataList = dataMap['categories'] as List<dynamic>;
        } else if (dataMap['data'] is List) {
          dataList = dataMap['data'] as List<dynamic>;
        }
      }

      final List<T> convertedList = dataList
          .map((item) => fromJson(item as Map<String, dynamic>))
          .toList();

      return ApiResponse<List<T>>(
        data: convertedList,
        error: json['error'] ?? json['message'],
        statusCode: statusCode,
        success: success,
        message: json['message'],
        total: json['total']?.toInt() ?? convertedList.length,
        meta: meta,
      );
    } catch (e) {
      return ApiResponse<List<T>>(
        data: [],
        error: 'Failed to parse response: $e',
        statusCode: statusCode,
        success: false,
        message: 'Invalid JSON format',
      );
    }
  }

  // Проверка успешности ответа
  bool get isSuccess => success && data != null;

  // Проверка наличия ошибки
  bool get hasError => error != null && error!.isNotEmpty;

  // Получение сообщения об ошибке (если есть)
  String get errorMessage => error ?? message ?? 'Unknown error';

  // Геттер для получения списка проектов
  List<T> get projectsList {
    if (data is List<T>) {
      return data as List<T>;
    }
    return [];
  }

  // Метод для безопасного получения значения из data как Map
  dynamic getFromData(String key) {
    if (data is Map<String, dynamic>) {
      return (data as Map<String, dynamic>)[key];
    } else if (data is Map) {
      return (data as Map)[key];
    }
    return null;
  }

  // Метод для проверки наличия данных
  bool get hasData => data != null;

  // Метод для получения данных как списка определенного типа
  List<R> getListAs<R>(R Function(dynamic) converter) {
    if (data is List) {
      return (data as List).map((item) => converter(item)).toList();
    }
    return [];
  }

  @override
  String toString() {
    return 'ApiResponse{success: $success, statusCode: $statusCode, error: $error, data: $data, meta: $meta}';
  }
}