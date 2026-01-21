import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/utils/screen_constants.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/news_providers/news_provider.dart';
import '../fixed_news_cards/fixed_news_card.dart';
import '../trendingSidebar/trendingSidebar.dart';

class NewsPage extends StatefulWidget {
  final VoidCallback onLogout;

  const NewsPage({
    super.key,
    required this.onLogout,
  });

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // 🎯 КОНТРОЛЛЕРЫ И ФОКУС-НОДЫ
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _hashtagsController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _descriptionFocusNode = FocusNode();
  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _hashtagsFocusNode = FocusNode();

  // 🎯 СОСТОЯНИЕ
  bool _isCreatingPost = false;
  bool _isExpanded = false;
  bool _isInitialLoad = true;
  bool _isKeyboardVisible = false;
  String? _selectedImagePath;
  Timer? _autoRefreshTimer;
  late AnimationController _expandAnimationController;
  late Animation<double> _expandAnimation;/ 🎯 КАТЕГОРИИ
  iint _currentCategoryIndex = 0;
  final List<String> _categories = ['Лента', 'Репосты', 'Подписки', 'Избранное'];
  final List<IconData> _categoryIcons = [
    CupertinoIcons.news,
    CupertinoIcons.arrow_2_squarepath,
    CupertinoIcons.person_2,
    CupertinoIcons.bookmark,
  ];

  // 🎯 iOS ЦВЕТА С CupertinoDynamicColor
  final List<Color> _categoryColors = [
    CupertinoColors.systemBlue,
    CupertinoColors.systemPurple,
    CupertinoColors.systemGreen,
    CupertinoColors.systemOrange,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // 🎯 ИНИЦИАЛИЗАЦИЯ АНИМАЦИЙ
    _expandAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _expandAnimation = CurvedAnimation(
      parent: _expandAnimationController,
      curve: Curves.easeInOut,
    );

    // 🎯 НАСТРОЙКА СЛУШАТЕЛЕЙ
    _setupListeners();
    _initializeApp();
    _setupAutoRefresh();
  }

