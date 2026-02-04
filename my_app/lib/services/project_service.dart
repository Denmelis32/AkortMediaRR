// lib/services/project_service.dart

import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:my_app/core/api/api_service_auth.dart';
import 'package:my_app/core/models/api_response.dart';
import '../core/models/project_models/project.dart';

class ProjectService {
  static final ProjectService _instance = ProjectService._internal();

  factory ProjectService() => _instance;

  final ApiServiceAuth _authService = ApiServiceAuth();
  late Dio _dio;

  static const String _baseUrl =
      'https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net';

  ProjectService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
  }

  // 🎯 Получить список проектов
  Future<ApiResponse<List<Project>>> getProjects({
    int page = 1,
    int limit = 20,
    String? typeId,
    int? categoryId,
    String? status = 'active',
    String? search,
    String sortBy = 'created_at',
    String sortOrder = 'desc',
  }) async {
    try {
      final token = await _authService.getToken();

      final options = Options(
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );

      final response = await _dio.get(
        '/projects',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (status != null) 'status': status,
          'sort_by': sortBy,
          'sort_order': sortOrder,
          if (typeId != null) 'type_id': typeId,
          if (categoryId != null) 'category_id': categoryId,
          if (search != null && search.isNotEmpty) 'search': search,
        },
        options: options,
      );

      return ApiResponse.fromDioResponseList(response, Project.fromJson);
    } catch (e) {
      print('Error getting projects: $e');

      String errorMessage = 'Network error';
      int statusCode = 500;

      if (e is DioException) {
        errorMessage =
            e.response?.data?['error']?.toString() ??
            e.response?.data?['message']?.toString() ??
            e.message ??
            'Dio error';
        statusCode = e.response?.statusCode ?? 500;
      }

      return ApiResponse<List<Project>>(
        data: [],
        error: errorMessage,
        statusCode: statusCode,
        success: false,
      );
    }
  }

  // 🎯 Получить проект по slug
  Future<ApiResponse<Project>> getProject(String slug) async {
    try {
      final token = await _authService.getToken();

      final options = Options(
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );

      final encodedSlug = Uri.encodeComponent(slug);
      final response = await _dio.get(
        '/projects/$encodedSlug',
        options: options,
      );

      return ApiResponse.fromDioResponse(response, Project.fromJson);
    } catch (e) {
      print('Error getting project: $e');

      String errorMessage = 'Network error';
      int statusCode = 500;

      if (e is DioException) {
        errorMessage =
            e.response?.data?['error']?.toString() ??
            e.response?.data?['message']?.toString() ??
            e.message ??
            'Dio error';
        statusCode = e.response?.statusCode ?? 500;
      }

      return ApiResponse<Project>(
        data: null,
        error: errorMessage,
        statusCode: statusCode,
        success: false,
      );
    }
  }

  // 🎯 Создать проект
  Future<ApiResponse<Map<String, dynamic>>> createProject({
    required String title,
    required String typeId,
    String? shortDescription,
    String? fullDescription,
    String? posterUrl,
    String? coverUrl,
    String? websiteUrl,
    DateTime? releaseDate,
    String? platform,
    String? developer,
    String? publisher,
    int? duration,
    String? fileSize,
    String? language,
    String? ageRating,
    double? price,
    bool? isFree,
    List<int>? categories,
    List<Map<String, dynamic>>? media,
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        return ApiResponse<Map<String, dynamic>>(
          data: null,
          error: 'Authentication required',
          statusCode: 401,
          success: false,
        );
      }

      final options = Options(headers: {'Authorization': 'Bearer $token'});

      final data = {
        'title': title,
        'type_id': typeId,
        if (shortDescription != null && shortDescription.isNotEmpty)
          'short_description': shortDescription,
        if (fullDescription != null && fullDescription.isNotEmpty)
          'full_description': fullDescription,
        if (posterUrl != null && posterUrl.isNotEmpty) 'poster_url': posterUrl,
        if (coverUrl != null && coverUrl.isNotEmpty) 'cover_url': coverUrl,
        if (websiteUrl != null && websiteUrl.isNotEmpty)
          'website_url': websiteUrl,
        if (releaseDate != null)
          'release_date': releaseDate.toIso8601String().split('T').first,
        if (platform != null && platform.isNotEmpty) 'platform': platform,
        if (developer != null && developer.isNotEmpty) 'developer': developer,
        if (publisher != null && publisher.isNotEmpty) 'publisher': publisher,
        if (duration != null) 'duration': duration,
        if (fileSize != null && fileSize.isNotEmpty) 'file_size': fileSize,
        if (language != null && language.isNotEmpty) 'language': language,
        if (ageRating != null && ageRating.isNotEmpty) 'age_rating': ageRating,
        if (price != null) 'price': price,
        if (isFree != null) 'is_free': isFree,
        if (categories != null && categories.isNotEmpty)
          'categories': categories,
        if (media != null && media.isNotEmpty) 'media': media,
      };

      print('Creating project with data: $data');

      final response = await _dio.post(
        '/projects',
        data: data,
        options: options,
      );

      print('Create project response: ${response.data}');

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return ApiResponse<Map<String, dynamic>>(
          data: response.data is Map
              ? Map<String, dynamic>.from(response.data as Map)
              : {'message': 'Project created successfully'},
          error: response.data?['error'] ?? response.data?['message'],
          statusCode: response.statusCode!,
          success: true,
        );
      } else {
        return ApiResponse<Map<String, dynamic>>(
          data: null,
          error:
              response.data?['error']?.toString() ??
              response.data?['message']?.toString() ??
              'HTTP ${response.statusCode}',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } catch (e) {
      print('Error creating project: $e');

      String errorMessage = 'Network error';
      int statusCode = 500;

      if (e is DioException) {
        errorMessage =
            e.response?.data?['error']?.toString() ??
            e.response?.data?['message']?.toString() ??
            e.message ??
            'Dio error';
        statusCode = e.response?.statusCode ?? 500;
      }

      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: errorMessage,
        statusCode: statusCode,
        success: false,
      );
    }
  }

  // 🎯 Оценить проект
  Future<ApiResponse<Map<String, dynamic>>> rateProject({
    required String slug,
    required int rating,
    String? reviewTitle,
    String? reviewText,
    String? pros,
    String? cons,
    bool? isRecommended,
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        return ApiResponse<Map<String, dynamic>>(
          data: null,
          error: 'Authentication required',
          statusCode: 401,
          success: false,
        );
      }

      final options = Options(headers: {'Authorization': 'Bearer $token'});

      final encodedSlug = Uri.encodeComponent(slug);
      final data = {
        'rating': rating,
        if (reviewTitle != null && reviewTitle.isNotEmpty)
          'review_title': reviewTitle,
        if (reviewText != null && reviewText.isNotEmpty)
          'review_text': reviewText,
        if (pros != null && pros.isNotEmpty) 'pros': pros,
        if (cons != null && cons.isNotEmpty) 'cons': cons,
        if (isRecommended != null) 'is_recommended': isRecommended,
      };

      final response = await _dio.post(
        '/projects/$encodedSlug/rate',
        data: data,
        options: options,
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return ApiResponse<Map<String, dynamic>>(
          data: response.data is Map
              ? Map<String, dynamic>.from(response.data as Map)
              : {'message': 'Rating submitted successfully'},
          error: response.data?['error'] ?? response.data?['message'],
          statusCode: response.statusCode!,
          success: true,
        );
      } else {
        return ApiResponse<Map<String, dynamic>>(
          data: null,
          error:
              response.data?['error']?.toString() ??
              response.data?['message']?.toString() ??
              'HTTP ${response.statusCode}',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } catch (e) {
      print('Error rating project: $e');

      String errorMessage = 'Network error';
      int statusCode = 500;

      if (e is DioException) {
        errorMessage =
            e.response?.data?['error']?.toString() ??
            e.response?.data?['message']?.toString() ??
            e.message ??
            'Dio error';
        statusCode = e.response?.statusCode ?? 500;
      }

      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: errorMessage,
        statusCode: statusCode,
        success: false,
      );
    }
  }

  // 🎯 Получить типы проектов
  Future<ApiResponse<List<ProjectType>>> getProjectTypes() async {
    try {
      final token = await _authService.getToken();

      final options = Options(
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );

      final response = await _dio.get('/project-types', options: options);

      return ApiResponse.fromDioResponseList(response, ProjectType.fromJson);
    } catch (e) {
      print('Error getting project types: $e');

      String errorMessage = 'Network error';
      int statusCode = 500;

      if (e is DioException) {
        errorMessage =
            e.response?.data?['error']?.toString() ??
            e.response?.data?['message']?.toString() ??
            e.message ??
            'Dio error';
        statusCode = e.response?.statusCode ?? 500;
      }

      return ApiResponse<List<ProjectType>>(
        data: [],
        error: errorMessage,
        statusCode: statusCode,
        success: false,
      );
    }
  }

  // 🎯 Получить категории
  Future<ApiResponse<List<ProjectCategory>>> getCategories() async {
    try {
      final token = await _authService.getToken();

      final options = Options(
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );

      final response = await _dio.get('/categories', options: options);

      return ApiResponse.fromDioResponseList(
        response,
        ProjectCategory.fromJson,
      );
    } catch (e) {
      print('Error getting categories: $e');

      String errorMessage = 'Network error';
      int statusCode = 500;

      if (e is DioException) {
        errorMessage =
            e.response?.data?['error']?.toString() ??
            e.response?.data?['message']?.toString() ??
            e.message ??
            'Dio error';
        statusCode = e.response?.statusCode ?? 500;
      }

      return ApiResponse<List<ProjectCategory>>(
        data: [],
        error: errorMessage,
        statusCode: statusCode,
        success: false,
      );
    }
  }

  // 🎯 Обновить проект
  Future<ApiResponse<Map<String, dynamic>>> updateProject({
    required String slug,
    String? title,
    String? typeId,
    String? shortDescription,
    String? fullDescription,
    String? posterUrl,
    String? coverUrl,
    String? websiteUrl,
    DateTime? releaseDate,
    String? platform,
    String? developer,
    String? publisher,
    int? duration,
    String? fileSize,
    String? language,
    String? ageRating,
    double? price,
    bool? isFree,
    List<int>? categories,
    List<Map<String, dynamic>>? media,
    String? status,
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        return ApiResponse<Map<String, dynamic>>(
          data: null,
          error: 'Authentication required',
          statusCode: 401,
          success: false,
        );
      }

      final options = Options(headers: {'Authorization': 'Bearer $token'});

      final encodedSlug = Uri.encodeComponent(slug);
      final data = {
        if (title != null) 'title': title,
        if (typeId != null) 'type_id': typeId,
        if (shortDescription != null) 'short_description': shortDescription,
        if (fullDescription != null) 'full_description': fullDescription,
        if (posterUrl != null) 'poster_url': posterUrl,
        if (coverUrl != null) 'cover_url': coverUrl,
        if (websiteUrl != null) 'website_url': websiteUrl,
        if (releaseDate != null)
          'release_date': releaseDate.toIso8601String().split('T').first,
        if (platform != null) 'platform': platform,
        if (developer != null) 'developer': developer,
        if (publisher != null) 'publisher': publisher,
        if (duration != null) 'duration': duration,
        if (fileSize != null) 'file_size': fileSize,
        if (language != null) 'language': language,
        if (ageRating != null) 'age_rating': ageRating,
        if (price != null) 'price': price,
        if (isFree != null) 'is_free': isFree,
        if (categories != null) 'categories': categories,
        if (media != null) 'media': media,
        if (status != null) 'status': status,
      };

      final response = await _dio.put(
        '/projects/$encodedSlug',
        data: data,
        options: options,
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return ApiResponse<Map<String, dynamic>>(
          data: response.data is Map
              ? Map<String, dynamic>.from(response.data as Map)
              : {'message': 'Project updated successfully'},
          error: response.data?['error'] ?? response.data?['message'],
          statusCode: response.statusCode!,
          success: true,
        );
      } else {
        return ApiResponse<Map<String, dynamic>>(
          data: null,
          error:
              response.data?['error']?.toString() ??
              response.data?['message']?.toString() ??
              'HTTP ${response.statusCode}',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } catch (e) {
      print('Error updating project: $e');

      String errorMessage = 'Network error';
      int statusCode = 500;

      if (e is DioException) {
        errorMessage =
            e.response?.data?['error']?.toString() ??
            e.response?.data?['message']?.toString() ??
            e.message ??
            'Dio error';
        statusCode = e.response?.statusCode ?? 500;
      }

      return ApiResponse<Map<String, dynamic>>(
        data: null,
        error: errorMessage,
        statusCode: statusCode,
        success: false,
      );
    }
  }

  // 🎯 Удалить проект
  Future<ApiResponse<bool>> deleteProject(String slug) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        return ApiResponse<bool>(
          data: false,
          error: 'Authentication required',
          statusCode: 401,
          success: false,
        );
      }

      final options = Options(headers: {'Authorization': 'Bearer $token'});

      final encodedSlug = Uri.encodeComponent(slug);
      final response = await _dio.delete(
        '/projects/$encodedSlug',
        options: options,
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return ApiResponse<bool>(
          data: true,
          error: response.data?['error'] ?? response.data?['message'],
          statusCode: response.statusCode!,
          success: true,
        );
      } else {
        return ApiResponse<bool>(
          data: false,
          error:
              response.data?['error']?.toString() ??
              response.data?['message']?.toString() ??
              'HTTP ${response.statusCode}',
          statusCode: response.statusCode ?? 500,
          success: false,
        );
      }
    } catch (e) {
      print('Error deleting project: $e');

      String errorMessage = 'Network error';
      int statusCode = 500;

      if (e is DioException) {
        errorMessage =
            e.response?.data?['error']?.toString() ??
            e.response?.data?['message']?.toString() ??
            e.message ??
            'Dio error';
        statusCode = e.response?.statusCode ?? 500;
      }

      return ApiResponse<bool>(
        data: false,
        error: errorMessage,
        statusCode: statusCode,
        success: false,
      );
    }
  }
}
