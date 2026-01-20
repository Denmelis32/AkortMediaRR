import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Модель тренда
class Trend {
  final String id;
  final String category;
  final String title;
  final int postCount;
  final bool isPromoted;
  final String? tag;
  final double growthRate;
  final Color? categoryColor;

  Trend({
    required this.id,
    required this.category,
    required this.title,
    required this.postCount,
    this.isPromoted = false,
    this.tag,
    this.growthRate = 0.0,
    this.categoryColor,
  });
}

class TrendingSidebar extends StatefulWidget {
  final VoidCallback? onShowMore;
  final Function(String)? onTrendTap;
  final double? width;
  final bool showHeader;

  const TrendingSidebar({
    super.key,
    this.onShowMore,
    this.onTrendTap,
    this.width = 320,
    this.showHeader = true,
  });

  @override
  State<TrendingSidebar> createState() => _TrendingSidebarState();
}

class _TrendingSidebarState extends State<TrendingSidebar> {
  // 📊 Данные трендов
  List<Trend> _trends = [];
  bool _isLoading = false;
  final ScrollController _scrollController = ScrollController();

  // Цвета категорий
  final List<Color> _categoryColors = [
    CupertinoColors.systemBlue,
    CupertinoColors.systemPurple,
    CupertinoColors.systemGreen,
    CupertinoColors.systemOrange,
    CupertinoColors.systemPink,
    CupertinoColors.systemYellow,
  ];

