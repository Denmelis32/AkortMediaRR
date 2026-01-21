// lib/core/models/api_response.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiResponse<T> {
  final T? data;
  final String? error;
  final int statusCode;
  final bool success;
  final String? message;
  final int? total;

  ApiResponse({
    this.data,
    this.error,
    required this.statusCode,
    required this.success,
    this.message,
    this.total,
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
      message: json['message'],
      total: json['total']?.toInt(),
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
        message: json['message'],
        total: json['total']?.toInt(),
      );
    } else if (json['data'] is Map && json['data']['projects'] is List) {
      // Для формата с проектами
      final dataList = (json['data']['projects'] as List)
          .map((item) => fromJson(item))
          .toList();
      return ApiResponse<List<T>>(
        data: dataList,
        error: json['error'] ?? json['message'],
        statusCode: json['statusCode'] ?? 200,
        success: json['success'] ?? true,
        message: json['message'],
        total: json['data']['pagination']?['total']?.toInt() ?? dataList.length,
      );
    } else if (json['data'] is Map && json['data']['types'] is List) {
      // Для формата с типами проектов
      final dataList = (json['data']['types'] as List)
          .map((item) => fromJson(item))
          .toList();
      return ApiResponse<List<T>>(
        data: dataList,
        error: json['error'] ?? json['message'],
        statusCode: json['statusCode'] ?? 200,
        success: json['success'] ?? true,
        message: json['message'],
        total: dataList.length,
      );
    } else if (json['data'] is Map && json['data']['categories'] is List) {
      // Для формата с категориями
      final dataList = (json['data']['categories'] as List)
          .map((item) => fromJson(item))
          .toList();
      return ApiResponse<List<T>>(
        data: dataList,
        error: json['error'] ?? json['message'],
        statusCode: json['statusCode'] ?? 200,
        success: json['success'] ?? true,
        message: json['message'],
        total: dataList.length,
      );
    } else {
      return ApiResponse<List<T>>(
        data: [],
        error: json['error'] ?? json['message'] ?? 'Invalid data format',
        statusCode: json['statusCode'] ?? 200,
        success: false,
        message: json['message'],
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
      message: json['message'],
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
        message: json['message'],
      );
    } else if (json['data'] is Map && json['data']['projects'] is List) {
      // Для формата с проектами
      final dataList = (json['data']['projects'] as List)
          .map((item) => fromJson(item))
          .toList();

      return ApiResponse<List<T>>(
        data: dataList,
        error: json['error'] ?? json['message'],
        statusCode: response.statusCode,
        success: response.statusCode >= 200 && response.statusCode < 300,
        message: json['message'],
      );
    } else if (json['data'] is Map && json['data']['types'] is List) {
      // Для формата с типами проектов
      final dataList = (json['data']['types'] as List)
          .map((item) => fromJson(item))
          .toList();

      return ApiResponse<List<T>>(
        data: dataList,
        error: json['error'] ?? json['message'],
        statusCode: response.statusCode,
        success: response.statusCode >= 200 && response.statusCode < 300,
        message: json['message'],
      );
    } else if (json['data'] is Map && json['data']['categories'] is List) {
      // Для формата с категориями
      final dataList = (json['data']['categories'] as List)
          .map((item) => fromJson(item))
          .toList();

      return ApiResponse<List<T>>(
        data: dataList,
        error: json['error'] ?? json['message'],
        statusCode: response.statusCode,
        success: response.statusCode >= 200 && response.statusCode < 300,
        message: json['message'],
      );
    } else {
      return ApiResponse<List<T>>(
        data: [],
        error: json['error'] ?? json['message'] ?? 'Invalid data format',
        statusCode: response.statusCode,
        success: false,
        message: json['message'],
      );
    }
  }

  // Проверка успешности ответа
  bool get isSuccess => success && data != null;

  // Проверка наличия ошибки
  bool get hasError => error != null && error!.isNotEmpty;

  // Получение сообщения об ошибке (если есть)
  String get errorMessage => error ?? message ?? 'Unknown error';

  // Геттер для получения списка проектов (специально для проектов)
  List<T> get projectsList {
    if (data is List) {
      return data as List<T>;
    } else if (data is Map && (data as Map)['projects'] is List) {
      return ((data as Map)['projects'] as List).cast<T>();
    }
    return [];
  }

  @override
  String toString() {
    return 'ApiResponse{success: $success, statusCode: $statusCode, error: $error, data: $data}';
  }
}