  void _setupListeners() {
    _scrollController.addListener(_scrollListener);

    _descriptionFocusNode.addListener(() {
      if (_descriptionFocusNode.hasFocus && !_isExpanded && mounted) {
        _expandForm();
      }
    });

    // 🎯 СЛУШАТЕЛЬ КЛАВИАТУРЫ
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final viewInsets = MediaQuery.of(context).viewInsets;
      _isKeyboardVisible = viewInsets.bottom > 0;
    });
  }

  Future<void> _initializeApp() async {
    if (!mounted) return;

    final context = this.context;
    if (!context.mounted) return;

    final newsProvider = context.read<NewsProvider>();
    final authProvider = context.read<AuthProvider>();

    try {
      if (authProvider.isAuthenticated) {
        await _safeGetProfile(authProvider);
      } else {
        final isAuthenticated = await authProvider.checkAuth();
        if (isAuthenticated && mounted) {
          await _safeGetProfile(authProvider);
        }
      }

      if (mounted) {
        newsProvider.setAuthProvider(authProvider);
        await newsProvider.loadNews();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Ошибка инициализации: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isInitialLoad = false;
        });
      }
    }
  }

  // 🎯 БЕЗОПАСНОЕ ПОЛУЧЕНИЕ ПРОФИЛЯ
  Future<void> _safeGetProfile(AuthProvider authProvider) async {
    try {
      final profileResult = await authProvider.getProfile();
      if (profileResult['success'] == true) {
        if (kDebugMode) {
          print('📋 Профиль получен успешно (тихая загрузка)');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Ошибка получения профиля: $e');
      }
    }
  }

  void _setupAutoRefresh() {
    _autoRefreshTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      if (mounted && _currentCategoryIndex == 0) {
        final context = this.context;
        if (context.mounted) {
          context.read<NewsProvider>().refreshNews();
        }
      }
    });
  }

  void _scrollListener() {
    if (!_scrollController.hasClients || !mounted) return;

    if (_scrollController.offset >=
        _scrollController.position.maxScrollExtent - 200 &&
        !_scrollController.position.outOfRange) {
      _loadMoreNews();
    }
  }

  Future<void> _loadMoreNews() async {
    if (!mounted) return;

    final context = this.context;
    if (!context.mounted) return;

    final newsProvider = context.read<NewsProvider>();
    if (newsProvider.hasMoreNews &&
        !newsProvider.isLoadingMore &&
        !newsProvider.isLoading) {
      try {
        await newsProvider.loadMoreNews();
      } catch (e) {
        if (kDebugMode) {
          print('Ошибка загрузки дополнительных новостей: $e');
        }
      }
    }
  }

  // 🎯 КАТЕГОРИИ В СТИЛЕ APPLE (НАД ФОРМОЙ СОЗДАНИЯ ПОСТА)
  Widget _buildCategories() {
    final isMobile = ScreenConstants.isMobile(context);
    final isDesktop = ScreenConstants.isDesktop(context);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16.0 : 0.0,
        vertical: 8.0,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: ScreenConstants.maxFeedWidth,
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(_categories.length, (index) {
              final isActive = _currentCategoryIndex == index;
              return Padding(
                padding: EdgeInsets.only(right: 12.0),
                child: CupertinoButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _currentCategoryIndex = index;
                    });
                    _collapseForm();
                  },
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  borderRadius: BorderRadius.circular(20.0),
                  color: isActive
                      ? _categoryColors[index]
                      : CupertinoDynamicColor.resolve(
                    CupertinoColors.secondarySystemBackground,
                    context,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _categoryIcons[index],
                        size: 14.0,
                        color: isActive
                            ? CupertinoColors.white
                            : CupertinoDynamicColor.resolve(
                          CupertinoColors.secondaryLabel,
                          context,
                        ),
                      ),
                      SizedBox(width: 6.0),
                      Text(
                        _categories[index],
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w500,
                          color: isActive
                              ? CupertinoColors.white
                              : CupertinoDynamicColor.resolve(
                            CupertinoColors.label,
                            context,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  // 🎯 КНОПКА СОЗДАНИЯ ПОСТА В СТИЛЕ APPLE
  Widget _buildCreatePostButton() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final isLoggedIn = authProvider.isAuthenticated;
        final userName = authProvider.user?.username ?? 'Пользователь';
        final displayName = userName.isNotEmpty ? userName[0].toUpperCase() : '?';
        final isMobile = ScreenConstants.isMobile(context);

        if (!isLoggedIn) {
          return SizedBox.shrink();
        }

        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 16.0 : 0.0,
            vertical: 8.0,
          ),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: ScreenConstants.maxFeedWidth,
            ),
            child: CupertinoButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                _expandForm();
              },
              padding: EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 12.0,
              ),
              borderRadius: BorderRadius.circular(12.0),
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.systemBackground,
                context,
              ),
              child: Row(
                children: [
                  // Аватар пользователя
                  Container(
                    width: 36.0,
                    height: 36.0,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          CupertinoColors.systemBlue,
                          CupertinoColors.systemPurple,
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        displayName,
                        style: TextStyle(
                          color: CupertinoColors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.0,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(width: 12.0),

                  // Текст приглашения
                  Expanded(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 14.0, vertical: 10.0),
                      decoration: BoxDecoration(
                        color: CupertinoDynamicColor.resolve(
                          CupertinoColors.secondarySystemBackground,
                          context,
                        ),
                        borderRadius: BorderRadius.circular(18.0),
                        border: Border.all(
                          color: CupertinoDynamicColor.resolve(
                            CupertinoColors.systemFill,
                            context,
                          ),
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        'Что у вас нового?',
                        style: TextStyle(
                          fontSize: 15.0,
                          color: CupertinoDynamicColor.resolve(
                            CupertinoColors.secondaryLabel,
                            context,
                          ),
                        ),
                      ),
                    ),
                  ),

                  SizedBox(width: 12.0),

                  // Иконки действий
                  Container(
                    width: 36.0,
                    height: 36.0,
                    decoration: BoxDecoration(
                      color: CupertinoDynamicColor.resolve(
                        CupertinoColors.systemGrey6,
                        context,
                      ),
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Center(
                      child: Icon(
                        CupertinoIcons.photo_fill_on_rectangle_fill,
                        size: 18.0,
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
          ),
        );
      },
    );
  }

  // 🎯 РАЗВЕРНУТАЯ ФОРМА СОЗДАНИЯ ПОСТА
  Widget _buildExpandedForm() {
    final characterCount = _descriptionController.text.length;
    final maxCharacters = 435;
    final isMobile = ScreenConstants.isMobile(context);

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isMobile ? 16.0 : 0.0,
        vertical: 8.0,
      ),
      constraints: BoxConstraints(
        maxWidth: ScreenConstants.maxFeedWidth,
      ),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(
          CupertinoColors.systemBackground,
          context,
        ),
        borderRadius: BorderRadius.circular(14.0),
        boxShadow: [
          BoxShadow(
            color: CupertinoColors.black.withOpacity(0.08),
            blurRadius: 12.0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Заголовок формы
          Padding(
            padding: EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  width: 32.0,
                  height: 32.0,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        CupertinoColors.systemBlue,
                        CupertinoColors.systemPurple,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Center(
                    child: Icon(
                      CupertinoIcons.pencil_outline,
                      size: 16.0,
                      color: CupertinoColors.white,
                    ),
                  ),
                ),
                SizedBox(width: 12.0),
                Expanded(
                  child: Text(
                    'Новый пост',
                    style: TextStyle(
                      fontSize: 18.0,
                      fontWeight: FontWeight.w600,
                      color: CupertinoDynamicColor.resolve(
                        CupertinoColors.label,
                        context,
                      ),
                    ),
                  ),
                ),
                CupertinoButton(
                  onPressed: _collapseForm,
                  padding: EdgeInsets.zero,
                  minSize: 32.0,
                  child: Icon(
                    CupertinoIcons.xmark,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.secondaryLabel,
                      context,
                    ),
                    size: 20.0,
                  ),
                ),
              ],
            ),
          ),

          // Поля ввода
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              children: [
                // Заголовок
                CupertinoTextField(
                  controller: _titleController,
                  focusNode: _titleFocusNode,
                  placeholder: 'Заголовок (необязательно)',
                  placeholderStyle: TextStyle(
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.tertiaryLabel,
                      context,
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 16.0,
                    fontWeight: FontWeight.w600,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.label,
                      context,
                    ),
                  ),
                  padding: EdgeInsets.symmetric(
                      horizontal: 12.0, vertical: 14.0),
                  decoration: BoxDecoration(
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.secondarySystemBackground,
                      context,
                    ),
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(
                      color: CupertinoDynamicColor.resolve(
                        CupertinoColors.systemFill,
                        context,
                      ),
                    ),
                  ),
                  onChanged: (value) {
                    if (mounted) setState(() {});
                  },
                ),

                SizedBox(height: 12.0),

                // Основное содержимое
                CupertinoTextField(
                  controller: _descriptionController,
                  focusNode: _descriptionFocusNode,
                  placeholder: 'Что у вас нового?',
                  placeholderStyle: TextStyle(
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.tertiaryLabel,
                      context,
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 15.0,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.label,
                      context,
                    ),
                  ),
                  maxLines: 5,
                  minLines: 3,
                  maxLength: maxCharacters,
                  padding: EdgeInsets.symmetric(
                      horizontal: 12.0, vertical: 14.0),
                  decoration: BoxDecoration(
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.secondarySystemBackground,
                      context,
                    ),
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(
                      color: CupertinoDynamicColor.resolve(
                        CupertinoColors.systemFill,
                        context,
                      ),
                    ),
                  ),
                  onChanged: (value) {
                    if (mounted) setState(() {});
                  },
                ),

                // Счетчик символов
                SizedBox(height: 8.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '$characterCount/$maxCharacters',
                      style: TextStyle(
                        fontSize: 12.0,
                        color: characterCount > maxCharacters
                            ? CupertinoColors.systemRed
                            : CupertinoDynamicColor.resolve(
                          CupertinoColors.secondaryLabel,
                          context,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Панель инструментов
          Container(
            margin: EdgeInsets.all(16.0),
            padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
            decoration: BoxDecoration(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.secondarySystemBackground,
                context,
              ),
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Row(
              children: [
                // Кнопки инструментов
                _buildToolButton(
                  icon: CupertinoIcons.textformat_size,
                  label: 'Заголовок',
                  onPressed: _showTitleDialog,
                ),
                SizedBox(width: 8.0),
                _buildToolButton(
                  icon: CupertinoIcons.tag,
                  label: 'Хештеги',
                  onPressed: _showHashtagsDialog,
                ),
                SizedBox(width: 8.0),
                _buildToolButton(
                  icon: CupertinoIcons.photo,
                  label: 'Фото',
                  onPressed: _openImagePicker,
                ),

                Spacer(),

                // Кнопка публикации
                CupertinoButton(
                  onPressed: _canSave() && !_isCreatingPost
                      ? _createNews
                      : null,
                  padding: EdgeInsets.symmetric(
                      horizontal: 20.0, vertical: 10.0),
                  borderRadius: BorderRadius.circular(18.0),
                  color: _canSave() && !_isCreatingPost
                      ? CupertinoColors.systemBlue
                      : CupertinoColors.systemGrey4,
                  child: _isCreatingPost
                      ? SizedBox(
                    width: 16.0,
                    height: 16.0,
                    child: CupertinoActivityIndicator(
                      radius: 8.0,
                      color: CupertinoColors.white,
                    ),
                  )
                      : Text(
                    'Опубликовать',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      color: CupertinoColors.white,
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

  Widget _buildToolButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return CupertinoButton(
      onPressed: () {
        HapticFeedback.selectionClick();
        onPressed();
      },
      padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      borderRadius: BorderRadius.circular(10.0),
      color: CupertinoDynamicColor.resolve(
        CupertinoColors.tertiarySystemBackground,
        context,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 14.0,
            color: CupertinoDynamicColor.resolve(
              CupertinoColors.systemBlue,
              context,
            ),
          ),
          SizedBox(width: 6.0),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w500,
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.label,
                context,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🎯 ОСНОВНОЙ КОНТЕНТ
  Widget _buildContent(NewsProvider newsProvider) {
    final filteredNews = _getFilteredNews(newsProvider.news);
    final isMobile = ScreenConstants.isMobile(context);

    if (_isInitialLoad && filteredNews.isEmpty && newsProvider.isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CupertinoActivityIndicator(radius: 20.0),
            SizedBox(height: 20.0),
            Text(
              'Загрузка новостей...',
              style: TextStyle(
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.secondaryLabel,
                  context,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (newsProvider.errorMessage != null && filteredNews.isEmpty) {
      return _buildErrorState(newsProvider);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Категории
        _buildCategories(),

        // Кнопка создания поста или развернутая форма
        if (_isExpanded)
          _buildExpandedForm()
        else
          _buildCreatePostButton(),

        // Контент новостей
        Expanded(
          child: _buildNewsList(newsProvider, filteredNews),
        ),
      ],
    );
  }

  Widget _buildNewsList(NewsProvider newsProvider, List<dynamic> filteredNews) {
    final isMobile = ScreenConstants.isMobile(context);

    if (filteredNews.isEmpty) {
      return _buildEmptyState();
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollEndNotification &&
            _scrollController.position.pixels ==
                _scrollController.position.maxScrollExtent &&
            newsProvider.hasMoreNews &&
            !newsProvider.isLoadingMore) {
          _loadMoreNews();
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () async {
          await newsProvider.refreshNews();
        },
        child: ListView.builder(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            bottom: isMobile ? 80.0 : 60.0,
            top: 8.0,
          ),
          itemCount: filteredNews.length + (newsProvider.hasMoreNews ? 1 : 0),
          itemBuilder: (context, index) {
            // Индикатор загрузки в конце
            if (index == filteredNews.length) {
              return _buildLoadMoreIndicator(newsProvider);
            }

            final post = filteredNews[index];
            final safePost = _ensureStringMap(post);
            final postId = safePost['id']?.toString() ?? '';

            return Container(
              margin: EdgeInsets.only(
                bottom: 12.0,
                left: isMobile ? 0.0 : 4.0,
                right: isMobile ? 0.0 : 4.0,
              ),
              child: FixedNewsCard(
                key: ValueKey('news-$postId-$_currentCategoryIndex'),
                news: safePost,
                formatDate: _formatDate,
                getTimeAgo: _getTimeAgo,
                scrollController: _scrollController,
                onLogout: widget.onLogout,
                isFullWidth: true,
                isFirstCard: index == 0,
                isLastCard: index == filteredNews.length - 1,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLoadMoreIndicator(NewsProvider newsProvider) {
    final isMobile = ScreenConstants.isMobile(context);

    return Container(
      padding: EdgeInsets.symmetric(vertical: isMobile ? 24.0 : 32.0),
      child: Column(
        children: [
          if (newsProvider.isLoadingMore)
            CupertinoActivityIndicator(radius: 16.0)
          else
            Text(
              'Больше новостей нет',
              style: TextStyle(
                fontSize: isMobile ? 14.0 : 16.0,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.tertiaryLabel,
                  context,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorState(NewsProvider newsProvider) {
    final isMobile = ScreenConstants.isMobile(context);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16.0 : 0.0),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                CupertinoIcons.exclamationmark_triangle,
                size: isMobile ? 64.0 : 80.0,
                color: CupertinoColors.systemOrange,
              ),
              SizedBox(height: 24.0),
              Text(
                'Ошибка загрузки',
                style: TextStyle(
                  fontSize: isMobile ? 22.0 : 28.0,
                  fontWeight: FontWeight.w700,
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.label,
                    context,
                  ),
                ),
              ),
              SizedBox(height: 12.0),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40.0),
                child: Text(
                  newsProvider.errorMessage ?? 'Неизвестная ошибка',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isMobile ? 15.0 : 17.0,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.secondaryLabel,
                      context,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 32.0),
              CupertinoButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  newsProvider.loadNews();
                },
                color: CupertinoColors.systemBlue,
                borderRadius: BorderRadius.circular(isMobile ? 10.0 : 12.0),
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 24.0 : 32.0,
                  vertical: isMobile ? 12.0 : 16.0,
                ),
                child: Text(
                  'Попробовать снова',
                  style: TextStyle(fontSize: isMobile ? 14.0 : 16.0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isMobile = ScreenConstants.isMobile(context);

    return SingleChildScrollView(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16.0 : 0.0,
          vertical: 40.0,
        ),
        child: Column(
          children: [
            Icon(
              _categoryIcons[_currentCategoryIndex],
              size: 80.0,
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.tertiaryLabel,
                context,
              ),
            ),
            SizedBox(height: 24.0),
            Text(
              _getEmptyStateTitle(),
              style: TextStyle(
                fontSize: isMobile ? 22.0 : 24.0,
                fontWeight: FontWeight.w700,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.label,
                  context,
                ),
              ),
            ),
            SizedBox(height: 12.0),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 40.0 : 80.0,
              ),
              child: Text(
                _getEmptyStateMessage(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isMobile ? 15.0 : 17.0,
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.secondaryLabel,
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

  @override
  Widget build(BuildContext context) {
    final isMobile = ScreenConstants.isMobile(context);
    final isDesktop = ScreenConstants.isDesktop(context);
    final isTablet = ScreenConstants.isTablet(context);

    return Consumer<NewsProvider>(
      builder: (context, newsProvider, child) {
        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Убрана верхняя панель статуса (AppBar)

                // Основной контент
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Основной контент - лента новостей
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          child: Center(
                            child: Container(
                              constraints: BoxConstraints(
                                maxWidth: ScreenConstants.maxFeedWidth,
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 0.0 : 0.0,
                              ),
                              child: _buildContent(newsProvider),
                            ),
                          ),
                        ),
                      ),

                      // Боковая панель с трендами (только на десктопе и планшетах)
                      if (isDesktop || isTablet) ...[
                        // Вертикальный разделитель
                        Container(
                          width: 0.5,
                          color: CupertinoDynamicColor.resolve(
                            CupertinoColors.systemFill,
                            context,
                          ),
                        ),

                        // Панель трендов
                        TrendingSidebar(
                          width: ScreenConstants.rightSidebarWidth,
                          showHeader: false,
                          onShowMore: () {
                            print('Показать все тренды');
                          },
                          onTrendTap: (trend) {
                            print('Выбран тренд: $trend');
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 🎯 ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
  List<String> _parseHashtags(String text) {
    return text
        .split(' ')
        .where((tag) => tag.trim().isNotEmpty)
        .map((tag) => tag.replaceAll('#', '').trim())
        .where((tag) => tag.isNotEmpty && tag.length <= 20)
        .toList();
  }

  bool _canSave() {
    final content = _descriptionController.text.trim();
    final title = _titleController.text.trim();
    final hashtags = _hashtagsController.text;

    final isContentValid = content.isNotEmpty && content.length >= 4 && content.length <= 435;
    final isTitleValid = title.isEmpty || (title.length >= 5 && title.length <= 75);
    final isHashtagsValid = hashtags.length <= 60;

    return isContentValid && isTitleValid && isHashtagsValid;
  }

  void _expandForm() {
    if (!_isExpanded && mounted) {
      setState(() => _isExpanded = true);
      _expandAnimationController.forward();
    }
  }

  void _collapseForm() {
    if (_isExpanded && mounted) {
      _expandAnimationController.reverse().then((_) {
        if (mounted) {
          setState(() => _isExpanded = false);
        }
      });
      _descriptionFocusNode.unfocus();
    }
  }

  void _clearForm() {
    _titleController.clear();
    _descriptionController.clear();
    _hashtagsController.clear();
    if (mounted) {
      setState(() => _selectedImagePath = null);
    }
  }

  Future<void> _createNews() async {
    if (!mounted) return;

    final context = this.context;
    if (!context.mounted) return;

    final newsProvider = context.read<NewsProvider>();
    final authProvider = context.read<AuthProvider>();

    if (!authProvider.isAuthenticated) {
      _showAlert('Для создания поста необходимо войти в систему');
      return;
    }

    final description = _descriptionController.text.trim();
    if (description.isEmpty || description.length < 4 || description.length > 435) {
      _showAlert('Описание должно содержать от 4 до 435 символов');
      return;
    }

    if (mounted) setState(() => _isCreatingPost = true);

    try {
      final newsData = {
        'title': _titleController.text.trim(),
        'content': description,
        'hashtags': _parseHashtags(_hashtagsController.text),
        'image_url': _selectedImagePath,
        'author_id': authProvider.user?.id?.toString() ?? '',
        'author_name': authProvider.user?.username ?? 'Пользователь',
      };

      await newsProvider.addNews(newsData);
      _clearForm();
      _collapseForm();
      _showSuccess('Пост успешно создан!');
    } catch (e) {
      _showError('Ошибка создания поста: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isCreatingPost = false);
    }
  }

  void _showAlert(String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Внимание'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showSuccess(String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Успешно'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Ошибка'),
        content: Text(message.length > 100 ? '${message.substring(0, 100)}...' : message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showTitleDialog() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Заголовок'),
        message: const Text('Необязательно, но рекомендуется'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _titleFocusNode.requestFocus();
            },
            child: const Text('Добавить заголовок'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              _titleController.clear();
              Navigator.pop(context);
            },
            child: const Text('Удалить заголовок'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
      ),
    );
  }

  void _showHashtagsDialog() {
    final quickTags = ['технологии', 'flutter', 'программирование', 'дизайн', 'музыка'];

    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Хештеги'),
        message: const Text('Выберите популярные или введите свои'),
        actions: quickTags
            .map((tag) => CupertinoActionSheetAction(
          onPressed: () {
            final current = _hashtagsController.text;
            _hashtagsController.text = current.isEmpty ? tag : '$current $tag';
            Navigator.pop(context);
          },
          child: Text('#$tag'),
        ))
            .toList(),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
      ),
    );
  }

  Future<void> _openImagePicker() async {
    _showAlert('Выбор фото временно недоступен');
  }

  List<dynamic> _getFilteredNews(List<dynamic> allNews) {
    switch (_currentCategoryIndex) {
      case 0:
        return allNews;
      case 1:
        return allNews.where((post) => _ensureStringMap(post)['isReposted'] == true).toList();
      case 2:
        return allNews.where((post) => _ensureStringMap(post)['isFollowing'] == true).toList();
      case 3:
        return allNews.where((post) => _ensureStringMap(post)['isBookmarked'] == true).toList();
      default:
        return allNews;
    }
  }

  Map<String, dynamic> _ensureStringMap(dynamic data) {
    if (data == null) return {};
    if (data is Map<String, dynamic>) return data;
    if (data is Map) {
      final result = <String, dynamic>{};
      data.forEach((key, value) {
        result[key.toString()] = value;
      });
      return result;
    }
    return {};
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
    } catch (e) {
      return 'Недавно';
    }
  }

  String _getTimeAgo(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 1) return 'Только что';
      if (difference.inMinutes < 60) return '${difference.inMinutes} мин';
      if (difference.inHours < 24) return '${difference.inHours} ч';
      if (difference.inDays < 7) return '${difference.inDays} д';
      if (difference.inDays < 30) return '${(difference.inDays / 7).floor()} нед';
      if (difference.inDays < 365) return '${(difference.inDays / 30).floor()} мес';
      return '${(difference.inDays / 365).floor()} г';
    } catch (e) {
      return 'Недавно';
    }
  }

  String _getEmptyStateTitle() {
    switch (_currentCategoryIndex) {
      case 0:
        return 'Пока нет новостей';
      case 1:
        return 'Нет репостов';
      case 2:
        return 'Нет постов от подписок';
      case 3:
        return 'Нет избранных постов';
      default:
        return 'Нет данных';
    }
  }

  String _getEmptyStateMessage() {
    switch (_currentCategoryIndex) {
      case 0:
        return 'Будьте первым, кто поделится новостью с сообществом!';
      case 1:
        return 'Репостите интересные посты, чтобы они появились здесь';
      case 2:
        return 'Подпишитесь на интересных авторов, чтобы видеть их посты';
      case 3:
        return 'Добавляйте посты в избранное, чтобы вернуться к ним позже';
      default:
        return 'Нет данных для отображения';
    }
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    final viewInsets = MediaQuery.of(context).viewInsets;
    final newKeyboardVisible = viewInsets.bottom > 0;

    if (newKeyboardVisible != _isKeyboardVisible && mounted) {
      setState(() => _isKeyboardVisible = newKeyboardVisible);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    _expandAnimationController.dispose();
    _scrollController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _hashtagsController.dispose();
    _descriptionFocusNode.dispose();
    _titleFocusNode.dispose();
    _hashtagsFocusNode.dispose();
    super.dispose();
  }
}