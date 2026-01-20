import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiResponse<T> {
  final T? data;
  final String? error;
  final int statusCode;
  final bool success;

  ApiResponse({
    this.data,
    this.error,
    required this.statusCode,
    required this.success,
  });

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
    );
  }

  // Фабрика для создания из JSON со списком объектов
  static ApiResponse<List<T>> fromJsonList<T>(
      Map<String, dynamic> json,
      T Function(Map<String, dynamic>) fromJson,
      ) {
    if (json['data'] is List) {
      final dataList = (json['data'] as List)
          .map((item) => fromJson(item))
          .toList();
      return ApiResponse<List<T>>(
        data: dataList,
        error: json['error'] ?? json['message'],
        statusCode: json['statusCode'] ?? 200,
        success: json['success'] ?? true,
      );
    } else {
      return ApiResponse<List<T>>(
        data: [],
        error: json['error'] ?? json['message'] ?? 'Invalid data format',
        statusCode: json['statusCode'] ?? 200,
        success: false,
      );
    }
  }

  // Создание из HTTP ответа с одним объектом
  static ApiResponse<T> fromResponse<T>(
      http.Response response,
      T Function(Map<String, dynamic>) fromJson,
      ) {
    final json = response.body.isNotEmpty
        ? Map<String, dynamic>.from(jsonDecode(response.body))
        : <String, dynamic>{};

    return ApiResponse<T>(
      data: json['data'] != null ? fromJson(json['data']) : null,
      error: json['error'] ?? json['message'],
      statusCode: response.statusCode,
      success: response.statusCode >= 200 && response.statusCode < 300,
    );
  }

  // Создание из HTTP ответа со списком объектов
  static ApiResponse<List<T>> fromResponseList<T>(
      http.Response response,
      T Function(Map<String, dynamic>) fromJson,
      ) {
    final json = response.body.isNotEmpty
        ? Map<String, dynamic>.from(jsonDecode(response.body))
        : <String, dynamic>{};

    if (json['data'] is List) {
      final dataList = (json['data'] as List)
          .map((item) => fromJson(item))
          .toList();

      return ApiResponse<List<T>>(
        data: dataList,
        error: json['error'] ?? json['message'],
        statusCode: response.statusCode,
        success: response.statusCode >= 200 && response.statusCode < 300,
      );
    } else {
      return ApiResponse<List<T>>(
        data: [],
        error: json['error'] ?? json['message'] ?? 'Invalid data format',
        statusCode: response.statusCode,
        success: false,
      );
    }
  }

  // Проверка успешности ответа
  bool get isSuccess => success && data != null;

  // Проверка наличия ошибки
  bool get hasError => error != null && error!.isNotEmpty;

  // Получение сообщения об ошибке (если есть)
  String get errorMessage => error ?? 'Unknown error';

  @override
  String toString() {
    return 'ApiResponse{success: $success, statusCode: $statusCode, error: $error, data: $data}';
  }
}