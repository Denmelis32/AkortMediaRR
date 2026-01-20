import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:my_app/pages/news_page/trendingSidebar/trendingSidebar.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/news_providers/news_provider.dart';
import '../../router.dart';
import '../fixed_news_cards/fixed_news_card.dart';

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
  late Animation<double> _expandAnimation;

  // 🎯 КАТЕГОРИИ - iOS СТИЛЬ
  int _currentCategoryIndex = 0;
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
        // Используем безопасный метод без notifyListeners
        await _safeGetProfile(authProvider);
      } else {
        final isAuthenticated = await authProvider.checkAuth();
        if (isAuthenticated && mounted) {
          // Используем безопасный метод без notifyListeners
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

  // 🎯 БЕЗОПАСНОЕ ПОЛУЧЕНИЕ ПРОФИЛЯ (без notifyListeners во время сборки)
  Future<void> _safeGetProfile(AuthProvider authProvider) async {
    try {
      // Используем силентную версию или просто получаем данные
      final profileResult = await authProvider.getProfile();
      if (profileResult['success'] == true) {
        // Данные уже сохранены в authProvider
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

  // 🎯 ФОРМА СОЗДАНИЯ ПОСТА - iOS СТИЛЬ
  Widget _buildCreatePostForm() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final isLoggedIn = authProvider.isAuthenticated;
        final userName = authProvider.user?.username ?? 'Пользователь';
        final displayName = userName.isNotEmpty ? userName[0].toUpperCase() : '?';

        return AnimatedBuilder(
          animation: _expandAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _isExpanded ? 1.0 : 1.0,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.secondarySystemGroupedBackground,
                    context,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _isExpanded
                      ? [
                    BoxShadow(
                      color: CupertinoColors.systemGrey.withOpacity(0.1),
                      blurRadius: 16,
                      spreadRadius: -2,
                      offset: const Offset(0, 4),
                    ),
                  ]
                      : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: _isExpanded
                      ? _buildExpandedForm(displayName, isLoggedIn)
                      : _buildCollapsedForm(displayName, isLoggedIn),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCollapsedForm(String displayName, bool isLoggedIn) {
    return CupertinoButton(
      onPressed: isLoggedIn
          ? () {
        HapticFeedback.lightImpact();
        _expandForm();
      }
          : null,
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(14),
      pressedOpacity: 0.7,
      child: Row(
        children: [
          // 🎯 АВАТАР КРУГЛЫЙ С ГРАДИЕНТОМ
          Container(
            width: 44,
            height: 44,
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
              boxShadow: [
                BoxShadow(
                  color: CupertinoColors.systemBlue.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Text(
                displayName,
                style: const TextStyle(
                  color: CupertinoColors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isLoggedIn ? 'Что у вас нового?' : 'Войдите, чтобы поделиться',
              style: TextStyle(
                fontSize: 16,
                color: isLoggedIn
                    ? CupertinoDynamicColor.resolve(
                  CupertinoColors.label,
                  context,
                )
                    : CupertinoDynamicColor.resolve(
                  CupertinoColors.tertiaryLabel,
                  context,
                ),
              ),
            ),
          ),
          Icon(
            CupertinoIcons.pencil,
            size: 18,
            color: CupertinoDynamicColor.resolve(
              CupertinoColors.secondaryLabel,
              context,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedForm(String displayName, bool isLoggedIn) {
    final characterCount = _descriptionController.text.length;
    final maxCharacters = 435;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 🎯 ШАПКА ФОРМЫ
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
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
                    style: const TextStyle(
                      color: CupertinoColors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 🎯 ЗАГОЛОВОК (если есть)
                    if (_titleController.text.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          _titleController.text,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: CupertinoDynamicColor.resolve(
                              CupertinoColors.label,
                              context,
                            ),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                    // 🎯 ПОЛЕ ВВОДА
                    CupertinoTextField(
                      controller: _descriptionController,
                      focusNode: _descriptionFocusNode,
                      placeholder: 'Напишите что-нибудь...',
                      placeholderStyle: TextStyle(
                        color: CupertinoDynamicColor.resolve(
                          CupertinoColors.tertiaryLabel,
                          context,
                        ),
                      ),
                      style: TextStyle(
                        fontSize: 16,
                        color: CupertinoDynamicColor.resolve(
                          CupertinoColors.label,
                          context,
                        ),
                      ),
                      maxLines: null,
                      minLines: 3,
                      maxLength: maxCharacters,
                      padding: EdgeInsets.zero,
                      decoration: null,
                      onChanged: (value) {
                        if (mounted) setState(() {});
                      },
                    ),
                  ],
                ),
              ),
              CupertinoButton(
                onPressed: _collapseForm,
                padding: EdgeInsets.zero,
                minSize: 44,
                child: Icon(
                  CupertinoIcons.xmark_circle_fill,
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.secondaryLabel,
                    context,
                  ),
                  size: 22,
                ),
              ),
            ],
          ),
        ),

        // 🎯 СЧЕТЧИК СИМВОЛОВ
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                '$characterCount/$maxCharacters',
                style: TextStyle(
                  fontSize: 12,
                  color: characterCount > maxCharacters
                      ? CupertinoColors.systemRed
                      : characterCount > maxCharacters * 0.9
                      ? CupertinoColors.systemOrange
                      : CupertinoDynamicColor.resolve(
                    CupertinoColors.secondaryLabel,
                    context,
                  ),
                ),
              ),
            ],
          ),
        ),

        // 🎯 ХЕШТЕГИ
        if (_hashtagsController.text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _parseHashtags(_hashtagsController.text).map((tag) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: CupertinoColors.systemBlue.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    '#$tag',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: CupertinoColors.systemBlue,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

        // 🎯 ПАНЕЛЬ ИНСТРУМЕНТОВ
        Container(
          height: 44,
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CupertinoDynamicColor.resolve(
              CupertinoColors.tertiarySystemGroupedBackground,
              context,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              _buildToolButton(
                icon: CupertinoIcons.textformat_size,
                onPressed: _showTitleDialog,
                tooltip: 'Добавить заголовок',
              ),
              _buildToolButton(
                icon: CupertinoIcons.tag,
                onPressed: _showHashtagsDialog,
                tooltip: 'Добавить хештеги',
              ),
              _buildToolButton(
                icon: CupertinoIcons.photo,
                onPressed: _openImagePicker,
                tooltip: 'Добавить фото',
              ),
              const Spacer(),
              CupertinoButton(
                onPressed: _canSave() && !_isCreatingPost
                    ? () {
                  HapticFeedback.selectionClick();
                  _createNews();
                }
                    : null,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                borderRadius: BorderRadius.circular(20),
                color: CupertinoColors.systemBlue,
                child: _isCreatingPost
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CupertinoActivityIndicator(
                    radius: 8,
                    color: CupertinoColors.white,
                  ),
                )
                    : Text(
                  'Опубликовать',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildToolButton({
    required IconData icon,
    required VoidCallback onPressed,
    required String tooltip,
  }) {
    return CupertinoButton(
      onPressed: () {
        HapticFeedback.selectionClick();
        onPressed();
      },
      padding: const EdgeInsets.symmetric(horizontal: 12),
      minSize: 44,
      child: Icon(
        icon,
        size: 18,
        color: CupertinoDynamicColor.resolve(
          CupertinoColors.systemBlue,
          context,
        ),
      ),
    );
  }

  // 🎯 СЕГМЕНТИРОВАННЫЙ КОНТРОЛ - iOS СТИЛЬ
  Widget _buildSegmentedControl() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: CupertinoDynamicColor.resolve(
            CupertinoColors.tertiarySystemGroupedBackground,
            context,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: CupertinoSlidingSegmentedControl<int>(
          groupValue: _currentCategoryIndex,
          children: {
            for (int i = 0; i < _categories.length; i++)
              i: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _categoryIcons[i],
                      size: 16,
                      color: _currentCategoryIndex == i
                          ? CupertinoColors.white
                          : _categoryColors[i],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _categories[i],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _currentCategoryIndex == i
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
          },
          onValueChanged: (value) {
            if (value != null && mounted) {
              HapticFeedback.selectionClick();
              setState(() {
                _currentCategoryIndex = value;
              });
              _collapseForm();
            }
          },
          backgroundColor: CupertinoDynamicColor.resolve(
            CupertinoColors.tertiarySystemGroupedBackground,
            context,
          ),
          thumbColor: _categoryColors[_currentCategoryIndex],
        ),
      ),
    );
  }

  // 🎯 НАВИГАЦИОННАЯ ПАНЕЛЬ - iOS СТИЛЬ
  CupertinoNavigationBar _buildNavigationBar(NewsProvider newsProvider) {
    return CupertinoNavigationBar(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      border: null,
      middle: const Text(
        'Новости',
        style: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.5,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildStatusIndicator(newsProvider),
          const SizedBox(width: 8),
          _buildProfileButton(),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(NewsProvider newsProvider) {
    final isOnline = newsProvider.serverAvailable;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        newsProvider.refreshNews();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isOnline
              ? CupertinoColors.systemGreen.withOpacity(0.1)
              : CupertinoColors.systemOrange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOnline
                ? CupertinoColors.systemGreen.withOpacity(0.3)
                : CupertinoColors.systemOrange.withOpacity(0.3),
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isOnline ? CupertinoIcons.wifi : CupertinoIcons.wifi_slash,
              size: 12,
              color: isOnline
                  ? CupertinoColors.systemGreen
                  : CupertinoColors.systemOrange,
            ),
            const SizedBox(width: 4),
            Text(
              isOnline ? 'Online' : 'Offline',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isOnline
                    ? CupertinoColors.systemGreen
                    : CupertinoColors.systemOrange,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileButton() {
    return CupertinoButton(
      onPressed: () {
        HapticFeedback.selectionClick();
        _showProfileMenu();
      },
      padding: EdgeInsets.zero,
      minSize: 0,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              CupertinoColors.systemBlue,
              CupertinoColors.systemPurple,
            ],
          ),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          CupertinoIcons.person_fill,
          color: CupertinoColors.white,
          size: 16,
        ),
      ),
    );
  }

  void _showProfileMenu() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Профиль'),
        message: const Text('Управление аккаунтом'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              context.go('/profile'); // ✅ Используем GoRouter
            },
            child: const Text('Мой профиль'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              context.go('/profile/settings'); // ✅ Deep link
            },
            child: const Text('Настройки'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Выйти'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
      ),
    );
  }


  // 🎯 КНОПКА ПРОКРУТКИ К НАЧАЛУ
  Widget _buildScrollToTopButton() {
    return AnimatedBuilder(
      animation: _scrollController,
      builder: (context, child) {
        final showButton = _scrollController.hasClients &&
            _scrollController.offset > 300;

        return AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: showButton ? 1.0 : 0.0,
          child: Transform.scale(
            scale: showButton ? 1.0 : 0.8,
            child: CupertinoButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                if (_scrollController.hasClients) {
                  _scrollController.animateTo(
                    0,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeInOut,
                  );
                }
              },
              padding: const EdgeInsets.all(12),
              color: CupertinoColors.systemBlue,
              borderRadius: BorderRadius.circular(28),
              child: const Icon(
                CupertinoIcons.arrow_up,
                color: CupertinoColors.white,
                size: 20,
              ),
            ),
          ),
        );
      },
    );
  }

  // 🎯 ОСНОВНОЙ КОНТЕНТ
  Widget _buildContent(NewsProvider newsProvider) {
    final filteredNews = _getFilteredNews(newsProvider.news);

    if (_isInitialLoad && filteredNews.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CupertinoActivityIndicator(
              radius: 20,
            ),
            const SizedBox(height: 20),
            Text(
              'Загрузка...',
              style: TextStyle(
                fontSize: 16,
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

    if (filteredNews.isEmpty) {
      return _buildEmptyState();
    }

    return _buildNewsList(newsProvider, filteredNews);
  }

  Widget _buildErrorState(NewsProvider newsProvider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.exclamationmark_triangle,
              size: 64,
              color: CupertinoColors.systemOrange,
            ),
            const SizedBox(height: 24),
            Text(
              'Ошибка загрузки',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.label,
                  context,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              newsProvider.errorMessage ?? 'Неизвестная ошибка',
              style: TextStyle(
                fontSize: 15,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.secondaryLabel,
                  context,
                ),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            CupertinoButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                newsProvider.loadNews();
              },
              color: CupertinoColors.systemBlue,
              borderRadius: BorderRadius.circular(12),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              child: const Text('Попробовать снова'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Column(
      children: [
        _buildSegmentedControl(),
        _buildCreatePostForm(),
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _categoryIcons[_currentCategoryIndex],
                  size: 72,
                  color: CupertinoDynamicColor.resolve(
                    CupertinoColors.tertiaryLabel,
                    context,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  _getEmptyStateTitle(),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.label,
                      context,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    _getEmptyStateMessage(),
                    style: TextStyle(
                      fontSize: 15,
                      color: CupertinoDynamicColor.resolve(
                        CupertinoColors.secondaryLabel,
                        context,
                      ),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNewsList(NewsProvider newsProvider, List<dynamic> filteredNews) {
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
      child: CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          // 🎯 ПУЛЛ-ТУ-РЕФРЕШ
          CupertinoSliverRefreshControl(
            onRefresh: () async {
              HapticFeedback.mediumImpact();
              await newsProvider.refreshNews();
            },
          ),

          // 🎯 ЗАГОЛОВОК И КАТЕГОРИИ
          SliverToBoxAdapter(
            child: Column(
              children: [
                _buildSegmentedControl(),
                _buildCreatePostForm(),
              ],
            ),
          ),

          // 🎯 СПИСОК НОВОСТЕЙ
          SliverList(
            delegate: SliverChildBuilderDelegate(
                  (context, index) {
                if (index == filteredNews.length) {
                  return _buildLoadMoreIndicator(newsProvider);
                }

                final post = filteredNews[index];
                final safePost = _ensureStringMap(post);
                final postId = safePost['id']?.toString() ?? '';

                return FixedNewsCard(
                  key: ValueKey('news-$postId-$_currentCategoryIndex'),
                  news: safePost,
                  formatDate: _formatDate,
                  getTimeAgo: _getTimeAgo,
                  scrollController: _scrollController,
                  onLogout: widget.onLogout,
                  isFullWidth: false,
                  isFirstCard: index == 0,
                  isLastCard: index == filteredNews.length - 1,
                );
              },
              childCount: filteredNews.length + (newsProvider.hasMoreNews ? 1 : 0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadMoreIndicator(NewsProvider newsProvider) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          if (newsProvider.isLoadingMore)
            const CupertinoActivityIndicator(
              radius: 12,
            )
          else
            Text(
              'Больше новостей нет',
              style: TextStyle(
                fontSize: 14,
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

  // 🎯 ДЕСКТОПНАЯ КОМПОНОВКА
  Widget _buildDesktopLayout(Widget mainContent) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: mainContent,
        ),
        Container(
          width: 350,
          margin: const EdgeInsets.only(top: 16, left: 16, right: 16),
          child: TrendingSidebar(
            onTrendTap: (trend) {
              HapticFeedback.selectionClick();
              _hashtagsController.text = '#${trend.replaceAll('#', '')}';
              _expandForm();
            },
            onShowMore: () {},
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NewsProvider>(
      builder: (context, newsProvider, child) {
        final isDesktop = MediaQuery.of(context).size.width > 1024;

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: _buildNavigationBar(newsProvider),
          child: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                isDesktop
                    ? _buildDesktopLayout(_buildContent(newsProvider))
                    : _buildContent(newsProvider),
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: _buildScrollToTopButton(),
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