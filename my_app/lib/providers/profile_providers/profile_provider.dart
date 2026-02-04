// lib/providers/profile_provider.dart
import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../core/api/api_service_profile.dart';
import '../../core/models/model_parser.dart';
import '../../core/models/user_model.dart';
import '../../core/utils/storage_manager.dart';

// Состояния профиля
enum ProfileState {
  initial,
  loading,
  loaded,
  updating,
  avatarUploading,
  error,
  passwordChanging,
  deleting,
}

// Типы ошибок профиля
enum ProfileErrorType {
  network,
  validation,
  server,
  unauthorized,
  notFound,
  unknown,
}

class ProfileError {
  final ProfileErrorType type;
  final String message;
  final int? statusCode;
  final List<String>? validationErrors;

  ProfileError({
    required this.type,
    required this.message,
    this.statusCode,
    this.validationErrors,
  });

  @override
  String toString() => 'ProfileError($type): $message';
}

class ProfileProvider extends ChangeNotifier {
  final ApiServiceProfile _api = ApiServiceProfile();
  final StorageManager _storage = StorageManager();
  final Connectivity _connectivity = Connectivity();
  final ImagePicker _imagePicker = ImagePicker();

  ProfileState _state = ProfileState.initial;
  User? _user;
  ProfileError? _error;
  bool _isOnline = true;
  bool _isInitialized = false;

  // Геттеры
  ProfileState get state => _state;

  User? get user => _user;

  ProfileError? get error => _error;

  bool get isLoading =>
      _state == ProfileState.loading || _state == ProfileState.updating;

  bool get isAvatarUploading => _state == ProfileState.avatarUploading;

  bool get isPasswordChanging => _state == ProfileState.passwordChanging;

  bool get isDeleting => _state == ProfileState.deleting;

  bool get isOnline => _isOnline;

  bool get hasError => _error != null;

  bool get hasData => _user != null;

  // ✅ БЕЗОПАСНАЯ ИНИЦИАЛИЗАЦИЯ
  ProfileProvider() {
    // Отложенная инициализация, чтобы избежать проблем с BuildContext
    Future.microtask(() => _init());
  }

  Future<void> _init() async {
    if (_isInitialized) return;

    print('🔄 Initializing ProfileProvider...');

    try {
      // Инициализация подключения
      _initConnectivity();

      // Загружаем сохраненного пользователя
      await _loadStoredUser();

      _isInitialized = true;
      print('✅ ProfileProvider initialized');
    } catch (e) {
      print('❌ Error initializing ProfileProvider: $e');
      _setError(
        ProfileError(
          type: ProfileErrorType.unknown,
          message: 'Ошибка инициализации',
        ),
      );
    }
  }

  Future<void> _initConnectivity() async {
    try {
      // Проверяем начальное состояние подключения
      final connectivityResult = await _connectivity.checkConnectivity();
      _isOnline = connectivityResult != ConnectivityResult.none;

      // Слушаем изменения подключения
      _connectivity.onConnectivityChanged.listen((result) {
        _isOnline = result != ConnectivityResult.none;
        print('🌐 Profile connectivity changed: $_isOnline');
        _safeNotifyListeners();
      });
    } catch (e) {
      print('❌ Profile connectivity check error: $e');
    }
  }

  Future<void> _loadStoredUser() async {
    try {
      final userJson = await _storage.getUser();
      if (userJson != null) {
        _user = ModelParser.parseUser(userJson);
        _state = ProfileState.loaded;
        print('👤 Profile: User loaded from storage');
      }
    } catch (e) {
      print('❌ Error loading stored user: $e');
    }
  }

  // ========== ОСНОВНЫЕ МЕТОДЫ ПРОФИЛЯ ==========

