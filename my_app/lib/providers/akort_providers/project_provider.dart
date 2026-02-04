import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:my_app/core/utils/storage_manager.dart';
import '../../core/models/project_models/project.dart';
import '../../services/project_service.dart';

class ProjectProvider extends ChangeNotifier {
  final ProjectService _projectService = ProjectService();
  final StorageManager _storageManager = StorageManager();

  // Данные
  List<Project> _projects = [];
  List<Project> _myProjects = [];
  List<ProjectType> _projectTypes = [];
  List<ProjectCategory> _categories = [];
  List<Project> _filteredProjects = [];

  // Состояние
  bool _isLoading = false;
  String _error = '';
  int _selectedCategory = 0;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchTimer;

  // Пагинация
  int _currentPage = 1;
  bool _hasMore = true;
  int _totalProjects = 0;
  int _totalPages = 1;

  // Геттеры
  List<Project> get projects => _filteredProjects;

  List<Project> get myProjects => _myProjects;

  List<ProjectType> get projectTypes => _projectTypes;

  List<ProjectCategory> get categories => _categories;

  bool get isLoading => _isLoading;

  String get error => _error;

  int get selectedCategory => _selectedCategory;

  String get searchQuery => _searchQuery;

  TextEditingController get searchController => _searchController;

  int get totalProjects => _totalProjects;

  int get totalPages => _totalPages;

  bool get hasMore => _hasMore;

