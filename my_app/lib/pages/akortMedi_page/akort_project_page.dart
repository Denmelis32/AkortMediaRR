import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../providers/akort_providers/game_provider.dart';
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

  // Типы проектов для разделов
  final List<String> _projectSections = [
    'Мои игры',
    'Популярные',
    'Рекомендации',
    'Новые'
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
  }

  void _scrollListener() {
    final provider = Provider.of<GameProvider>(context, listen: false);
    final filteredGames = provider.filteredGames;

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300 &&
        !_isLoadingMore &&
        _visibleProjects < filteredGames.length) {
      _loadMoreGames();
    }

    // Показывать/скрывать кнопку "Наверх"
    if (_scrollController.position.pixels > 500 && !_showBackToTop) {
      setState(() => _showBackToTop = true);
    } else if (_scrollController.position.pixels <= 500 && _showBackToTop) {
      setState(() => _showBackToTop = false);
    }
  }

  Future<void> _loadMoreGames() async {
    if (_isLoadingMore) return;

    setState(() => _isLoadingMore = true);
    await Future.delayed(const Duration(milliseconds: 800));
    setState(() {
      _visibleProjects += 8;
      _isLoadingMore = false;
    });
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

  void _showGameDetails(BuildContext context, Game game) {
    // Проверяем тип игры

      Navigator.of(context).push(
        CupertinoPageRoute(
          builder: (context) => GameDetailsPage(
            game: game,
            onAddToMyGames: () {
              Provider.of<GameProvider>(context, listen: false).addToMyGames(game.id);
            },
          ),
          fullscreenDialog: true,
        ),
      );
    }


  void _showCategoryInfo(BuildContext context, Category category) {
    final provider = Provider.of<GameProvider>(context, listen: false);
    final count = provider.games.where((p) => p.category == category.name).length;

    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(category.name,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        message: Text(
          '$count игр в этой категории',
          style: TextStyle(
            fontSize: 14,
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              provider.setSelectedCategory(provider.categories.indexOf(category));
            },
            child: const Text('Показать все игры'),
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
    final provider = Provider.of<GameProvider>(context, listen: false);
    final stats = provider.studioStats;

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
            _buildStatRow('Всего игр', stats.totalProjects.toString()),
            _buildStatRow('Релизов', stats.releasedProjects.toString()),
            _buildStatRow('Скачиваний', stats.totalDownloads),
            _buildStatRow('Активных игроков', stats.activeUsers),
            _buildStatRow('Размер команды', '${stats.teamSize} человек'),
            _buildStatRow('Основана в', stats.foundedYear.toString()),
            _buildStatRow('Средний рейтинг', stats.avgRating.toStringAsFixed(1)),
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

  void _showAddSuccessNotification(String gameTitle) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Игра добавлена'),
        content: Text('"$gameTitle" добавлена в ваши игры'),
        actions: [
          CupertinoDialogAction(
            onPressed: () {
              Navigator.pop(context);
              Provider.of<GameProvider>(context, listen: false).setSelectedSection(0);
            },
            child: const Text('Перейти к моим играм'),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Остаться здесь'),
          ),
        ],
      ),
    );
  }

  Future<void> _addNewGame() async {
    final provider = Provider.of<GameProvider>(context, listen: false);

    await showCupertinoModalPopup(
      context: context,
      builder: (context) => AddGameDialog(
        onAddGame: (title, description, category, coverImage) async {
          Navigator.pop(context);

          await provider.addNewGame(
            title: title,
            description: description,
            category: category,
            coverImage: coverImage,
          );

          provider.setSelectedSection(0);
          _showAddSuccessNotification(title);
        },
      ),
    );
  }



  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, provider, child) {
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
                      color: GameProvider.iosSystemBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _addNewGame,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: GameProvider.iosSystemBlue,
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
                final visibleGames = provider.filteredGames.take(_visibleProjects).toList();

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

                        // 🍎 РАЗДЕЛЫ ИГР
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
                                  final isSelected = provider.selectedSection == index;
                                  final gameCount = index == 0 ? provider.myGames.length :
                                  index == 1 ? provider.popularGames.length :
                                  index == 2 ? provider.recommendedGames.length :
                                  provider.newGames.length;

                                  return Padding(
                                    padding: EdgeInsets.only(right: index == _projectSections.length - 1 ? 0 : 8),
                                    child: CupertinoButton(
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                      onPressed: () {
                                        provider.setSelectedSection(index);
                                        setState(() {
                                          _visibleProjects = 12;
                                        });
                                      },
                                      color: isSelected ? GameProvider.iosSystemBlue.withOpacity(0.9) : CupertinoColors.secondarySystemBackground.resolveFrom(context),
                                      borderRadius: BorderRadius.circular(24),
                                      pressedOpacity: 0.7,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (index == 0) Icon(CupertinoIcons.person_fill, size: 16, color: isSelected ? Colors.white : GameProvider.iosSystemBlue),
                                          if (index == 1) Icon(CupertinoIcons.flame_fill, size: 16, color: isSelected ? Colors.white : GameProvider.iosSystemOrange),
                                          if (index == 2) Icon(CupertinoIcons.star_fill, size: 16, color: isSelected ? Colors.white : GameProvider.iosSystemYellow),
                                          if (index == 3) Icon(CupertinoIcons.sparkles, size: 16, color: isSelected ? Colors.white : GameProvider.iosSystemTeal),
                                          const SizedBox(width: 6),
                                          Text(
                                            section,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: isSelected ? Colors.white : CupertinoColors.label.resolveFrom(context),
                                            ),
                                          ),
                                          if (gameCount > 0) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: isSelected ? Colors.white.withOpacity(0.2) : GameProvider.iosSystemGray5,
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                '$gameCount',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: isSelected ? Colors.white : GameProvider.iosSystemGray,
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
                                      Icon(CupertinoIcons.search, color: GameProvider.iosSystemGray2, size: 20),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: CupertinoTextField(
                                          controller: provider.searchController,
                                          placeholder: 'Поиск игр, разработчиков...',
                                          placeholderStyle: TextStyle(color: GameProvider.iosSystemGray3, fontSize: 15),
                                          style: TextStyle(color: CupertinoColors.label.resolveFrom(context), fontSize: 15),
                                          decoration: null,
                                          cursorColor: GameProvider.iosSystemBlue,
                                          cursorHeight: 18,
                                          cursorWidth: 2,
                                          autocorrect: false,
                                          enableSuggestions: true,
                                          onChanged: (value) {
                                            provider.setSearchQuery(value);
                                          },
                                        ),
                                      ),
                                      if (provider.searchQuery.isNotEmpty)
                                        CupertinoButton(
                                          padding: const EdgeInsets.all(8),
                                          onPressed: provider.clearSearch,
                                          child: Icon(CupertinoIcons.xmark_circle_fill,
                                              color: GameProvider.iosSystemGray3, size: 20),
                                        ),
                                      const SizedBox(width: 8),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Быстрые фильтры
                                if (provider.searchQuery.isNotEmpty || provider.selectedCategory != 0)
                                  Row(
                                    children: [
                                      if (provider.searchQuery.isNotEmpty)
                                        _buildQuickFilterChip(
                                          label: 'Поиск: "${provider.searchQuery}"',
                                          icon: CupertinoIcons.search,
                                          onTap: provider.clearSearch,
                                        ),
                                      if (provider.selectedCategory != 0)
                                        _buildQuickFilterChip(
                                          label: provider.categories[provider.selectedCategory].name,
                                          icon: provider.categories[provider.selectedCategory].icon,
                                          onTap: () => provider.setSelectedCategory(0),
                                        ),
                                      const Spacer(),
                                      CupertinoButton(
                                        padding: EdgeInsets.zero,
                                        onPressed: provider.clearFilters,
                                        child: Text('Очистить все',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: GameProvider.iosSystemBlue,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),

                        // 🍎 КАТЕГОРИИ
                        SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                          sliver: SliverToBoxAdapter(
                            child: SizedBox(
                              height: 48,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                itemCount: provider.categories.length,
                                itemBuilder: (context, index) {
                                  final category = provider.categories[index];
                                  final isSelected = provider.selectedCategory == index;
                                  return Padding(
                                    padding: EdgeInsets.only(right: index == provider.categories.length - 1 ? 0 : 8),
                                    child: CupertinoButton(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      onPressed: () {
                                        provider.setSelectedCategory(index);
                                        setState(() {
                                          _visibleProjects = 12;
                                        });
                                      },
                                      onLongPress: () => _showCategoryInfo(context, category),
                                      color: isSelected ? category.color.withOpacity(0.9) : CupertinoColors.secondarySystemBackground.resolveFrom(context),
                                      borderRadius: BorderRadius.circular(24),
                                      pressedOpacity: 0.7,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            category.icon,
                                            size: 16,
                                            color: isSelected ? Colors.white : category.color,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              category.name,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: isSelected ? Colors.white : CupertinoColors.label.resolveFrom(context),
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

                        // 🍎 ЗАГОЛОВОК ИГР
                        if (visibleGames.isNotEmpty)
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
                                        Text(
                                          _projectSections[provider.selectedSection],
                                          style: TextStyle(
                                            fontSize: isMobile ? 22 : 26,
                                            fontWeight: FontWeight.w900,
                                            color: CupertinoColors.label.resolveFrom(context),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          provider.selectedSection == 0
                                              ? '${provider.myGames.length} игр в вашей коллекции'
                                              : '${provider.filteredGames.length} игр доступно',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: GameProvider.iosSystemGray2,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Кнопка добавления игры (только не в разделе "Мои игры")
                                  if (provider.selectedSection != 0)
                                    CupertinoButton(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      onPressed: _addNewGame,
                                      color: GameProvider.iosSystemGreen,
                                      borderRadius: BorderRadius.circular(12),
                                      pressedOpacity: 0.7,
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(CupertinoIcons.add, size: 14, color: Colors.white),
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

                        // 🍎 ПУСТОЕ СОСТОЯНИЕ ДЛЯ "МОИ ИГРЫ"
                        if (provider.selectedSection == 0 && provider.myGames.isEmpty)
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
                                          CupertinoIcons.game_controller,
                                          size: 64,
                                          color: GameProvider.iosSystemGray4,
                                        ),
                                        const SizedBox(height: 16),
                                        const Text(
                                          'У вас пока нет игр',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Добавьте игры из других разделов или создайте свою',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: GameProvider.iosSystemGray2,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 24),
                                        SizedBox(
                                          width: double.infinity,
                                          height: 48,
                                          child: CupertinoButton(
                                            onPressed: _addNewGame,
                                            color: GameProvider.iosSystemBlue,
                                            borderRadius: BorderRadius.circular(12),
                                            child: const Text('Добавить игру'),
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

                        // 🍎 СЕТКА ИГР
                        if (visibleGames.isNotEmpty && !(provider.selectedSection == 0 && provider.myGames.isEmpty))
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
                                  final game = visibleGames[index];
                                  return _buildGameCard(game, index, isMobile, context, provider);
                                },
                                childCount: visibleGames.length,
                              ),
                            ),
                          ),

                        // 🍎 ИНДИКАТОР ЗАГРУЗКИ
                        if (_isLoadingMore && _visibleProjects < provider.filteredGames.length)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 32),
                              child: Column(
                                children: [
                                  CupertinoActivityIndicator(
                                    radius: 14,
                                    color: GameProvider.iosSystemBlue,
                                  ),
                                  const SizedBox(height: 12),
                                  Text('Загрузка игр...',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: GameProvider.iosSystemGray2,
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
                                top: BorderSide(color: GameProvider.iosSystemGray5, width: 1),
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
                                const Text('Создаем лучшие мобильные игры',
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
                              color: GameProvider.iosSystemBlue,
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

  Widget _buildStudioHeader(BuildContext context, bool isMobile, bool isTablet, double horizontalPadding, GameProvider provider) {
    return Stack(
      children: [
        // ОБЛОЖКА СТУДИИ
        Positioned.fill(
          child: Image.asset(
            'assets/images/obloga.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      GameProvider.iosSystemBlue.withOpacity(0.9),
                      GameProvider.iosSystemBlue.withOpacity(0.7),
                      CupertinoColors.systemBackground.resolveFrom(context).withOpacity(0.9),
                      CupertinoColors.systemBackground.resolveFrom(context),
                    ],
                  ),
                ),
              );
            },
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
                          child: Image.asset(
                            'assets/images/marincev.png',
                            fit: BoxFit.cover,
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
                          Text('Создаем игры мечты',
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
                          Text('${provider.studioStats.totalProjects} игр • ${provider.studioStats.totalDownloads} скачиваний',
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

                // Кнопка добавления новой игры
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: CupertinoButton(
                    onPressed: _addNewGame,
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CupertinoIcons.add_circled, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Добавить новую игру',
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
              Icon(icon, size: 12, color: GameProvider.iosSystemBlue),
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
              Icon(CupertinoIcons.xmark, size: 12, color: GameProvider.iosSystemGray3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameCard(Game game, int index, bool isMobile, BuildContext context, GameProvider provider) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: CupertinoButton(
        onPressed: () => _showGameDetails(context, game),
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
                    // Изображение игры
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: game.gradient,
                            ),
                          ),
                          child: game.gameImage != null
                              ? Image.asset(
                            game.gameImage!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: CupertinoColors.tertiarySystemBackground.resolveFrom(context),
                              );
                            },
                          )
                              : null,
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

                    // Бейдж "В моих играх"
                    if (game.isInMyGames)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: GameProvider.iosSystemGreen.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(CupertinoIcons.checkmark, size: 10, color: Colors.white),
                              SizedBox(width: 4),
                              Text('МОЯ',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Кнопка добавления/удаления
                    if (!game.isInMyGames && provider.selectedSection != 0)
                      Positioned(
                        top: 12,
                        right: 12,
                        child: CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => provider.addToMyGames(game.id),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.9),
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: Icon(
                              CupertinoIcons.add,
                              size: 16,
                              color: GameProvider.iosSystemBlue,
                            ),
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
                      // Название и рейтинг
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              game.title,
                              style: TextStyle(
                                fontSize: isMobile ? 14 : 15,
                                fontWeight: FontWeight.w700,
                                color: CupertinoColors.label.resolveFrom(context),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(CupertinoIcons.star_fill, size: 12, color: GameProvider.iosSystemOrange),
                              const SizedBox(width: 4),
                              Text(
                                '${game.rating}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: CupertinoColors.label.resolveFrom(context),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Категория
                      Text(
                        game.category,
                        style: TextStyle(
                          fontSize: 11,
                          color: GameProvider.iosSystemGray2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Кнопка действия
                      SizedBox(
                        height: 28,
                        width: double.infinity,
                        child: CupertinoButton(
                          onPressed: () => _showGameDetails(context, game),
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
}

// Диалог добавления новой игры
class AddGameDialog extends StatefulWidget {
  final Function(String, String, String, File?) onAddGame;

  const AddGameDialog({super.key, required this.onAddGame});

  @override
  State<AddGameDialog> createState() => _AddGameDialogState();
}

class _AddGameDialogState extends State<AddGameDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  String _selectedCategory = 'Все игры';
  File? _selectedCoverImage;
  final ImagePicker _picker = ImagePicker();

  final List<String> _categories = [
    'Все игры',
    'Экшен',
    'Стратегии',
    'Головоломки',
    'Казуальные',
    'Гонки',
    'RPG',
    'Симуляторы',
  ];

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
      title: const Text('Добавить новую игру'),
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
              // Название игры
              CupertinoTextField(
                controller: _titleController,
                placeholder: 'Название игры',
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
                placeholder: 'Описание игры',
                maxLines: 3,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CupertinoColors.tertiarySystemBackground.resolveFrom(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: CupertinoColors.systemGrey4.resolveFrom(context)),
                ),
              ),
              const SizedBox(height: 12),
              // Выбор категории
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: CupertinoColors.tertiarySystemBackground.resolveFrom(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: CupertinoColors.systemGrey4.resolveFrom(context)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    icon: Icon(CupertinoIcons.chevron_down,
                        color: CupertinoColors.systemGrey2.resolveFrom(context)),
                    items: _categories.map((category) {
                      return DropdownMenuItem<String>(
                        value: category,
                        child: Text(
                          category,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCategory = value!;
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
            if (_titleController.text.isNotEmpty &&
                _descriptionController.text.isNotEmpty) {
              widget.onAddGame(
                _titleController.text,
                _descriptionController.text,
                _selectedCategory,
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

class GameDetailsPage extends StatefulWidget {
  final Game game;
  final Function()? onAddToMyGames;

  const GameDetailsPage({super.key, required this.game, this.onAddToMyGames});

  @override
  State<GameDetailsPage> createState() => _GameDetailsPageState();
}


class _GameDetailsPageState extends State<GameDetailsPage> {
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
          widget.game.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!widget.game.isInMyGames && widget.onAddToMyGames != null)
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: widget.onAddToMyGames,
                child: Icon(
                  CupertinoIcons.add_circled,
                  size: 22,
                  color: GameProvider.iosSystemGreen,
                ),
              ),
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // 🏆 ШАПКА ИГРЫ
            SliverAppBar(
              expandedHeight: isMobile ? 350 : 400,
              floating: false,
              pinned: false,
              backgroundColor: CupertinoColors.systemBackground.resolveFrom(context),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.pin,
                background: _buildGameHeader(context, isMobile),
              ),
            ),

            // 📱 ОСНОВНАЯ ИНФОРМАЦИЯ
            SliverPadding(
              padding: EdgeInsets.all(isMobile ? 20 : 32),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Кнопка добавления в "Мои игры"
                    if (!widget.game.isInMyGames)
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: CupertinoButton(
                          onPressed: widget.onAddToMyGames,
                          color: GameProvider.iosSystemGreen,
                          borderRadius: BorderRadius.circular(14),
                          child: const Text(
                            'ДОБАВИТЬ В МОИ ИГРЫ',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),

                    if (widget.game.isInMyGames)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: GameProvider.iosSystemGreen.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: GameProvider.iosSystemGreen.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.checkmark_circle_fill,
                              color: GameProvider.iosSystemGreen,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Игра находится в вашей коллекции',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: GameProvider.iosSystemGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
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
                      widget.game.description,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.4,
                        color: CupertinoColors.secondaryLabel,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Особенности
                    const Text(
                      'Особенности',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Column(
                      children: widget.game.features.map((feature) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                CupertinoIcons.checkmark_circle_fill,
                                color: GameProvider.iosSystemGreen,
                                size: 18,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  feature,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameHeader(BuildContext context, bool isMobile) {
    return Stack(
      children: [
        // Фоновое изображение
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: widget.game.gradient,
              ),
            ),
            child: widget.game.gameImage != null
                ? Image.asset(
              widget.game.gameImage!,
              fit: BoxFit.cover,
            )
                : null,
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
              // Категория
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.game.category.toUpperCase(),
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
                widget.game.title,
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

              // Статистика
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  // Рейтинг
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          CupertinoIcons.star_fill,
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${widget.game.rating}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Загрузки
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      widget.game.downloads,
                      style: const TextStyle(
                        fontSize: 14,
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
      ],
    );
  }
}