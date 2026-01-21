import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/utils/screen_constants.dart';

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
    this.width = 320.0,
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
    final isMobile = ScreenConstants.isMobile(context);
    final isTablet = ScreenConstants.isTablet(context);
    final isDesktop = ScreenConstants.isDesktop(context);

    // Адаптивные размеры - ВСЕ значения double!
    final headerMargin = EdgeInsets.all(isMobile ? 16.0 : 20.0);
    final headerPadding = EdgeInsets.all(isMobile ? 16.0 : 20.0);
    final titlePadding = EdgeInsets.symmetric(
      horizontal: isMobile ? 16.0 : 20.0,
      vertical: isMobile ? 10.0 : 12.0,
    );
    final titleFontSize = isMobile ? 20.0 : 22.0;
    final iconSize = isMobile ? 20.0 : 22.0;
    final borderRadius = BorderRadius.circular(isMobile ? 12.0 : 16.0);

    return Container(
      margin: headerMargin,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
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
        padding: headerPadding,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Заголовок с градиентом
            Container(
              padding: titlePadding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(isMobile ? 10.0 : 12.0),
                gradient: LinearGradient(
                  colors: [
                    CupertinoColors.systemBlue,
                    CupertinoColors.systemPurple,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.chart_bar_alt_fill,
                    color: CupertinoColors.white,
                    size: iconSize,
                  ),
                  SizedBox(width: isMobile ? 10.0 : 12.0),
                  Text(
                    'Тренды',
                    style: TextStyle(
                      fontSize: titleFontSize,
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
              minSize: 0.0,
              child: Container(
                width: isMobile ? 40.0 : 44.0,
                height: isMobile ? 40.0 : 44.0,
                decoration: BoxDecoration(
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.secondarySystemGroupedBackground,
                    context,
                  ),
                  borderRadius: BorderRadius.circular(isMobile ? 10.0 : 12.0),
                  border: Border.all(
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.systemFill,
                      context,
                    ).withOpacity(0.3),
                    width: 1.0,
                  ),
                ),
                child: Icon(
                  CupertinoIcons.arrow_clockwise,
                  size: isMobile ? 18.0 : 20.0,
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
    final isMobile = ScreenConstants.isMobile(context);
    final isTablet = ScreenConstants.isTablet(context);
    final isDesktop = ScreenConstants.isDesktop(context);

    // Адаптивные размеры - ВСЕ значения double!
    final cardMargin = EdgeInsets.only(
      left: isMobile ? 16.0 : 20.0,
      right: isMobile ? 16.0 : 20.0,
      bottom: index == _trends.length - 1 ? (isMobile ? 16.0 : 20.0) : (isMobile
          ? 8.0
          : 12.0),
    );

    final cardPadding = EdgeInsets.all(isMobile ? 16.0 : 20.0);
    final borderRadius = BorderRadius.circular(isMobile ? 12.0 : 16.0);

    // Размеры элементов - ВСЕ значения double!
    final numberSize = isMobile ? 36.0 : isTablet ? 40.0 : 44.0;
    final numberFontSize = isMobile ? 16.0 : isTablet ? 17.0 : 18.0;

    final categoryFontSize = isMobile ? 12.0 : isTablet ? 13.0 : 14.0;
    final titleFontSize = isMobile ? 15.0 : isTablet ? 16.0 : 17.0;

    final tagFontSize = isMobile ? 13.0 : isTablet ? 14.0 : 15.0;
    final countFontSize = isMobile ? 14.0 : isTablet ? 15.0 : 16.0;

    final iconSize = isMobile ? 13.0 : isTablet ? 14.0 : 15.0;
    final smallIconSize = isMobile ? 12.0 : 13.0;

    return Container(
      margin: cardMargin,
      child: CupertinoButton(
        onPressed: () {
          HapticFeedback.selectionClick();
          widget.onTrendTap?.call(trend.tag != null ? '#${trend.tag}' : trend.title);
        },
        padding: EdgeInsets.zero,
        pressedOpacity: 0.7,
        borderRadius: borderRadius,
        child: Container(
          width: double.infinity,
          padding: cardPadding,
          decoration: BoxDecoration(
            color: CupertinoDynamicColor.resolve(
              CupertinoColors.secondarySystemGroupedBackground,
              context,
            ),
            borderRadius: borderRadius,
            boxShadow: [
              BoxShadow(
                color: CupertinoColors.black.withOpacity(0.03),
                blurRadius: isDesktop ? 12.0 : isTablet ? 10.0 : 8.0,
                offset: const Offset(0.0, 2.0),
              ),
            ],
            border: Border.all(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.systemFill,
                context,
              ).withOpacity(0.1),
              width: 1.0,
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
                    width: numberSize,
                    height: numberSize,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                          isMobile ? 8.0 : 10.0),
                      gradient: LinearGradient(
                        colors: [
                          trend.categoryColor ?? CupertinoColors.systemBlue,
                          trend.categoryColor?.withOpacity(0.8) ??
                              CupertinoColors.systemBlue.withOpacity(0.8),
                        ],
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontSize: numberFontSize,
                          fontWeight: FontWeight.w800,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(width: isMobile ? 12.0 : 16.0),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Категория
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isMobile ? 10.0 : 12.0,
                                  vertical: isMobile ? 5.0 : 6.0,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                      isMobile ? 6.0 : 8.0),
                                  color: (trend.categoryColor ??
                                      CupertinoColors.systemBlue)
                                      .withOpacity(0.1),
                                ),
                                child: Text(
                                  trend.category,
                                  style: TextStyle(
                                    fontSize: categoryFontSize,
                                    fontWeight: FontWeight.w700,
                                    color: trend.categoryColor ??
                                        CupertinoColors.systemBlue,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),

                            if (trend.isPromoted && !isMobile) ...[
                              SizedBox(width: isMobile ? 8.0 : 12.0),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isMobile ? 8.0 : 10.0,
                                  vertical: isMobile ? 4.0 : 5.0,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                      isMobile ? 6.0 : 8.0),
                                  color: CupertinoColors.systemOrange.withOpacity(0.1),
                                  border: Border.all(
                                    color: CupertinoColors.systemOrange.withOpacity(0.2),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      CupertinoIcons.flame_fill,
                                      size: smallIconSize,
                                      color: CupertinoColors.systemOrange,
                                    ),
                                    SizedBox(width: isMobile ? 4.0 : 6.0),
                                    Text(
                                      'ТРЕНД',
                                      style: TextStyle(
                                        fontSize: isMobile ? 10.0 : 11.0,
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
                        SizedBox(height: isMobile ? 12.0 : 14.0),

                        // Заголовок
                        Text(
                          trend.title,
                          style: TextStyle(
                            fontSize: titleFontSize,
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

              SizedBox(height: isMobile ? 16.0 : 18.0),

              // Статистика - ИСПРАВЛЕННАЯ СЕКЦИЯ С ПЕРЕПОЛНЕНИЕМ
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Хештег (если есть)
                  if (trend.tag != null) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 12.0),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 12.0 : 14.0,
                          vertical: isMobile ? 6.0 : 8.0,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                              isMobile ? 10.0 : 12.0),
                          color: (trend.categoryColor ??
                              CupertinoColors.systemBlue)
                              .withOpacity(0.05),
                          border: Border.all(
                            color: (trend.categoryColor ??
                                CupertinoColors.systemBlue)
                                .withOpacity(0.1),
                            width: 1.0,
                          ),
                        ),
                        child: Text(
                          '#${trend.tag!}',
                          style: TextStyle(
                            fontSize: tagFontSize,
                            fontWeight: FontWeight.w600,
                            color: trend.categoryColor ??
                                CupertinoColors.systemBlue,
                          ),
                        ),
                      ),
                    ),
                  ],

                  // Количество постов и рост в одной строке
                  Row(
                    children: [
                      // Количество постов
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(isMobile ? 5.0 : 6.0),
                              decoration: BoxDecoration(
                                color: CupertinoDynamicColor.resolve(
                                  CupertinoColors
                                      .tertiarySystemGroupedBackground,
                                  context,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                CupertinoIcons.chart_bar_fill,
                                size: iconSize,
                                color: CupertinoDynamicColor.resolve(
                                  CupertinoColors.secondaryLabel,
                                  context,
                                ),
                              ),
                            ),
                            SizedBox(width: isMobile ? 8.0 : 10.0),
                            Expanded(
                              child: Text(
                                _formatCount(trend.postCount),
                                style: TextStyle(
                                  fontSize: countFontSize,
                                  fontWeight: FontWeight.w700,
                                  color: CupertinoDynamicColor.resolve(
                                    CupertinoColors.label,
                                    context,
                                  ),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(width: isMobile ? 12.0 : 16.0),

                      // Рост
                      Container(
                        constraints: BoxConstraints(
                          maxWidth: isMobile ? 100.0 : 120.0,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 10.0 : 12.0,
                          vertical: isMobile ? 6.0 : 8.0,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                              isMobile ? 10.0 : 12.0),
                          color: trend.growthRate >= 0.0
                              ? CupertinoColors.systemGreen.withOpacity(0.1)
                              : CupertinoColors.systemRed.withOpacity(0.1),
                          border: Border.all(
                            color: trend.growthRate >= 0.0
                                ? CupertinoColors.systemGreen.withOpacity(0.2)
                                : CupertinoColors.systemRed.withOpacity(0.2),
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              trend.growthRate >= 0.0
                                  ? CupertinoIcons.arrow_up_right
                                  : CupertinoIcons.arrow_down_right,
                              size: smallIconSize,
                              color: trend.growthRate >= 0.0
                                  ? CupertinoColors.systemGreen
                                  : CupertinoColors.systemRed,
                            ),
                            SizedBox(width: isMobile ? 4.0 : 6.0),
                            Flexible(
                              child: Text(
                                '${trend.growthRate.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontSize: countFontSize,
                                  fontWeight: FontWeight.w700,
                                  color: trend.growthRate >= 0.0
                                      ? CupertinoColors.systemGreen
                                      : CupertinoColors.systemRed,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
    final isMobile = ScreenConstants.isMobile(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16.0 : 20.0),
      child: Column(
        children: List.generate(
          3,
              (index) => Container(
                margin: EdgeInsets.only(bottom: isMobile ? 8.0 : 12.0),
                padding: EdgeInsets.all(isMobile ? 16.0 : 20.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(isMobile ? 12.0 : 16.0),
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
                      width: isMobile ? 36.0 : 40.0,
                      height: isMobile ? 36.0 : 40.0,
                      decoration: BoxDecoration(
                        color: CupertinoDynamicColor.resolve(
                          CupertinoColors.tertiarySystemGroupedBackground,
                          context,
                        ),
                        borderRadius: BorderRadius.circular(
                            isMobile ? 8.0 : 10.0),
                      ),
                    ),
                    SizedBox(width: isMobile ? 12.0 : 16.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: isMobile ? 80.0 : 100.0,
                            height: isMobile ? 24.0 : 28.0,
                            decoration: BoxDecoration(
                              color: CupertinoDynamicColor.resolve(
                                CupertinoColors.tertiarySystemGroupedBackground,
                                context,
                              ),
                              borderRadius: BorderRadius.circular(
                                  isMobile ? 8.0 : 10.0),
                            ),
                          ),
                          SizedBox(height: isMobile ? 12.0 : 14.0),
                          Container(
                            width: double.infinity,
                            height: isMobile ? 16.0 : 18.0,
                            decoration: BoxDecoration(
                              color: CupertinoDynamicColor.resolve(
                                CupertinoColors.tertiarySystemGroupedBackground,
                                context,
                              ),
                              borderRadius: BorderRadius.circular(4.0),
                            ),
                          ),
                          SizedBox(height: isMobile ? 8.0 : 10.0),
                          Container(
                            width: isMobile ? 200.0 : 220.0,
                            height: isMobile ? 16.0 : 18.0,
                            decoration: BoxDecoration(
                              color: CupertinoDynamicColor.resolve(
                                CupertinoColors.tertiarySystemGroupedBackground,
                                context,
                              ),
                              borderRadius: BorderRadius.circular(4.0),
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
    final isMobile = ScreenConstants.isMobile(context);
    final isTablet = ScreenConstants.isTablet(context);

    // Адаптивные размеры - ВСЕ значения double!
    final padding = EdgeInsets.all(isMobile ? 32.0 : 40.0);
    final iconSize = isMobile ? 80.0 : 100.0;
    final iconFontSize = isMobile ? 36.0 : 44.0;
    final titleFontSize = isMobile ? 20.0 : 24.0;
    final messageFontSize = isMobile ? 15.0 : 16.0;
    final buttonFontSize = isMobile ? 16.0 : 17.0;
    final borderRadius = BorderRadius.circular(isMobile ? 14.0 : 16.0);

    return Center(
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: iconSize,
              height: iconSize,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(isMobile ? 20.0 : 24.0),
                gradient: LinearGradient(
                  colors: [
                    CupertinoColors.systemBlue.withOpacity(0.1),
                    CupertinoColors.systemPurple.withOpacity(0.1),
                  ],
                ),
              ),
              child: Icon(
                CupertinoIcons.chart_bar_square,
                size: iconFontSize,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBlue,
                  context,
                ),
              ),
            ),
            SizedBox(height: isMobile ? 24.0 : 28.0),
            Text(
              'Нет трендов',
              style: TextStyle(
                fontSize: titleFontSize,
                fontWeight: FontWeight.w800,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.label,
                  context,
                ),
              ),
            ),
            SizedBox(height: isMobile ? 12.0 : 16.0),
            Text(
              'Обновите, чтобы увидеть популярные темы',
              style: TextStyle(
                fontSize: messageFontSize,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.secondaryLabel,
                  context,
                ),
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: isMobile ? 28.0 : 32.0),
            CupertinoButton(
              onPressed: _loadTrends,
              borderRadius: borderRadius,
              color: CupertinoColors.systemBlue,
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 32.0 : 40.0,
                vertical: isMobile ? 14.0 : 16.0,
              ),
              child: Text(
                'Обновить',
                style: TextStyle(
                  fontSize: buttonFontSize,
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
    final isMobile = ScreenConstants.isMobile(context);
    final isTablet = ScreenConstants.isTablet(context);

    // Адаптивные размеры - ВСЕ значения double!
    final padding = EdgeInsets.all(isMobile ? 16.0 : 20.0);
    final borderRadius = BorderRadius.circular(isMobile ? 14.0 : 16.0);
    final buttonPadding = EdgeInsets.symmetric(
        vertical: isMobile ? 16.0 : 18.0);
    final fontSize = isMobile ? 16.0 : 17.0;
    final iconSize = isMobile ? 18.0 : 20.0;

    return Padding(
      padding: padding,
      child: CupertinoButton(
        onPressed: () {
          HapticFeedback.selectionClick();
          widget.onShowMore?.call();
        },
        borderRadius: borderRadius,
        padding: buttonPadding,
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
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBlue,
                  context,
                ),
              ),
            ),
            SizedBox(width: isMobile ? 8.0 : 10.0),
            Icon(
              CupertinoIcons.chevron_right,
              size: iconSize,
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
    final isMobile = ScreenConstants.isMobile(context);
    final isTablet = ScreenConstants.isTablet(context);
    final isDesktop = ScreenConstants.isDesktop(context);

    // Адаптивная ширина
    double actualWidth;
    if (isMobile) {
      actualWidth = double.infinity;
    } else if (isTablet) {
      actualWidth = widget.width ?? 320.0;
    } else {
      actualWidth = ScreenConstants.rightSidebarWidth;
    }

    return Container(
      width: actualWidth,
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(
          CupertinoColors.systemGroupedBackground,
          context,
        ),
        border: isDesktop
            ? Border(
          left: BorderSide(
            color: CupertinoDynamicColor.resolve(
              CupertinoColors.systemFill,
              context,
            ),
            width: 0.5,
          ),
        )
            : null,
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
              padding: EdgeInsets.only(top: isMobile ? 8.0 : 12.0),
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