  @override
  void initState() {
    super.initState();
    _loadTrends();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // 📊 Загрузка данных трендов
  Future<void> _loadTrends() async {
    setState(() => _isLoading = true);

    await Future.delayed(const Duration(milliseconds: 800));

    setState(() {
      _trends = [
        Trend(
          id: '1',
          category: 'Flutter',
          title: 'Flutter 3.0 выходит на iOS',
          postCount: 85400,
          tag: 'FlutterDev',
          growthRate: 24.5,
          categoryColor: _categoryColors[0],
        ),
        Trend(
          id: '2',
          category: 'AI',
          title: 'Новые возможности AI в разработке',
          postCount: 120500,
          tag: 'ArtificialIntelligence',
          isPromoted: true,
          growthRate: 42.3,
          categoryColor: _categoryColors[1],
        ),
        Trend(
          id: '3',
          category: 'Дизайн',
          title: 'iOS 18: новые принципы минимализма',
          postCount: 98300,
          tag: 'iOSDesign',
          growthRate: 18.7,
          categoryColor: _categoryColors[2],
        ),
        Trend(
          id: '4',
          category: 'Dev',
          title: 'SwiftUI против Flutter - анализ',
          postCount: 67300,
          tag: 'MobileDev',
          growthRate: 12.9,
          categoryColor: _categoryColors[3],
        ),
        Trend(
          id: '5',
          category: 'Программирование',
          title: 'Новые фичи Dart 3.0',
          postCount: 45600,
          tag: 'DartLang',
          growthRate: 8.3,
          categoryColor: _categoryColors[0],
        ),
        Trend(
          id: '6',
          category: 'Безопасность',
          title: 'Защита данных в мобильных приложениях',
          postCount: 32100,
          tag: 'Security',
          growthRate: 15.2,
          categoryColor: _categoryColors[1],
        ),
      ];
      _isLoading = false;
    });
  }

  // 📊 Форматирование чисел
  String _formatCount(int count) {
    if (count < 1000) return count.toString();
    if (count < 10000) return '${(count / 1000).toStringAsFixed(1)}K';
    if (count < 1000000) return '${(count / 1000).toStringAsFixed(0)}K';
    return '${(count / 1000000).toStringAsFixed(1)}M';
  }

  // ==================== ШАПКА ====================
  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16), // Закругленные углы
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            CupertinoColors.systemBlue.withOpacity(0.08),
            CupertinoColors.systemPurple.withOpacity(0.08),
          ],
        ),
        border: Border.all(
          color: CupertinoDynamicColor.resolve(
            CupertinoColors.systemFill,
            context,
          ).withOpacity(0.2),
          width: 0.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Заголовок с градиентом
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12), // Закругленные углы
                gradient: LinearGradient(
                  colors: [
                    CupertinoColors.systemBlue,
                    CupertinoColors.systemPurple,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: CupertinoColors.systemBlue.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.chart_bar_alt_fill,
                    color: CupertinoColors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Тренды',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: CupertinoColors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),

            // Кнопка обновления
            CupertinoButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                _loadTrends();
              },
              padding: EdgeInsets.zero,
              minSize: 0,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.secondarySystemGroupedBackground,
                    context,
                  ),
                  borderRadius: BorderRadius.circular(12), // Закругленные углы
                  border: Border.all(
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.systemFill,
                      context,
                    ).withOpacity(0.3),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: CupertinoColors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  CupertinoIcons.arrow_clockwise,
                  size: 18,
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.systemBlue,
                    context,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== КАРТОЧКА ТРЕНДА ====================
  Widget _buildTrendCard(Trend trend, int index, BuildContext context) {
    final bgColor = CupertinoDynamicColor.resolve(
      CupertinoColors.secondarySystemGroupedBackground,
      context,
    );

    return Container(
      margin: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: index == _trends.length - 1 ? 16 : 8,
      ),
      child: CupertinoButton(
        onPressed: () {
          HapticFeedback.selectionClick();
          widget.onTrendTap?.call(trend.tag != null ? '#${trend.tag}' : trend.title);
        },
        padding: EdgeInsets.zero,
        pressedOpacity: 0.7,
        borderRadius: BorderRadius.circular(16), // Закругленные углы
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16), // Закругленные углы
            boxShadow: [
              BoxShadow(
                color: CupertinoColors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
            border: Border.all(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.systemFill,
                context,
              ).withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Номер тренда и основная информация
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Номер с градиентом
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10), // Закругленные углы
                      gradient: LinearGradient(
                        colors: [
                          trend.categoryColor ?? CupertinoColors.systemBlue,
                          trend.categoryColor?.withOpacity(0.8) ??
                              CupertinoColors.systemBlue.withOpacity(0.8),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (trend.categoryColor ?? CupertinoColors.systemBlue)
                              .withOpacity(0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Категория
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8), // Закругленные углы
                                color: (trend.categoryColor ??
                                    CupertinoColors.systemBlue)
                                    .withOpacity(0.1),
                              ),
                              child: Text(
                                trend.category,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color:
                                  trend.categoryColor ?? CupertinoColors.systemBlue,
                                ),
                              ),
                            ),
                            if (trend.isPromoted) ...[
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6), // Закругленные углы
                                  color: CupertinoColors.systemOrange.withOpacity(0.1),
                                  border: Border.all(
                                    color: CupertinoColors.systemOrange.withOpacity(0.2),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      CupertinoIcons.flame_fill,
                                      size: 12,
                                      color: CupertinoColors.systemOrange,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'ТРЕНД',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: CupertinoColors.systemOrange,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Заголовок
                        Text(
                          trend.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: CupertinoDynamicColor.resolve(
                              CupertinoColors.label,
                              context,
                            ),
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Статистика
              Row(
                children: [
                  // Хештег
                  if (trend.tag != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10), // Закругленные углы
                        color: (trend.categoryColor ?? CupertinoColors.systemBlue)
                            .withOpacity(0.05),
                        border: Border.all(
                          color: (trend.categoryColor ?? CupertinoColors.systemBlue)
                              .withOpacity(0.1),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '#${trend.tag!}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: trend.categoryColor ?? CupertinoColors.systemBlue,
                        ),
                      ),
                    ),

                  const Spacer(),

                  // Количество постов
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: CupertinoDynamicColor.resolve(
                            CupertinoColors.tertiarySystemGroupedBackground,
                            context,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          CupertinoIcons.chart_bar_fill,
                          size: 13,
                          color: CupertinoDynamicColor.resolve(
                            CupertinoColors.secondaryLabel,
                            context,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatCount(trend.postCount),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: CupertinoDynamicColor.resolve(
                            CupertinoColors.label,
                            context,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(width: 14),

                  // Рост
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10), // Закругленные углы
                      color: trend.growthRate >= 0
                          ? CupertinoColors.systemGreen.withOpacity(0.1)
                          : CupertinoColors.systemRed.withOpacity(0.1),
                      border: Border.all(
                        color: trend.growthRate >= 0
                            ? CupertinoColors.systemGreen.withOpacity(0.2)
                            : CupertinoColors.systemRed.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          trend.growthRate >= 0
                              ? CupertinoIcons.arrow_up_right
                              : CupertinoIcons.arrow_down_right,
                          size: 12,
                          color: trend.growthRate >= 0
                              ? CupertinoColors.systemGreen
                              : CupertinoColors.systemRed,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${trend.growthRate.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: trend.growthRate >= 0
                                ? CupertinoColors.systemGreen
                                : CupertinoColors.systemRed,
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
    );
  }

  // ==================== ИНДИКАТОР ЗАГРУЗКИ ====================
  Widget _buildSkeletonLoader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: List.generate(
          3,
              (index) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16), // Закругленные углы
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.secondarySystemGroupedBackground,
                context,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: CupertinoDynamicColor.resolve(
                          CupertinoColors.tertiarySystemGroupedBackground,
                          context,
                        ),
                        borderRadius: BorderRadius.circular(10), // Закругленные углы
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 80,
                            height: 24,
                            decoration: BoxDecoration(
                              color: CupertinoDynamicColor.resolve(
                                CupertinoColors.tertiarySystemGroupedBackground,
                                context,
                              ),
                              borderRadius: BorderRadius.circular(8), // Закругленные углы
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            height: 16,
                            decoration: BoxDecoration(
                              color: CupertinoDynamicColor.resolve(
                                CupertinoColors.tertiarySystemGroupedBackground,
                                context,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 200,
                            height: 16,
                            decoration: BoxDecoration(
                              color: CupertinoDynamicColor.resolve(
                                CupertinoColors.tertiarySystemGroupedBackground,
                                context,
                              ),
                              borderRadius: BorderRadius.circular(4),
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
      ),
    );
  }

  // ==================== ПУСТОЕ СОСТОЯНИЕ ====================
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20), // Закругленные углы
                gradient: LinearGradient(
                  colors: [
                    CupertinoColors.systemBlue.withOpacity(0.1),
                    CupertinoColors.systemPurple.withOpacity(0.1),
                  ],
                ),
              ),
              child: Icon(
                CupertinoIcons.chart_bar_square,
                size: 36,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBlue,
                  context,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Нет трендов',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.label,
                  context,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Обновите, чтобы увидеть популярные темы',
              style: TextStyle(
                fontSize: 15,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.secondaryLabel,
                  context,
                ),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            CupertinoButton(
              onPressed: _loadTrends,
              borderRadius: BorderRadius.circular(14), // Закругленные углы
              color: CupertinoColors.systemBlue,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              child: const Text(
                'Обновить',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== КНОПКА "ПОКАЗАТЬ ВСЕ" ====================
  Widget _buildShowMoreButton() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: CupertinoButton(
        onPressed: () {
          HapticFeedback.selectionClick();
          widget.onShowMore?.call();
        },
        borderRadius: BorderRadius.circular(14), // Закругленные углы
        padding: const EdgeInsets.symmetric(vertical: 16),
        color: CupertinoDynamicColor.resolve(
          CupertinoColors.secondarySystemGroupedBackground,
          context,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Показать все тренды',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBlue,
                  context,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              CupertinoIcons.chevron_right,
              size: 18,
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.systemBlue,
                context,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(
          CupertinoColors.systemGroupedBackground,
          context,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Шапка с градиентом и закругленными углами
          if (widget.showHeader) _buildHeader(),

          // Контент
          Expanded(
            child: _isLoading
                ? _buildSkeletonLoader()
                : _trends.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(top: 8),
              itemCount: _trends.length,
              itemBuilder: (context, index) {
                return _buildTrendCard(_trends[index], index, context);
              },
            ),
          ),

          // Кнопка "Показать все"
          _buildShowMoreButton(),
        ],
      ),
    );
  }
}