  /// Загрузить профиль пользователя с сервера
  Future<Map<String, dynamic>> loadProfile({bool forceRefresh = false}) async {
    if (!_isOnline && !forceRefresh) {
      if (_user != null) {
        return {
          'success': true,
          'message': 'Используются локальные данные',
          'user': _user,
        };
      }
      return {'success': false, 'error': 'Нет подключения к интернету'};
    }

    _setState(ProfileState.loading);

    try {
      final response = await _api.getProfile();

      if (response['success'] == true) {
        final userData = response['data']?['user'] as Map<String, dynamic>?;

        if (userData != null) {
          // Обновляем пользователя
          _user = ModelParser.parseUser(userData);

          // Сохраняем локально
          await _storage.saveUser(_user!.toJson());

          _setState(ProfileState.loaded);

          print('✅ Profile loaded successfully');
          return {
            'success': true,
            'user': _user,
            'message': 'Профиль загружен',
          };
        } else {
          _setError(
            ProfileError(
              type: ProfileErrorType.server,
              message: 'Неверный формат ответа',
              statusCode: response['statusCode'],
            ),
          );
          return {'success': false, 'error': 'Неверный формат ответа сервера'};
        }
      } else {
        // Обработка ошибок API
        _handleApiError(response);
        return {
          'success': false,
          'error': response['error'] ?? 'Ошибка загрузки профиля',
          'statusCode': response['statusCode'],
        };
      }
    } catch (e) {
      print('❌ Error loading profile: $e');
      _setError(
        ProfileError(
          type: ProfileErrorType.unknown,
          message: 'Ошибка загрузки профиля: $e',
        ),
      );
      return {'success': false, 'error': 'Ошибка загрузки профиля'};
    }
  }

  /// Обновить профиль пользователя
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
    if (!_isOnline) {
      return {'success': false, 'error': 'Нет подключения к интернету'};
    }

    _setState(ProfileState.updating);

