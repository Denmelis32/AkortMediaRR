import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/models/project.dart';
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

  // Типы проектов для разделов
  final List<String> _projectSections = [
    'Мои проекты',
    'Популярные',
    'Рекомендации',
    'Новые'
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);

    // Загружаем начальные данные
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

    // Показывать/скрывать кнопку "Наверх"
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

      // Проверяем, есть ли еще проекты
      final currentCount = provider.projects.length;
      _hasMore = currentCount >= (_currentPage * 20);
    } catch (e) {
      print('Error loading more projects: $e');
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
    super.dispose();
  }

  void _showProjectDetails(BuildContext context, Project project) {
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (context) =>
            ProjectDetailsPage(
              project: project,
              onAddToMyProjects: () {
                // Здесь можно реализовать добавление в "Мои проекты"
              },
            ),
        fullscreenDialog: true,
      ),
    );
  }

  void _showCategoryInfo(BuildContext context, ProjectCategory category) {
    final provider = Provider.of<ProjectProvider>(context, listen: false);

    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(category.name,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        message: Text(
          'Категория проектов',
          style: TextStyle(
            fontSize: 14,
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              // Здесь можно реализовать фильтрацию по категории
            },
            child: const Text('Показать все проекты'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрыть',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  void _showStudioStats(BuildContext context) {
    final provider = Provider.of<ProjectProvider>(context, listen: false);

    // Получаем статистику из проектов
    final totalProjects = provider.projects.length;
    final totalViews = provider.projects.fold(
        0, (sum, project) => sum + project.views);
    final totalLikes = provider.projects.fold(
        0, (sum, project) => sum + project.likes);
    final avgRating = provider.projects.isEmpty ? 0.0 :
    provider.projects.fold(0.0, (sum, project) => sum + project.averageRating) /
        totalProjects;

    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Статистика студии',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        message: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            _buildStatRow('Всего проектов', totalProjects.toString()),
            _buildStatRow('Просмотров', totalViews.toString()),
            _buildStatRow('Лайков', totalLikes.toString()),
            _buildStatRow('Средний рейтинг', avgRating.toStringAsFixed(1)),
          ],
        ),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрыть',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
            style: TextStyle(
              fontSize: 15,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
          Text(value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddSuccessNotification(String projectTitle) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Проект добавлен'),
        content: Text('"$projectTitle" добавлен в ваши проекты'),
        actions: [
          CupertinoDialogAction(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Ок'),
          ),
        ],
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
            _showAddSuccessNotification(title);
            // Обновляем список проектов
            provider.loadProjects();
          } else {
            _showErrorDialog(context, result['error'] ?? 'Неизвестная ошибка');
          }
        },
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

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectProvider>(
      builder: (context, provider, child) {
        final projects = provider.projects.take(_visibleProjects).toList();
        final myProjects = provider.myProjects;
        final isLoading = provider.isLoading;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: CupertinoColors.systemBackground.resolveFrom(context),
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
          child: CupertinoPageScaffold(
            backgroundColor: CupertinoColors.systemBackground.resolveFrom(context),
            navigationBar: CupertinoNavigationBar(
              backgroundColor: CupertinoColors.secondarySystemBackground.resolveFrom(context),
              border: const Border(bottom: BorderSide(color: Color(0xFFC6C6C8), width: 0.3)),
              middle: const Text('СТУДИЯ РАЗРАБОТКИ',
                style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.5),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => _showStudioStats(context),
                    child: Icon(
                      CupertinoIcons.chart_bar,
                      color: _iosSystemBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _addNewProject,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: _iosSystemBlue,
                        borderRadius: BorderRadius.circular(16),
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

                final double horizontalPadding = isMobile ? 16.0 :
                isTablet ? 24.0 : 32.0;

                final crossAxisCount = isMobile ? 2 : isTablet ? 3 : 4;

                return Stack(
                  children: [
                    CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                      slivers: [
                        // 🍎 ЗАГОЛОВОК СТУДИИ С ОБЛОЖКОЙ
                        SliverAppBar(
                          expandedHeight: isMobile ? 250 : 300,
                          floating: false,
                          pinned: true,
                          backgroundColor: CupertinoColors.systemBackground.resolveFrom(context),
                          flexibleSpace: FlexibleSpaceBar(
                            collapseMode: CollapseMode.pin,
                            background: _buildStudioHeader(context, isMobile, isTablet, horizontalPadding, provider),
                          ),
                        ),

                        // 🍎 РАЗДЕЛЫ ПРОЕКТОВ
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(horizontalPadding, 20, horizontalPadding, 16),
                          sliver: SliverToBoxAdapter(
                            child: SizedBox(
                              height: 48,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                itemCount: _projectSections.length,
                                itemBuilder: (context, index) {
                                  final section = _projectSections[index];
                                  final projectCount = index == 0 ? myProjects
                                      .length : projects.length;

                                  return Padding(
                                    padding: EdgeInsets.only(right: index == _projectSections.length - 1 ? 0 : 8),
                                    child: CupertinoButton(
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                      onPressed: () {
                                        setState(() {
                                          _visibleProjects = 12;
                                        });
                                      },
                                      color: index == 0 ? _iosSystemBlue
                                          .withOpacity(0.9) : CupertinoColors
                                          .secondarySystemBackground
                                          .resolveFrom(context),
                                      borderRadius: BorderRadius.circular(24),
                                      pressedOpacity: 0.7,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (index == 0) Icon(
                                              CupertinoIcons.person_fill,
                                              size: 16,
                                              color: index == 0
                                                  ? Colors.white
                                                  : _iosSystemBlue),
                                          if (index == 1) Icon(
                                              CupertinoIcons.flame_fill,
                                              size: 16,
                                              color: index == 1
                                                  ? Colors.white
                                                  : _iosSystemOrange),
                                          if (index == 2) Icon(
                                              CupertinoIcons.star_fill,
                                              size: 16,
                                              color: index == 2
                                                  ? Colors.white
                                                  : _iosSystemYellow),
                                          if (index == 3) Icon(
                                              CupertinoIcons.sparkles, size: 16,
                                              color: index == 3
                                                  ? Colors.white
                                                  : _iosSystemTeal),
                                          const SizedBox(width: 6),
                                          Text(
                                            section,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: index == 0
                                                  ? Colors.white
                                                  : CupertinoColors.label
                                                  .resolveFrom(context),
                                            ),
                                          ),
                                          if (projectCount > 0) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: index == 0
                                                    ? Colors.white.withOpacity(
                                                    0.2)
                                                    : _iosSystemGray5,
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                '$projectCount',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: index == 0 ? Colors
                                                      .white : _iosSystemGray,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        // 🍎 ПОИСК И ФИЛЬТРЫ
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 16),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              children: [
                                // Поисковая строка
                                Container(
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 10,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      const SizedBox(width: 16),
                                      Icon(CupertinoIcons.search,
                                          color: _iosSystemGray2, size: 20),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: CupertinoTextField(
                                          placeholder: 'Поиск проектов...',
                                          placeholderStyle: TextStyle(
                                              color: _iosSystemGray3,
                                              fontSize: 15),
                                          style: TextStyle(color: CupertinoColors.label.resolveFrom(context), fontSize: 15),
                                          decoration: null,
                                          cursorColor: _iosSystemBlue,
                                          cursorHeight: 18,
                                          cursorWidth: 2,
                                          autocorrect: false,
                                          enableSuggestions: true,
                                          onChanged: (value) {
                                            // Можно добавить поиск позже
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // 🍎 КАТЕГОРИИ
                        if (provider.categories.isNotEmpty)
                          SliverPadding(
                            padding: EdgeInsets.symmetric(
                                horizontal: horizontalPadding),
                            sliver: SliverToBoxAdapter(
                              child: SizedBox(
                                height: 48,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: provider.categories.length,
                                  itemBuilder: (context, index) {
                                    final category = provider.categories[index];
                                    return Padding(
                                      padding: EdgeInsets.only(right: index ==
                                          provider.categories.length - 1
                                          ? 0
                                          : 8),
                                      child: CupertinoButton(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 8),
                                        onPressed: () {
                                          // Можно добавить фильтрацию по категории
                                        },
                                        onLongPress: () =>
                                            _showCategoryInfo(
                                                context, category),
                                        color: CupertinoColors
                                            .secondarySystemBackground
                                            .resolveFrom(context),
                                        borderRadius: BorderRadius.circular(24),
                                        pressedOpacity: 0.7,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.category,
                                              size: 16,
                                              color: _getCategoryColor(
                                                  category),
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                category.name,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: CupertinoColors.label
                                                      .resolveFrom(context),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),

                        // 🍎 ЗАГОЛОВОК ПРОЕКТОВ
                        if (projects.isNotEmpty)
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(horizontalPadding, 24, horizontalPadding, 16),
                            sliver: SliverToBoxAdapter(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Все проекты',
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w900,
                                            color: CupertinoColors.label,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${provider.projects
                                              .length} проектов доступно',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: _iosSystemGray2,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  CupertinoButton(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    onPressed: _addNewProject,
                                    color: _iosSystemGreen,
                                    borderRadius: BorderRadius.circular(12),
                                    pressedOpacity: 0.7,
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(CupertinoIcons.add, size: 14,
                                            color: Colors.white),
                                        SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            'Добавить',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // 🍎 ПУСТОЕ СОСТОЯНИЕ
                        if (isLoading && projects.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(horizontalPadding),
                              child: Column(
                                children: [
                                  const SizedBox(height: 40),
                                  const CupertinoActivityIndicator(radius: 20),
                                  const SizedBox(height: 16),
                                  Text('Загрузка проектов...',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: _iosSystemGray2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        if (!isLoading && projects.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(horizontalPadding),
                              child: Column(
                                children: [
                                  const SizedBox(height: 40),
                                  Container(
                                    padding: const EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Column(
                                      children: [
                                        Icon(
                                          CupertinoIcons.folder,
                                          size: 64,
                                          color: _iosSystemGray4,
                                        ),
                                        const SizedBox(height: 16),
                                        const Text(
                                          'Пока нет проектов',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Создайте первый проект в студии',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: _iosSystemGray2,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 24),
                                        SizedBox(
                                          width: double.infinity,
                                          height: 48,
                                          child: CupertinoButton(
                                            onPressed: _addNewProject,
                                            color: _iosSystemBlue,
                                            borderRadius: BorderRadius.circular(12),
                                            child: const Text('Создать проект'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 40),
                                ],
                              ),
                            ),
                          ),

                        // 🍎 СЕТКА ПРОЕКТОВ
                        if (projects.isNotEmpty)
                          SliverPadding(
                            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                            sliver: SliverGrid(
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: isMobile ? 12 : 16,
                                mainAxisSpacing: isMobile ? 12 : 16,
                                childAspectRatio: isMobile ? 0.85 : 0.9,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final project = projects[index];
                                      return _buildProjectCard(
                                          project, index, isMobile, context,
                                          provider);
                                },
                                childCount: projects.length,
                              ),
                            ),
                          ),

                        // 🍎 ИНДИКАТОР ЗАГРУЗКИ
                        if (_isLoadingMore && _hasMore)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 32),
                              child: Column(
                                children: [
                                  CupertinoActivityIndicator(
                                    radius: 14,
                                    color: _iosSystemBlue,
                                  ),
                                  const SizedBox(height: 12),
                                  Text('Загрузка проектов...',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: _iosSystemGray2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // 🍎 ПОДВАЛ
                        SliverToBoxAdapter(
                          child: Container(
                            margin: const EdgeInsets.only(top: 40, bottom: 60),
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(
                                    color: _iosSystemGray5, width: 1),
                              ),
                            ),
                            child: Column(
                              children: [
                                const Text('СТУДИЯ РАЗРАБОТКИ',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF8E8E93),
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text('Создаем лучшие проекты',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFFAEAEB2),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text('© ${DateTime.now().year} Все права защищены',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFC7C7CC),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    // 🍎 КНОПКА "НАВЕРХ"
                    if (_showBackToTop)
                      Positioned(
                        right: horizontalPadding,
                        bottom: 24,
                        child: CupertinoButton(
                          onPressed: _scrollToTop,
                          padding: EdgeInsets.zero,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(
                              CupertinoIcons.chevron_up,
                              color: _iosSystemBlue,
                              size: 20,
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

  Widget _buildStudioHeader(BuildContext context, bool isMobile, bool isTablet,
      double horizontalPadding, ProjectProvider provider) {
    final projects = provider.projects;
    final totalProjects = projects.length;
    final totalViews = projects.fold(0, (sum, project) => sum + project.views);

    return Stack(
      children: [
        // ОБЛОЖКА СТУДИИ
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _iosSystemBlue.withOpacity(0.9),
                  _iosSystemBlue.withOpacity(0.7),
                  CupertinoColors.systemBackground
                      .resolveFrom(context)
                      .withOpacity(0.9),
                  CupertinoColors.systemBackground.resolveFrom(context),
                ],
              ),
            ),
          ),
        ),

        // Затемнение для текста
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.5),
                Colors.black.withOpacity(0.7),
                Colors.black.withOpacity(0.8),
                CupertinoColors.systemBackground.resolveFrom(context).withOpacity(0.9),
                CupertinoColors.systemBackground.resolveFrom(context),
              ],
            ),
          ),
        ),

        SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(
              left: horizontalPadding,
              right: horizontalPadding,
              bottom: 24,
              top: 16,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Логотип студии
                    GestureDetector(
                      onTap: () => _showStudioStats(context),
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            color: Colors.white,
                            child: const Icon(
                              CupertinoIcons.folder_fill,
                              color: Colors.blue,
                              size: 40,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Информация о студии
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('СТУДИЯ РАЗРАБОТКИ',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('Создаем проекты мечты',
                            style: TextStyle(
                              fontSize: isMobile ? 22 : 26,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              height: 0.95,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$totalProjects проектов • $totalViews просмотров',
                            style: TextStyle(
                              fontSize: isMobile ? 14 : 16,
                              color: Colors.white.withOpacity(0.9),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Кнопка добавления нового проекта
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: CupertinoButton(
                    onPressed: _addNewProject,
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CupertinoIcons.add_circled, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Добавить новый проект',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickFilterChip({required String label, required IconData icon, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: CupertinoColors.tertiarySystemBackground.resolveFrom(context),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: _iosSystemBlue),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Icon(CupertinoIcons.xmark, size: 12, color: _iosSystemGray3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProjectCard(Project project, int index, bool isMobile,
      BuildContext context, ProjectProvider provider) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: CupertinoButton(
        onPressed: () => _showProjectDetails(context, project),
        padding: EdgeInsets.zero,
        pressedOpacity: 0.85,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 🎨 ВЕРХНЯЯ ЧАСТЬ С ИЗОБРАЖЕНИЕМ
              Expanded(
                flex: 7,
                child: Stack(
                  children: [
                    // Изображение проекта
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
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

                    // Затемнение внизу
                    Container(
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black26,
                          ],
                        ),
                      ),
                    ),

                    // Тип проекта
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.8),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          project.type?.name ?? 'Проект',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _iosSystemBlue,
                          ),
                        ),
                      ),
                    ),

                    // Рейтинг
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(CupertinoIcons.star_fill, size: 12,
                                color: Colors.amber),
                            const SizedBox(width: 4),
                            Text(
                              project.averageRating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 📊 НИЖНЯЯ ЧАСТЬ С ИНФОРМАЦИЕЙ
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Название и статистика
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              project.title,
                              style: TextStyle(
                                fontSize: isMobile ? 14 : 15,
                                fontWeight: FontWeight.w700,
                                color: CupertinoColors.label.resolveFrom(context),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Column(
                            children: [
                              Row(
                                children: [
                                  Icon(CupertinoIcons.eye, size: 12,
                                      color: _iosSystemGray2),
                                  const SizedBox(width: 4),
                                  Text(
                                    project.views.toString(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _iosSystemGray2,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(CupertinoIcons.heart, size: 12,
                                      color: Colors.red),
                                  const SizedBox(width: 4),
                                  Text(
                                    project.likes.toString(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _iosSystemGray2,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Краткое описание
                      Text(
                        project.shortDescription,
                        style: TextStyle(
                          fontSize: 11,
                          color: _iosSystemGray2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Кнопка действия
                      SizedBox(
                        height: 28,
                        width: double.infinity,
                        child: CupertinoButton(
                          onPressed: () =>
                              _showProjectDetails(context, project),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          color: CupertinoColors.secondarySystemFill.resolveFrom(context),
                          borderRadius: BorderRadius.circular(8),
                          child: Text(
                            'ПОДРОБНЕЕ',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: CupertinoColors.secondaryLabel.resolveFrom(context),
                            ),
                          ),
                        ),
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

  // Цвета iOS системы
  static const Color _iosSystemBlue = Color(0xFF007AFF);
  static const Color _iosSystemGreen = Color(0xFF34C759);
  static const Color _iosSystemRed = Color(0xFFFF3B30);
  static const Color _iosSystemOrange = Color(0xFFFF9500);
  static const Color _iosSystemPurple = Color(0xFF5856D6);
  static const Color _iosSystemPink = Color(0xFFFF2D55);
  static const Color _iosSystemYellow = Color(0xFFFFCC00);
  static const Color _iosSystemTeal = Color(0xFF5AC8FA);
  static const Color _iosSystemGray = Color(0xFF8E8E93);
  static const Color _iosSystemGray2 = Color(0xFFAEAEB2);
  static const Color _iosSystemGray3 = Color(0xFFC7C7CC);
  static const Color _iosSystemGray4 = Color(0xFFD1D1D6);
  static const Color _iosSystemGray5 = Color(0xFFE5E5EA);
  static const Color _iosSystemGray6 = Color(0xFFF2F2F7);

  Color _getCategoryColor(ProjectCategory category) {
    switch (category.name.toLowerCase()) {
      case 'игры':
        return _iosSystemBlue;
      case 'фильмы':
        return _iosSystemPurple;
      case 'музыка':
        return _iosSystemPink;
      case 'книги':
        return _iosSystemOrange;
      case 'приложения':
        return _iosSystemGreen;
      default:
        return _iosSystemGray;
    }
  }
}

// Диалог добавления нового проекта
class AddProjectDialog extends StatefulWidget {
  final List<ProjectType> projectTypes;
  final Function(String, String, int, File?) onAddProject;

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
  int? _selectedTypeId;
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
    return CupertinoAlertDialog(
      title: const Text('Добавить новый проект'),
      content: Material(
        color: Colors.transparent,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              // Выбор обложки
              GestureDetector(
                onTap: _pickCoverImage,
                child: Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: CupertinoColors.systemGrey4.resolveFrom(context),
                      width: 1,
                    ),
                  ),
                  child: _selectedCoverImage != null
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      _selectedCoverImage!,
                      fit: BoxFit.cover,
                    ),
                  )
                      : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        CupertinoIcons.photo_on_rectangle,
                        size: 40,
                        color: CupertinoColors.systemGrey3.resolveFrom(context),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Добавить обложку',
                        style: TextStyle(
                          fontSize: 14,
                          color: CupertinoColors.systemGrey3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Название проекта
              CupertinoTextField(
                controller: _titleController,
                placeholder: 'Название проекта',
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CupertinoColors.tertiarySystemBackground.resolveFrom(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: CupertinoColors.systemGrey4.resolveFrom(context)),
                ),
              ),
              const SizedBox(height: 12),
              // Описание
              CupertinoTextField(
                controller: _descriptionController,
                placeholder: 'Описание проекта',
                maxLines: 3,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CupertinoColors.tertiarySystemBackground.resolveFrom(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: CupertinoColors.systemGrey4.resolveFrom(context)),
                ),
              ),
              const SizedBox(height: 12),
              // Выбор типа проекта
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: CupertinoColors.tertiarySystemBackground.resolveFrom(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: CupertinoColors.systemGrey4.resolveFrom(context)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int?>(
                    value: _selectedTypeId,
                    isExpanded: true,
                    icon: Icon(CupertinoIcons.chevron_down,
                        color: CupertinoColors.systemGrey2.resolveFrom(context)),
                    hint: const Text('Выберите тип проекта'),
                    items: widget.projectTypes.map((type) {
                      return DropdownMenuItem<int?>(
                        value: int.parse(type.id),
                        child: Text(
                          type.name,
                          overflow: TextOverflow.ellipsis,
                        ),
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
        ),
      ),
      actions: <Widget>[
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        CupertinoDialogAction(
          onPressed: () {
            if (_titleController.text.isNotEmpty && _selectedTypeId != null) {
              widget.onAddProject(
                _titleController.text,
                _descriptionController.text,
                _selectedTypeId!,
                _selectedCoverImage,
              );
            }
          },
          child: const Text('Добавить'),
        ),
      ],
    );
  }
}

class ProjectDetailsPage extends StatefulWidget {
  final Project project;
  final Function()? onAddToMyProjects;

  const ProjectDetailsPage(
      {super.key, required this.project, this.onAddToMyProjects});

  @override
  State<ProjectDetailsPage> createState() => _ProjectDetailsPageState();
}

class _ProjectDetailsPageState extends State<ProjectDetailsPage> {
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground.resolveFrom(context),
      navigationBar: CupertinoNavigationBar(
        backgroundColor: CupertinoColors.secondarySystemBackground.resolveFrom(context),
        border: const Border(bottom: BorderSide(color: Color(0xFFC6C6C8), width: 0.3)),
        middle: Text(
          widget.project.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      child: SafeArea(
        top: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // 🏆 ШАПКА ПРОЕКТА
            SliverAppBar(
              expandedHeight: isMobile ? 350 : 400,
              floating: false,
              pinned: false,
              backgroundColor: CupertinoColors.systemBackground.resolveFrom(context),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.pin,
                background: _buildProjectHeader(context, isMobile),
              ),
            ),

            // 📱 ОСНОВНАЯ ИНФОРМАЦИЯ
            SliverPadding(
              padding: EdgeInsets.all(isMobile ? 20 : 32),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Статистика
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: CupertinoColors.secondarySystemBackground
                            .resolveFrom(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatItem(CupertinoIcons.eye, '${widget.project
                              .views}', 'Просмотров'),
                          _buildStatItem(CupertinoIcons.heart, '${widget.project
                              .likes}', 'Лайков'),
                          _buildStatItem(CupertinoIcons.star, widget.project
                              .averageRating.toStringAsFixed(1), 'Рейтинг'),
                          _buildStatItem(CupertinoIcons.person_2, '${widget
                              .project.totalRatings}', 'Оценок'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Описание
                    const Text(
                      'Описание',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.project.fullDescription ??
                          widget.project.shortDescription,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.4,
                        color: CupertinoColors.secondaryLabel,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Информация о проекте
                    const Text(
                      'Информация',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
// Вместо getters, используем локальные переменные
                    _buildInfoRow('Разработчик',
                        widget.project.developer ?? 'Не указано'),
                    _buildInfoRow(
                        'Платформа', widget.project.platform ?? 'Не указано'),
                    _buildInfoRow(
                        'Язык', widget.project.language ?? 'Не указано'),
                    _buildInfoRow('Возрастной рейтинг',
                        widget.project.ageRating ?? 'Не указано'),
                    _buildInfoRow('Размер файла',
                        widget.project.fileSize ?? 'Не указано'),

                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectHeader(BuildContext context, bool isMobile) {
    return Stack(
      children: [
        // Фоновое изображение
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

        // Затемнение
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.3),
                Colors.black.withOpacity(0.7),
              ],
            ),
          ),
        ),

        // Контент
        Padding(
          padding: EdgeInsets.all(isMobile ? 20 : 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Тип проекта
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.project.type?.name.toUpperCase() ?? 'ПРОЕКТ',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Название
              Text(
                widget.project.title,
                style: TextStyle(
                  fontSize: isMobile ? 28 : 36,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.1,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 16),

              // Краткое описание
              Text(
                widget.project.shortDescription,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 24, color: _iosSystemBlue),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Цвета iOS системы
  static const Color _iosSystemBlue = Color(0xFF007AFF);
}