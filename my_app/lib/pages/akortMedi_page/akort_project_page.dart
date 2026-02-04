import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/models/project_models/project.dart';
import '../../providers/akort_providers/project_provider.dart';

class AkortProjectsPage extends StatefulWidget {
  const AkortProjectsPage({super.key});

  @override
  State<AkortProjectsPage> createState() => _AkortProjectsPageState();
}

class _AkortProjectsPageState extends State<AkortProjectsPage> {
  final ScrollController _scrollController = ScrollController();
  int _visibleProjects = 12;
  bool _isLoadingMore = false;
  bool _showBackToTop = false;
  int _currentPage = 1;
  bool _hasMore = true;
  String _selectedSection = 'Все проекты';
  String? _selectedCategory;
  String? _selectedFilter;
  final TextEditingController _searchController = TextEditingController();

  final List<String> _projectSections = [
    'Все проекты',
    'Мои проекты',
    'Популярные',
    'Новые',
    'Рекомендации',
  ];

  final List<String> _filterOptions = [
    'Все',
    'Игры',
    'Фильмы',
    'Музыка',
    'Книги',
    'Приложения',
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<ProjectProvider>(context, listen: false);
      provider.loadProjects();
      provider.loadProjectTypes();
      provider.loadCategories();
    });
  }

  void _scrollListener() {
    final provider = Provider.of<ProjectProvider>(context, listen: false);
    final projects = provider.projects;

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300 &&
        !_isLoadingMore &&
        _hasMore &&
        _visibleProjects < projects.length) {
      _loadMoreProjects();
    }

    if (_scrollController.position.pixels > 500 && !_showBackToTop) {
      setState(() => _showBackToTop = true);
    } else if (_scrollController.position.pixels <= 500 && _showBackToTop) {
      setState(() => _showBackToTop = false);
    }
  }

  Future<void> _loadMoreProjects() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);

    try {
      _currentPage++;
      final provider = Provider.of<ProjectProvider>(context, listen: false);
      await provider.loadProjects(page: _currentPage);
      final currentCount = provider.projects.length;
      _hasMore = currentCount >= (_currentPage * 20);
    } catch (e) {
      debugPrint('Error loading more projects: $e');
    } finally {
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showProjectDetails(BuildContext context, Project project) {
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (context) =>
            ProjectDetailsPage(
              project: project,
              onAddToMyProjects: () {
                // Добавление в "Мои проекты"
              },
            ),
        fullscreenDialog: true,
      ),
    );
  }

  Future<void> _addNewProject() async {
    final provider = Provider.of<ProjectProvider>(context, listen: false);

    await showCupertinoModalPopup(
      context: context,
      builder: (context) =>
          AddProjectDialog(
            projectTypes: provider.projectTypes,
            onAddProject: (title, description, typeId, coverImage) async {
          Navigator.pop(context);

          final result = await provider.createProject(
            title: title,
            typeId: typeId,
            shortDescription: description,
            posterUrl: coverImage?.path,
          );

          if (result['success'] == true) {
            _showSuccessDialog('Проект добавлен', '"$title" успешно создан');
            provider.loadProjects();
          } else {
            _showErrorDialog(context, result['error'] ?? 'Неизвестная ошибка');
          }
        },
      ),
    );
  }

  void _showSuccessDialog(String title, String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: const Text('Ок'),
              ),
            ],
          ),
    );
  }

  void _showErrorDialog(BuildContext context, String error) {
    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: const Text('Ошибка'),
            content: Text(error),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: const Text('Ок'),
              ),
            ],
          ),
    );
  }

  Widget _buildSectionButton(String section, int projectCount, int index) {
    final isSelected = _selectedSection == section;
    final icon = switch (section) {
      'Мои проекты' => CupertinoIcons.person_fill,
      'Популярные' => CupertinoIcons.flame_fill,
      'Рекомендации' => CupertinoIcons.star_fill,
      'Новые' => CupertinoIcons.sparkles,
      _ => CupertinoIcons.cube_fill,
    };
    final color = switch (section) {
      'Мои проекты' => AppColors.blue,
      'Популярные' => AppColors.orange,
      'Рекомендации' => AppColors.yellow,
      'Новые' => AppColors.teal,
      _ => AppColors.blue,
    };

    return Padding(
      padding: EdgeInsets.only(
          right: index == _projectSections.length - 1 ? 0 : 8),
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        onPressed: () {
          setState(() {
            _selectedSection = section;
            _visibleProjects = 12;
          });
        },
        color: isSelected ? color : CupertinoColors.secondarySystemBackground
            .resolveFrom(context),
        borderRadius: BorderRadius.circular(24),
        pressedOpacity: 0.7,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : color,
            ),
            const SizedBox(width: 8),
            Text(
              section,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : CupertinoColors.label
                    .resolveFrom(context),
              ),
            ),
            if (projectCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white.withOpacity(0.2) : AppColors
                      .gray5,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$projectCount',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : AppColors.gray,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilterButton(String filter, bool isSelected) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      onPressed: () {
        setState(() {
          _selectedFilter = filter;
        });
      },
      color: isSelected ? AppColors.blue : CupertinoColors
          .secondarySystemBackground.resolveFrom(context),
      borderRadius: BorderRadius.circular(20),
      pressedOpacity: 0.7,
      child: Text(
        filter,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: isSelected ? Colors.white : CupertinoColors.label.resolveFrom(
              context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectProvider>(
      builder: (context, provider, child) {
        final projects = provider.projects.take(_visibleProjects).toList();
        final myProjects = provider.myProjects;
        final isLoading = provider.isLoading;
        final projectCount = switch (_selectedSection) {
          'Мои проекты' => myProjects.length,
          _ => projects.length,
        };

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: CupertinoColors.systemBackground.resolveFrom(context),
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
          child: CupertinoPageScaffold(
            backgroundColor: CupertinoColors.systemBackground.resolveFrom(context),
            navigationBar: CupertinoNavigationBar(
              backgroundColor: Colors.white,
              border: null,
              middle: const Text(
                'Студия разработки',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AppColors.darkGray,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => _showStudioStats(context, provider),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        CupertinoIcons.chart_bar,
                        color: AppColors.blue,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _addNewProject,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.blue, AppColors.teal],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.blue.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        CupertinoIcons.add,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final screenWidth = constraints.maxWidth;
                final isMobile = screenWidth < 600;
                final isTablet = screenWidth >= 600 && screenWidth < 1024;
                final isDesktop = screenWidth >= 1024;

                final double horizontalPadding = isMobile ? 20.0 : isTablet
                    ? 28.0
                    : 36.0;
                final crossAxisCount = isMobile ? 2 : isTablet ? 3 : 4;

                return Stack(
                  children: [
                    CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                      slivers: [
                        // Поиск (с достаточным отступом сверху)
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                              horizontalPadding, 20, horizontalPadding, 20),
                          sliver: SliverToBoxAdapter(
                            child: _buildSearchSection(context),
                          ),
                        ),

                        // Разделы проектов
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                              horizontalPadding, 0, horizontalPadding, 16),
                          sliver: SliverToBoxAdapter(
                            child: SizedBox(
                              height: 50,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                itemCount: _projectSections.length,
                                itemBuilder: (context, index) {
                                  final section = _projectSections[index];
                                  final count = switch (section) {
                                    'Мои проекты' => myProjects.length,
                                    _ => projects.length,
                                  };
                                  return _buildSectionButton(
                                      section, count, index);
                                },
                              ),
                            ),
                          ),
                        ),

                        // Фильтры
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 16),
                          sliver: SliverToBoxAdapter(
                            child: SizedBox(
                              height: 42,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                itemCount: _filterOptions.length,
                                itemBuilder: (context, index) {
                                  final filter = _filterOptions[index];
                                  final isSelected = _selectedFilter == filter;
                                  return Padding(
                                    padding: EdgeInsets.only(right: index ==
                                        _filterOptions.length - 1 ? 0 : 8),
                                    child: _buildFilterButton(
                                        filter, isSelected),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        // Категории
                        if (provider.categories.isNotEmpty)
                          SliverPadding(
                            padding: EdgeInsets.symmetric(
                                horizontal: horizontalPadding),
                            sliver: SliverToBoxAdapter(
                              child: _buildCategoriesSection(
                                  provider.categories),
                            ),
                          ),

                        // Заголовок проектов с улучшенным дизайном
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                              horizontalPadding, 28, horizontalPadding, 20),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment
                                      .spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment
                                            .start,
                                        children: [
                                          Text(
                                            _selectedSection,
                                            style: TextStyle(
                                              fontSize: 28,
                                              fontWeight: FontWeight.w800,
                                              color: CupertinoColors.label
                                                  .resolveFrom(context),
                                              height: 1.0,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            '$projectCount проектов',
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: AppColors.gray2,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (projects.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: AppColors.blue.withOpacity(
                                              0.1),
                                          borderRadius: BorderRadius.circular(
                                              12),
                                          border: Border.all(
                                            color: AppColors.blue.withOpacity(
                                                0.2),
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              CupertinoIcons
                                                  .arrow_up_arrow_down,
                                              size: 16,
                                              color: AppColors.blue,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Сортировка',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.blue,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Состояние загрузки
                        if (isLoading && projects.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(horizontalPadding),
                              child: Column(
                                children: [
                                  const SizedBox(height: 80),
                                  Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(32),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.05),
                                          blurRadius: 16,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const CupertinoActivityIndicator(
                                        radius: 20),
                                  ),
                                  const SizedBox(height: 24),
                                  Text(
                                    'Загружаем проекты...',
                                    style: TextStyle(
                                      fontSize: 17,
                                      color: AppColors.gray2,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Пустое состояние с улучшенным дизайном
                        if (!isLoading && projects.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(horizontalPadding),
                              child: Column(
                                children: [
                                  const SizedBox(height: 60),
                                  Container(
                                    padding: const EdgeInsets.all(40),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(24),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.05),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          width: 120,
                                          height: 120,
                                          decoration: BoxDecoration(
                                            color: AppColors.lightBlue,
                                            borderRadius: BorderRadius.circular(
                                                60),
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppColors.blue
                                                    .withOpacity(0.15),
                                                blurRadius: 20,
                                                offset: const Offset(0, 8),
                                              ),
                                            ],
                                          ),
                                          child: Icon(
                                            CupertinoIcons.folder,
                                            size: 56,
                                            color: AppColors.blue,
                                          ),
                                        ),
                                        const SizedBox(height: 32),
                                        const Text(
                                          'Пока нет проектов',
                                          style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.darkGray,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'Нажмите "+" в правом верхнем углу,\nчтобы создать первый проект',
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: AppColors.gray2,
                                            height: 1.4,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 24),
                                        CupertinoButton(
                                          onPressed: _addNewProject,
                                          color: AppColors.blue,
                                          borderRadius: BorderRadius.circular(
                                              12),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 32, vertical: 16),
                                          child: const Text(
                                            'Создать проект',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Сетка проектов
                        if (projects.isNotEmpty)
                          SliverPadding(
                            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                            sliver: SliverGrid(
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: isMobile ? 16 : 20,
                                mainAxisSpacing: isMobile ? 16 : 20,
                                childAspectRatio: isMobile ? 0.88 : 0.92,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final project = projects[index];
                                      return _buildProjectCard(
                                          project, index, isMobile, context);
                                },
                                childCount: projects.length,
                              ),
                            ),
                          ),

                        // Индикатор загрузки с улучшенным дизайном
                        if (_isLoadingMore && _hasMore)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              child: Column(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(24),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.blue.withOpacity(
                                              0.1),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: CupertinoActivityIndicator(
                                      radius: 16,
                                      color: AppColors.blue,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    'Загружаем еще проекты...',
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: AppColors.gray2,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Подвал с улучшенным дизайном
                        SliverToBoxAdapter(
                          child: Container(
                            margin: const EdgeInsets.only(top: 60, bottom: 100),
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(
                                    color: AppColors.gray5, width: 1),
                              ),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: AppColors.lightBlue,
                                    borderRadius: BorderRadius.circular(32),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.blue.withOpacity(0.1),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    CupertinoIcons.cube_fill,
                                    size: 32,
                                    color: AppColors.blue,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'Студия разработки',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.darkGray,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Создаём будущее вместе • © ${DateTime
                                      .now()
                                      .year}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.gray3,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Кнопка "Наверх" с улучшенным дизайном
                    if (_showBackToTop)
                      Positioned(
                        right: horizontalPadding,
                        bottom: 32,
                        child: CupertinoButton(
                          onPressed: _scrollToTop,
                          padding: EdgeInsets.zero,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Icon(
                              CupertinoIcons.chevron_up,
                              color: AppColors.blue,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchSection(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 20),
          Icon(CupertinoIcons.search, color: AppColors.gray2, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: CupertinoTextField(
              controller: _searchController,
              placeholder: 'Поиск проектов...',
              placeholderStyle: TextStyle(color: AppColors.gray3, fontSize: 16),
              style: TextStyle(
                color: AppColors.darkGray,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              decoration: null,
              cursorColor: AppColors.blue,
              cursorHeight: 20,
              cursorWidth: 2,
              autocorrect: false,
              prefix: null,
              suffix: _searchController.text.isNotEmpty
                  ? CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                  });
                },
                child: Icon(
                  CupertinoIcons.clear_thick_circled,
                  color: AppColors.gray3,
                  size: 20,
                ),
              )
                  : null,
            ),
          ),
          const SizedBox(width: 20),
        ],
      ),
    );
  }

  Widget _buildCategoriesSection(List<ProjectCategory> categories) {
    return SizedBox(
      height: 52,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = _selectedCategory == category.id;

          return Padding(
            padding: EdgeInsets.only(
                right: index == categories.length - 1 ? 0 : 10),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                boxShadow: isSelected
                    ? [
                  BoxShadow(
                    color: _getCategoryColor(category).withOpacity(0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
                    : [],
              ),
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(
                    horizontal: 22, vertical: 12),
                onPressed: () {
                  setState(() {
                    _selectedCategory = isSelected ? null : category.id;
                  });
                },
                color: isSelected
                    ? _getCategoryColor(category)
                    : Colors.white,
                borderRadius: BorderRadius.circular(26),
                pressedOpacity: 0.7,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withOpacity(0.2)
                            : _getCategoryColor(category).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        _getCategoryIcon(category),
                        size: 16,
                        color: isSelected ? Colors.white : _getCategoryColor(
                            category),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      category.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : AppColors.darkGray,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProjectCard(Project project, int index, bool isMobile,
      BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: CupertinoButton(
        onPressed: () => _showProjectDetails(context, project),
        padding: EdgeInsets.zero,
        pressedOpacity: 0.85,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Верхняя часть с изображением
              Expanded(
                flex: 7,
                child: Stack(
                  children: [
                    // Изображение проекта
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20)),
                        child: project.posterUrl != null &&
                            project.posterUrl!.isNotEmpty
                            ? Image.network(
                          project.posterUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: project.gradient,
                                ),
                              ),
                            );
                          },
                        )
                            : Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: project.gradient,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Градиент для текста
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.7),
                          ],
                        ),
                      ),
                    ),

                    // Рейтинг
                    Positioned(
                      top: 14,
                      left: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(CupertinoIcons.star_fill, size: 14,
                                color: Colors.amber),
                            const SizedBox(width: 5),
                            Text(
                              project.averageRating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Тип проекта
                    Positioned(
                      bottom: 14,
                      left: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          project.type?.name ?? 'Проект',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.blue,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Нижняя часть с информацией
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Название
                      Text(
                        project.title,
                        style: TextStyle(
                          fontSize: isMobile ? 16 : 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkGray,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Описание
                      Text(
                        project.shortDescription,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.gray2,
                          height: 1.4,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Статистика и кнопка
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(CupertinoIcons.eye, size: 16,
                                  color: AppColors.gray3),
                              const SizedBox(width: 6),
                              Text(
                                '${project.views}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.gray3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Icon(CupertinoIcons.heart, size: 16,
                                  color: AppColors.red),
                              const SizedBox(width: 6),
                              Text(
                                '${project.likes}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.gray3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColors.blue, AppColors.teal],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Подробнее',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStudioStats(BuildContext context, ProjectProvider provider) {
    final projects = provider.projects;
    final totalProjects = projects.length;
    final totalViews = projects.fold(0, (sum, project) => sum + project.views);
    final totalLikes = projects.fold(0, (sum, project) => sum + project.likes);
    final avgRating = projects.isEmpty
        ? 0.0
        : projects.fold(0.0, (sum, project) => sum + project.averageRating) /
        totalProjects;

    showCupertinoModalPopup(
      context: context,
      builder: (context) =>
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 24,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.gray5, width: 1),
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.gray4,
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Статистика студии',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkGray,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Обзор активности в студии разработки',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.gray2,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildStatRow('Всего проектов', totalProjects.toString()),
                      _buildStatRow('Просмотров', totalViews.toString()),
                      _buildStatRow('Лайков', totalLikes.toString()),
                      _buildStatRow(
                          'Средний рейтинг', avgRating.toStringAsFixed(1)),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.info_circle_fill,
                              color: AppColors.blue,
                              size: 20,
                        ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Обновлено: ${DateTime
                                    .now()
                                    .toString()
                                    .substring(0, 10)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.blue,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: CupertinoButton(
                          onPressed: () => Navigator.pop(context),
                          color: AppColors.blue,
                          borderRadius: BorderRadius.circular(12),
                          child: const Text(
                            'Закрыть',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.gray6,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.darkGray,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.blue,
            ),
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(ProjectCategory category) {
    switch (category.name.toLowerCase()) {
      case 'игры':
        return AppColors.blue;
      case 'фильмы':
        return AppColors.purple;
      case 'музыка':
        return AppColors.pink;
      case 'книги':
        return AppColors.orange;
      case 'приложения':
        return AppColors.green;
      default:
        return AppColors.gray;
    }
  }

  IconData _getCategoryIcon(ProjectCategory category) {
    switch (category.name.toLowerCase()) {
      case 'игры':
        return CupertinoIcons.game_controller;
      case 'фильмы':
        return CupertinoIcons.film_fill;
      case 'музыка':
        return CupertinoIcons.music_note_2;
      case 'книги':
        return CupertinoIcons.book_fill;
      case 'приложения':
        return CupertinoIcons.app_fill;
      default:
        return CupertinoIcons.cube_fill;
    }
  }
}

class AddProjectDialog extends StatefulWidget {
  final List<ProjectType> projectTypes;
  final Function(String, String, String, File?) onAddProject;

  const AddProjectDialog({
    super.key,
    required this.projectTypes,
    required this.onAddProject,
  });

  @override
  State<AddProjectDialog> createState() => _AddProjectDialogState();
}

class _AddProjectDialogState extends State<AddProjectDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  String? _selectedTypeId;
  File? _selectedCoverImage;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickCoverImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _selectedCoverImage = File(image.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.gray5, width: 1),
              ),
            ),
            child: Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.gray4,
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Новый проект',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkGray,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Создайте новый проект в студии разработки',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.gray2,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Выбор обложки
                  GestureDetector(
                    onTap: _pickCoverImage,
                    child: Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.gray6,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.gray4,
                          width: 2,
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: _selectedCoverImage != null
                          ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(
                          _selectedCoverImage!,
                          fit: BoxFit.cover,
                        ),
                      )
                          : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppColors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Icon(
                              CupertinoIcons.photo_on_rectangle,
                              size: 32,
                              color: AppColors.blue,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Добавить обложку',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.darkGray,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Нажмите для выбора изображения',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.gray2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Название проекта
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          'Название проекта',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkGray,
                          ),
                        ),
                      ),
                      CupertinoTextField(
                        controller: _titleController,
                        placeholder: 'Введите название проекта',
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.gray6,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.gray5),
                        ),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Описание
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          'Описание проекта',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkGray,
                          ),
                        ),
                      ),
                      CupertinoTextField(
                        controller: _descriptionController,
                        placeholder: 'Опишите ваш проект',
                        maxLines: 4,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.gray6,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.gray5),
                        ),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Выбор типа проекта
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          'Тип проекта',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkGray,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: BoxDecoration(
                          color: AppColors.gray6,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.gray5),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String?>(
                            value: _selectedTypeId,
                            isExpanded: true,
                            icon: Icon(CupertinoIcons.chevron_down,
                                color: AppColors.gray2, size: 20),
                            hint: Text(
                              'Выберите тип проекта',
                              style: TextStyle(
                                  color: AppColors.gray3, fontSize: 16),
                            ),
                            style: const TextStyle(fontSize: 16,
                                color: AppColors.darkGray,
                                fontWeight: FontWeight.w500),
                            items: widget.projectTypes.map((type) {
                              return DropdownMenuItem<String?>(
                                value: type.id,
                                child: Text(type.name),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedTypeId = value;
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.gray5, width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: CupertinoButton(
                    onPressed: () => Navigator.pop(context),
                    color: AppColors.gray5,
                    borderRadius: BorderRadius.circular(12),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Отмена',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkGray,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CupertinoButton(
                    onPressed: () {
                      if (_titleController.text.isNotEmpty &&
                          _selectedTypeId != null) {
                        widget.onAddProject(
                          _titleController.text,
                          _descriptionController.text,
                          _selectedTypeId!,
                          _selectedCoverImage,
                        );
                      }
                    },
                    color: AppColors.blue,
                    borderRadius: BorderRadius.circular(12),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: const Text(
                      'Создать',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProjectDetailsPage extends StatefulWidget {
  final Project project;
  final Function()? onAddToMyProjects;

  const ProjectDetailsPage({
    super.key,
    required this.project,
    this.onAddToMyProjects,
  });

  @override
  State<ProjectDetailsPage> createState() => _ProjectDetailsPageState();
}

class _ProjectDetailsPageState extends State<ProjectDetailsPage> {
  bool _isLiked = false;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground.resolveFrom(context),
      navigationBar: CupertinoNavigationBar(
        backgroundColor: Colors.white,
        border: null,
        middle: Text(
          widget.project.title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () {
                setState(() {
                  _isLiked = !_isLiked;
                });
              },
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _isLiked ? AppColors.red.withOpacity(0.1) : AppColors
                      .gray6,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  _isLiked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                  color: _isLiked ? AppColors.red : AppColors.gray3,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: isMobile ? 340 : 400,
            floating: false,
            pinned: false,
            backgroundColor: Colors.transparent,
            flexibleSpace: _buildProjectHeader(isMobile),
          ),
          SliverPadding(
            padding: EdgeInsets.all(isMobile ? 24 : 36),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Статистика
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(
                            CupertinoIcons.eye, '${widget.project.views}',
                            'Просмотров'),
                        _buildStatItem(
                            CupertinoIcons.heart, '${widget.project.likes}',
                            'Лайков'),
                        _buildStatItem(CupertinoIcons.star,
                            widget.project.averageRating.toStringAsFixed(1),
                            'Рейтинг'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Описание
                  const Text(
                    'Описание проекта',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkGray,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.project.fullDescription ??
                        widget.project.shortDescription,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.6,
                      color: AppColors.gray2,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Информация
                  const Text(
                    'Информация',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkGray,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ..._buildInfoRows(),
                  const SizedBox(height: 40),
                  // Кнопка действия
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: CupertinoButton(
                      onPressed: widget.onAddToMyProjects,
                      color: AppColors.blue,
                      borderRadius: BorderRadius.circular(14),
                      child: const Text(
                        'Добавить в мои проекты',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectHeader(bool isMobile) {
    return Stack(
      children: [
        Positioned.fill(
          child: widget.project.posterUrl!.isNotEmpty
              ? Image.network(
            widget.project.posterUrl!,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: widget.project.gradient,
                  ),
                ),
              );
            },
          )
              : Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: widget.project.gradient,
              ),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withOpacity(0.9),
                Colors.transparent,
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 24 : 36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    widget.project.type?.name.toUpperCase() ?? 'ПРОЕКТ',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.blue,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  widget.project.title,
                  style: TextStyle(
                    fontSize: isMobile ? 32 : 36,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.project.shortDescription,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white70,
                    fontWeight: FontWeight.w400,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.lightBlue,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: AppColors.blue.withOpacity(0.1),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, size: 28, color: AppColors.blue),
        ),
        const SizedBox(height: 12),
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.darkGray,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: AppColors.gray2,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildInfoRows() {
    final info = {
      'Разработчик': widget.project.developer ?? 'Не указан',
      'Платформа': widget.project.platform ?? 'Не указана',
      'Язык': widget.project.language ?? 'Не указан',
      'Возрастной рейтинг': widget.project.ageRating ?? 'Не указан',
    };

    return info.entries.map((entry) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.gray6,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 140,
              child: Text(
                '${entry.key}:',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkGray,
                ),
              ),
            ),
            Expanded(
              child: Text(
                entry.value,
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.gray2,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}

class AppColors {
  static const Color blue = Color(0xFF007AFF);
  static const Color lightBlue = Color(0xFFE6F2FF);
  static const Color green = Color(0xFF34C759);
  static const Color red = Color(0xFFFF3B30);
  static const Color orange = Color(0xFFFF9500);
  static const Color purple = Color(0xFF5856D6);
  static const Color pink = Color(0xFFFF2D55);
  static const Color yellow = Color(0xFFFFCC00);
  static const Color teal = Color(0xFF5AC8FA);
  static const Color gray = Color(0xFF8E8E93);
  static const Color gray2 = Color(0xFFAEAEB2);
  static const Color gray3 = Color(0xFFC7C7CC);
  static const Color gray4 = Color(0xFFD1D1D6);
  static const Color gray5 = Color(0xFFE5E5EA);
  static const Color gray6 = Color(0xFFF2F2F7);
  static const Color darkGray = Color(0xFF1D1D1F);
}