    try {
      final response = await _api.updateProfile(
        username: username,
        email: email,
        firstName: firstName,
        lastName: lastName,
        phone: phone,
        countryCode: countryCode,
        timezone: timezone,
        dateOfBirth: dateOfBirth,
      );

      if (response['success'] == true) {
        // Обновляем локального пользователя
        final updatedUser = _user?.copyWith(
          username: username ?? _user?.username,
          email: email ?? _user?.email,
          firstName: firstName ?? _user?.firstName,
          lastName: lastName ?? _user?.lastName,
          phone: phone ?? _user?.phone,
        );

        if (updatedUser != null) {
          _user = updatedUser;
          await _storage.saveUser(updatedUser.toJson());
        }

        _setState(ProfileState.loaded);

        print('✅ Profile updated successfully');
        return {
          'success': true,
          'message': 'Профиль успешно обновлен',
          'user': _user,
        };
      } else {
        // Обработка ошибок валидации
        if (response['statusCode'] == 400 &&
            response['validation_errors'] != null) {
          final errors = List<String>.from(
            response['validation_errors'] as List,
          );
          _setError(
            ProfileError(
              type: ProfileErrorType.validation,
              message: 'Ошибки валидации',
              statusCode: 400,
              validationErrors: errors,
            ),
          );
          return {
            'success': false,
            'error': 'Ошибки валидации',
            'validation_errors': errors,
          };
        } else {
          _handleApiError(response);
          return {
            'success': false,
            'error': response['error'] ?? 'Ошибка обновления профиля',
          };
        }
      }
    } catch (e) {
      print('❌ Error updating profile: $e');
      _setError(
        ProfileError(
          type: ProfileErrorType.unknown,
          message: 'Ошибка обновления профиля: $e',
        ),
      );
      return {'success': false, 'error': 'Ошибка обновления профиля'};
    }
  }

  /// Смена пароля
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (!_isOnline) {
      return {'success': false, 'error': 'Нет подключения к интернету'};
    }

    _setState(ProfileState.passwordChanging);

    try {
      final response = await _api.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );

      _setState(ProfileState.loaded);

      if (response['success'] == true) {
        print('✅ Password changed successfully');
        return {'success': true, 'message': 'Пароль успешно изменен'};
      } else {
        _handleApiError(response);
        return {
          'success': false,
          'error': response['error'] ?? 'Ошибка смены пароля',
        };
      }
    } catch (e) {
      print('❌ Error changing password: $e');
      _setState(ProfileState.loaded);
      return {'success': false, 'error': 'Ошибка смены пароля'};
    }
  }

  /// Загрузить аватар из галереи
  Future<Map<String, dynamic>> pickAndUploadAvatar() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 800,
        maxHeight: 800,
      );

      if (pickedFile != null) {
        return await uploadAvatarFile(pickedFile.path);
      }

      return {'success': false, 'error': 'Изображение не выбрано'};
    } catch (e) {
      print('❌ Error picking image: $e');
      return {'success': false, 'error': 'Ошибка выбора изображения'};
    }
  }

  /// Загрузить аватар с камеры
  Future<Map<String, dynamic>> takeAndUploadPhoto() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 800,
        maxHeight: 800,
      );

      if (pickedFile != null) {
        return await uploadAvatarFile(pickedFile.path);
      }

      return {'success': false, 'error': 'Фото не сделано'};
    } catch (e) {
      print('❌ Error taking photo: $e');
      return {'success': false, 'error': 'Ошибка камеры'};
    }
  }

  /// Загрузить файл аватара
  Future<Map<String, dynamic>> uploadAvatarFile(String filePath) async {
    if (!_isOnline) {
      return {'success': false, 'error': 'Нет подключения к интернету'};
    }

    _setState(ProfileState.avatarUploading);

    try {
      final bytes = await File(filePath).readAsBytes();
      final base64Image = base64Encode(bytes);

      // Определяем MIME тип
      String mimeType = 'image/jpeg';
      if (filePath.toLowerCase().endsWith('.png')) {
        mimeType = 'image/png';
      } else if (filePath.toLowerCase().endsWith('.gif')) {
        mimeType = 'image/gif';
      } else if (filePath.toLowerCase().endsWith('.webp')) {
        mimeType = 'image/webp';
      }

      final dataUri = 'data:$mimeType;base64,$base64Image';

      final response = await _api.uploadAvatarBase64(dataUri);

      _setState(ProfileState.loaded);

      if (response['success'] == true) {
        // Обновляем аватар пользователя
        final avatarUrl = response['data']?['avatar_url'] as String?;
        if (avatarUrl != null && _user != null) {
          _user = _user!.copyWith(avatarUrl: avatarUrl);
          await _storage.saveUser(_user!.toJson());
          _safeNotifyListeners();
        }

        print('✅ Avatar uploaded successfully');
        return {
          'success': true,
          'message': 'Аватар успешно загружен',
          'avatar_url': avatarUrl,
        };
      } else {
        _handleApiError(response);
        return {
          'success': false,
          'error': response['error'] ?? 'Ошибка загрузки аватара',
        };
      }
    } catch (e) {
      print('❌ Error uploading avatar: $e');
      _setState(ProfileState.loaded);
      return {'success': false, 'error': 'Ошибка загрузки аватара: $e'};
    }
  }

  /// Установить URL аватара
  Future<Map<String, dynamic>> setAvatarUrl(String avatarUrl) async {
    if (!_isOnline) {
      return {'success': false, 'error': 'Нет подключения к интернету'};
    }

    _setState(ProfileState.avatarUploading);

    try {
      final response = await _api.setAvatarUrl(avatarUrl);

      _setState(ProfileState.loaded);

      if (response['success'] == true) {
        // Обновляем аватар пользователя
        final newAvatarUrl = response['data']?['avatar_url'] as String?;
        if (newAvatarUrl != null && _user != null) {
          _user = _user!.copyWith(avatarUrl: newAvatarUrl);
          await _storage.saveUser(_user!.toJson());
          _safeNotifyListeners();
        }

        print('✅ Avatar URL set successfully');
        return {
          'success': true,
          'message': 'Аватар установлен',
          'avatar_url': newAvatarUrl,
        };
      } else {
        _handleApiError(response);
        return {
          'success': false,
          'error': response['error'] ?? 'Ошибка установки аватара',
        };
      }
    } catch (e) {
      print('❌ Error setting avatar URL: $e');
      _setState(ProfileState.loaded);
      return {'success': false, 'error': 'Ошибка установки аватара'};
    }
  }

  /// Удалить аватар
  Future<Map<String, dynamic>> deleteAvatar() async {
    if (!_isOnline) {
      return {'success': false, 'error': 'Нет подключения к интернету'};
    }

    _setState(ProfileState.avatarUploading);

    try {
      final response = await _api.deleteAvatar();

      _setState(ProfileState.loaded);

      if (response['success'] == true) {
        // Удаляем аватар у пользователя
        if (_user != null) {
          _user = _user!.copyWith(avatarUrl: null);
          await _storage.saveUser(_user!.toJson());
          _safeNotifyListeners();
        }

        print('✅ Avatar deleted successfully');
        return {'success': true, 'message': 'Аватар удален'};
      } else {
        _handleApiError(response);
        return {
          'success': false,
          'error': response['error'] ?? 'Ошибка удаления аватара',
        };
      }
    } catch (e) {
      print('❌ Error deleting avatar: $e');
      _setState(ProfileState.loaded);
      return {'success': false, 'error': 'Ошибка удаления аватара'};
    }
  }

  /// Получить URL для прямой загрузки аватара
  Future<Map<String, dynamic>> getAvatarUploadUrl() async {
    if (!_isOnline) {
      return {'success': false, 'error': 'Нет подключения к интернету'};
    }

    try {
      final response = await _api.getAvatarUploadUrl();

      if (response['success'] == true) {
        final data = response['data'] as Map<String, dynamic>?;
        return {
          'success': true,
          'upload_url': data?['upload_url'],
          'public_url': data?['public_url'],
          'filename': data?['filename'],
          'expires_in': data?['expires_in'],
        };
      } else {
        _handleApiError(response);
        return {
          'success': false,
          'error': response['error'] ?? 'Ошибка получения URL',
        };
      }
    } catch (e) {
      print('❌ Error getting upload URL: $e');
      return {'success': false, 'error': 'Ошибка получения URL для загрузки'};
    }
  }

  /// Удалить профиль (деактивация)
  Future<Map<String, dynamic>> deleteProfile({String? password}) async {
    if (!_isOnline) {
      return {'success': false, 'error': 'Нет подключения к интернету'};
    }

    _setState(ProfileState.deleting);

    try {
      final response = await _api.deleteProfile(password: password);

      _setState(ProfileState.initial);

      if (response['success'] == true) {
        // Очищаем данные
        _user = null;
        await _storage.clearAll();
        _safeNotifyListeners();

        print('✅ Profile deleted successfully');
        return {'success': true, 'message': 'Профиль успешно удален'};
      } else {
        _setState(ProfileState.loaded);
        _handleApiError(response);
        return {
          'success': false,
          'error': response['error'] ?? 'Ошибка удаления профиля',
        };
      }
    } catch (e) {
      print('❌ Error deleting profile: $e');
      _setState(ProfileState.loaded);
      return {'success': false, 'error': 'Ошибка удаления профиля'};
    }
  }

  /// Обновить локального пользователя
  Future<void> refreshUser() async {
    final userJson = await _storage.getUser();
    if (userJson != null) {
      _user = ModelParser.parseUser(userJson);
      _safeNotifyListeners();
    }
  }

  // ========== ОБРАБОТКА ОШИБОК ==========

  void _handleApiError(Map<String, dynamic> response) {
    final errorMessage = response['error']?.toString() ?? 'Ошибка сервера';
    final statusCode = response['statusCode'] as int?;

    ProfileErrorType errorType;

    switch (statusCode) {
      case 401:
        errorType = ProfileErrorType.unauthorized;
        break;
      case 404:
        errorType = ProfileErrorType.notFound;
        break;
      case 400:
        errorType = ProfileErrorType.validation;
        break;
      case 500:
        errorType = ProfileErrorType.server;
        break;
      default:
        errorType = ProfileErrorType.unknown;
    }

    _setError(
      ProfileError(
        type: errorType,
        message: errorMessage,
        statusCode: statusCode,
        validationErrors: response['validation_errors'] as List<String>?,
      ),
    );
  }

  void _setError(ProfileError error) {
    _error = error;
    _state = ProfileState.error;
    print('❌ Profile error: ${error.message} (${error.statusCode})');
    _safeNotifyListeners();
  }

  void clearError() {
    _error = null;
    if (_state == ProfileState.error) {
      _state = ProfileState.loaded;
    }
    _safeNotifyListeners();
  }

  // ========== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ==========

  void _setState(ProfileState newState) {
    _state = newState;
    _safeNotifyListeners();
  }

  void _safeNotifyListeners() {
    if (WidgetsBinding.instance.lifecycleState != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }

  /// Проверяет валидность данных пользователя
  bool validateUserData({String? username, String? email, String? phone}) {
    // Проверка email
    if (email != null && email.isNotEmpty) {
      final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      );
      if (!emailRegex.hasMatch(email)) {
        _setError(
          ProfileError(
            type: ProfileErrorType.validation,
            message: 'Неверный формат email',
          ),
        );
        return false;
      }
    }

    // Проверка username
    if (username != null && username.isNotEmpty) {
      if (username.length < 3 || username.length > 50) {
        _setError(
          ProfileError(
            type: ProfileErrorType.validation,
            message: 'Имя пользователя должно быть от 3 до 50 символов',
          ),
        );
        return false;
      }
    }

    // Проверка телефона
    if (phone != null && phone.isNotEmpty) {
      final phoneRegex = RegExp(r'^[\d\s\-\+\(\)]{10,20}$');
      if (!phoneRegex.hasMatch(phone)) {
        _setError(
          ProfileError(
            type: ProfileErrorType.validation,
            message: 'Неверный формат телефона',
          ),
        );
        return false;
      }
    }

    return true;
  }

  /// Обновляет пользователя извне (например, из AuthProvider)
  void updateUserFromAuth(User user) {
    _user = user;
    _state = ProfileState.loaded;
    _safeNotifyListeners();
  }

  @override
  void dispose() {
    _connectivity.onConnectivityChanged.drain();
    super.dispose();
  }
}