  // 🎯 Инициализация
  Future<void> initialize() async {
    try {
      _isLoading = true;
      notifyListeners();

      // Загружаем все данные параллельно
      await Future.wait([loadProjects(), loadProjectTypes(), loadCategories()]);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Ошибка инициализации: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  // 🎯 Загрузить проекты
  Future<void> loadProjects({
    int page = 1,
    int limit = 20,
    bool reset = true,
    String? typeId, // Изменено на String?
    int? categoryId,
  }) async {
    try {
      if (reset) {
        _isLoading = true;
        _currentPage = 1;
        _hasMore = true;
        notifyListeners();
      }

      final response = await _projectService.getProjects(
        page: page,
        limit: limit,
        typeId: typeId, // Теперь String
        categoryId: categoryId,
      );

      if (response.success && response.data != null) {
        final newProjects = response.data!;

        if (reset || page == 1) {
          _projects = newProjects;
        } else {
          _projects.addAll(newProjects);
        }

        // Обновляем фильтрованные проекты
        _applyFilters();

        // Обновляем пагинацию
        if (response.meta?['pagination'] != null) {
          final pagination = response.meta!['pagination'];
          _totalProjects = pagination['total'] ?? 0;
          _totalPages = pagination['pages'] ?? 1;
          _hasMore = page < _totalPages;
        }

        _error = '';
      } else {
        _error = response.error ?? 'Не удалось загрузить проекты';
      }
    } catch (e) {
      _error = 'Ошибка загрузки проектов: $e';
      print('Error loading projects: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // 🎯 Загрузить больше проектов
  Future<void> loadMoreProjects() async {
    if (_isLoading || !_hasMore) return;

    try {
      _currentPage++;
      await loadProjects(page: _currentPage, reset: false);
    } catch (e) {
      print('Ошибка загрузки дополнительных проектов: $e');
      _currentPage--;
    }
  }

  // 🎯 Загрузить типы проектов
  Future<void> loadProjectTypes() async {
    try {
      final response = await _projectService.getProjectTypes();
      if (response.success) {
        _projectTypes = response.data ?? [];
      } else {
        _error = response.error ?? 'Не удалось загрузить типы проектов';
      }
    } catch (e) {
      _error = 'Ошибка загрузки типов проектов: $e';
    }
  }

  // 🎯 Загрузить категории
  Future<void> loadCategories() async {
    try {
      final response = await _projectService.getCategories();
      if (response.success) {
        _categories = response.data ?? [];
      } else {
        _error = response.error ?? 'Не удалось загрузить категории';
      }
    } catch (e) {
      _error = 'Ошибка загрузки категорий: $e';
    }
  }

  // 🎯 Создать проект
  Future<Map<String, dynamic>> createProject({
    required String title,
    required String typeId, // Изменено на String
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
      _isLoading = true;
      notifyListeners();

      final response = await _projectService.createProject(
        title: title,
        typeId: typeId,
        // Теперь String
        shortDescription: shortDescription,
        fullDescription: fullDescription,
        posterUrl: posterUrl,
        coverUrl: coverUrl,
        websiteUrl: websiteUrl,
        releaseDate: releaseDate,
        platform: platform,
        developer: developer,
        publisher: publisher,
        duration: duration,
        fileSize: fileSize,
        language: language,
        ageRating: ageRating,
        price: price,
        isFree: isFree,
        categories: categories,
        media: media,
      );

      if (response.success) {
        // Перезагружаем проекты
        await loadProjects(reset: true);

        return {
          'success': true,
          'message': 'Проект успешно создан',
          'data': response.data,
        };
      } else {
        return {
          'success': false,
          'error': response.error ?? 'Не удалось создать проект',
        };
      }
    } catch (e) {
      return {'success': false, 'error': 'Ошибка создания проекта: $e'};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // 🎯 Оценить проект
  Future<Map<String, dynamic>> rateProject({
    required String slug,
    required int rating,
    String? reviewTitle,
    String? reviewText,
    String? pros,
    String? cons,
    bool? isRecommended,
  }) async {
    try {
      final response = await _projectService.rateProject(
        slug: slug,
        rating: rating,
        reviewTitle: reviewTitle,
        reviewText: reviewText,
        pros: pros,
        cons: cons,
        isRecommended: isRecommended,
      );

      if (response.success) {
        // Обновляем проект в списке
        final index = _projects.indexWhere((p) => p.slug == slug);
        if (index != -1) {
          // Для обновления рейтинга нужно перезагрузить проект
          final projectResponse = await _projectService.getProject(slug);
          if (projectResponse.success && projectResponse.data != null) {
            _projects[index] = projectResponse.data!;
            _applyFilters();
            notifyListeners();
          }
        }

        return {
          'success': true,
          'message': response.error ?? 'Оценка добавлена',
          'data': response.data,
        };
      } else {
        return {
          'success': false,
          'error': response.error ?? 'Не удалось оценить проект',
        };
      }
    } catch (e) {
      return {'success': false, 'error': 'Ошибка оценки проекта: $e'};
    }
  }

  // 🎯 Получить проект по slug
  Future<Project?> getProjectBySlug(String slug) async {
    try {
      final response = await _projectService.getProject(slug);
      if (response.success) {
        return response.data;
      }
      _error = response.error ?? 'Проект не найден';
    } catch (e) {
      _error = 'Ошибка получения проекта: $e';
    }
    return null;
  }

  // 🎯 Поиск проектов с debounce
  void setSearchQuery(String query) {
    _searchQuery = query;

    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 500), () {
      _currentPage = 1;
      loadProjects(page: 1, reset: true);
    });
  }

  // 🎯 Установить категорию
  void setSelectedCategory(int index) {
    _selectedCategory = index;
    _currentPage = 1;

    // Получаем ID типа проекта для выбранной категории
    String? typeId;
    if (index > 0 && _projectTypes.isNotEmpty) {
      final categoryNames = [
        'Игры',
        'Фильмы',
        'Книги',
        'Музыка',
        'Приложения',
        'Сериалы',
      ];
      if (index - 1 < categoryNames.length) {
        final categoryName = categoryNames[index - 1];
        final type = _projectTypes.firstWhere(
          (t) => t.name.toLowerCase() == categoryName.toLowerCase(),
          orElse: () => ProjectType(id: '0', name: '', slug: ''),
        );
        if (type.id != '0') {
          typeId = type.id; // Используем String ID напрямую
        }
      }
    }

    loadProjects(page: 1, reset: true, typeId: typeId);
  }

  // 🎯 Очистить фильтры
  void clearFilters() {
    _selectedCategory = 0;
    _searchController.clear();
    _searchQuery = '';
    _searchTimer?.cancel();
    _currentPage = 1;
    loadProjects(page: 1, reset: true);
  }

  // 🎯 Применить фильтры
  void _applyFilters() {
    List<Project> filtered = List<Project>.from(_projects);

    // Фильтрация по поисковому запросу
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((project) {
        return project.title.toLowerCase().contains(query) ||
            project.shortDescription.toLowerCase().contains(query) ||
            (project.fullDescription?.toLowerCase().contains(query) ?? false) ||
            (project.developer?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    _filteredProjects = filtered;
  }

  // 🎯 Получить проект по ID
  Project? getProjectById(String id) {
    try {
      return _projects.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  // 🎯 Обновить проект
  Future<Map<String, dynamic>> updateProject({
    required String slug,
    String? title,
    String? typeId, // Изменено на String?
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
      final response = await _projectService.updateProject(
        slug: slug,
        title: title,
        typeId: typeId,
        // Теперь String
        shortDescription: shortDescription,
        fullDescription: fullDescription,
        posterUrl: posterUrl,
        coverUrl: coverUrl,
        websiteUrl: websiteUrl,
        releaseDate: releaseDate,
        platform: platform,
        developer: developer,
        publisher: publisher,
        duration: duration,
        fileSize: fileSize,
        language: language,
        ageRating: ageRating,
        price: price,
        isFree: isFree,
        categories: categories,
        media: media,
        status: status,
      );

      if (response.success) {
        // Перезагружаем проекты
        await loadProjects(reset: true);

        return {
          'success': true,
          'message': 'Проект успешно обновлен',
          'data': response.data,
        };
      } else {
        return {
          'success': false,
          'error': response.error ?? 'Не удалось обновить проект',
        };
      }
    } catch (e) {
      return {'success': false, 'error': 'Ошибка обновления проекта: $e'};
    }
  }

  // 🎯 Удалить проект
  Future<Map<String, dynamic>> deleteProject(String slug) async {
    try {
      final response = await _projectService.deleteProject(slug);

      if (response.success) {
        // Удаляем проект из списка
        _projects.removeWhere((p) => p.slug == slug);
        _applyFilters();
        notifyListeners();

        return {'success': true, 'message': 'Проект успешно удален'};
      } else {
        return {
          'success': false,
          'error': response.error ?? 'Не удалось удалить проект',
        };
      }
    } catch (e) {
      return {'success': false, 'error': 'Ошибка удаления проекта: $e'};
    }
  }

  // 🎯 Обновить данные
  Future<void> refresh() async {
    await Future.wait([
      loadProjects(reset: true),
      loadProjectTypes(),
      loadCategories(),
    ]);
  }

  // 🎯 Очистить ошибку
  void clearError() {
    _error = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }
}
