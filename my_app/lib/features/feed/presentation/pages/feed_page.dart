import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_app/features/feed/presentation/bloc/feed_bloc.dart';
import 'package:my_app/features/feed/presentation/bloc/feed_event.dart';
import 'package:my_app/features/feed/presentation/bloc/feed_state.dart';
import 'package:my_app/features/feed/presentation/widgets/trending_hashtags_sidebar.dart';
import 'package:my_app/features/feed/presentation/widgets/premium_subscription_card.dart';
import 'package:my_app/features/feed/presentation/widgets/popular_people_sidebar.dart';
import '../widgets/feed_post_card/feed_post_card.dart';
import '../widgets/post_edit_feed.dart';

class FeedPage extends StatefulWidget {
  const FeedPage({Key? key}) : super(key: key);

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  Timer? _refreshTimer;
  int _selectedCategoryIndex = 0;
  final List<String> _categories = [
    'Все',
    'Подписки',
    'Закладки',
    'Рекомендации',
  ];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        context.read<FeedBloc>().add(const LoadFeedEvent(refresh: true));
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialLoad();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _initialLoad() {
    context.read<FeedBloc>().add(const LoadFeedEvent(refresh: true));
    context.read<FeedBloc>().add(const GetTrendingHashtagsEvent());
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      context.read<FeedBloc>().add(LoadMoreFeedEvent());
    }
  }

  Future<void> _createPost(
    String content,
    String title,
    List<String> hashtags,
    List<String> mediaUrls,
  ) async {
    context.read<FeedBloc>().add(
      CreatePostEvent(
        content: content,
        title: title.isNotEmpty ? title : null,
        existingImageUrls: mediaUrls,
        hashtags: hashtags,
      ),
    );
  }

  void _refreshFeed() {
    context.read<FeedBloc>().add(const LoadFeedEvent(refresh: true));
  }

  void _onCategorySelected(int index) {
    setState(() {
      _selectedCategoryIndex = index;
    });

    // 🔥 ИСПРАВЛЕНИЕ: Сбрасываем scroll позицию при переключении категорий
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }

    switch (_categories[index]) {
      case 'Все':
        context.read<FeedBloc>().add(const LoadFeedEvent(refresh: true));
        break;
      case 'Подписки':
        context.read<FeedBloc>().add(
          const LoadSubscriptionsEvent(refresh: true),
        );
        break;
      case 'Закладки':
        context.read<FeedBloc>().add(const LoadBookmarksEvent());
        break;
      case 'Рекомендации':
        context.read<FeedBloc>().add(
          const LoadRecommendationsEvent(refresh: true),
        );
        break;
    }
  }

  Widget _buildContent(FeedState state) {
    final posts = state.posts;
    final isLoading = state.isLoading;

    if (posts.isEmpty && !isLoading) {
      return _buildEmptyState();
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(0),
      itemCount: posts.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < posts.length) {
          final post = posts[index];

          return FeedPostCard(
            post: post,
            scrollController: _scrollController,
            onHashtagTap: (tag) {
              _showHashtagDialog(context, tag);
            },
          );
        } else {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: CupertinoActivityIndicator()),
          );
        }
      },
    );
  }

  Widget _buildEmptyState() {
    String emptyMessage;
    IconData emptyIcon;

    switch (_categories[_selectedCategoryIndex]) {
      case 'Подписки':
        emptyMessage =
            'Вы еще ни на кого не подписаны.\nПодпишитесь на интересных авторов!';
        emptyIcon = CupertinoIcons.person_2;
        break;
      case 'Закладки':
        emptyMessage =
            'Здесь будут посты, которые вы сохранили.\nПока закладок нет.';
        emptyIcon = CupertinoIcons.bookmark;
        break;
      case 'Рекомендации':
        emptyMessage =
            'Персонализированные рекомендации появятся здесь.\nОценивайте посты для улучшения рекомендаций!';
        emptyIcon = CupertinoIcons.sparkles;
        break;
      default:
        emptyMessage =
            'Лента пуста.\nБудьте первым, кто поделится своими мыслями!';
        emptyIcon = CupertinoIcons.news;
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: CupertinoColors.systemGrey6,
                shape: BoxShape.circle,
              ),
              child: Icon(
                emptyIcon,
                size: 60,
                color: CupertinoColors.systemGrey,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _categories[_selectedCategoryIndex],
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: CupertinoColors.label,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              emptyMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.secondaryLabel,
                  context,
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_categories[_selectedCategoryIndex] == 'Все')
              CupertinoButton.filled(
                onPressed: () => _showPostDialog(context),
                borderRadius: BorderRadius.circular(12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
                child: const Text(
                  'Создать пост',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            if (_categories[_selectedCategoryIndex] == 'Подписки')
              CupertinoButton.filled(
                onPressed: () {
                  // Навигация на страницу поиска пользователей
                },
                borderRadius: BorderRadius.circular(12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
                child: const Text(
                  'Найти авторов',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showHashtagDialog(BuildContext context, String hashtag) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Хештег'),
        content: Text('#$hashtag'),
        actions: [
          CupertinoDialogAction(
            child: const Text('Отмена'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Показать посты'),
            onPressed: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showPostDialog(BuildContext context) async {
    await showPostEditDialog(context: context, onPost: _createPost);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return BlocConsumer<FeedBloc, FeedState>(
      listener: (context, state) {
        if (state.error != null) {
          showCupertinoDialog(
            context: context,
            builder: (context) => CupertinoAlertDialog(
              title: const Text('Ошибка'),
              content: Text(state.error!),
              actions: [
                CupertinoDialogAction(
                  child: const Text('OK'),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          );
        }

        if (state.successMessage != null) {
          showCupertinoDialog(
            context: context,
            builder: (context) => CupertinoAlertDialog(
              title: const Text('Успешно'),
              content: Text(state.successMessage!),
              actions: [
                CupertinoDialogAction(
                  child: const Text('OK'),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          );
        }
      },
      builder: (context, state) {
        final isWideScreen = MediaQuery.of(context).size.width > 800;

        return CupertinoPageScaffold(
          navigationBar: CupertinoNavigationBar(
            middle: const SizedBox.shrink(), // Пустой middle
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Кнопка "Все"
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minSize: 0,
                  onPressed: () {
                    setState(() {
                      _selectedCategoryIndex = 0;
                    });
                    context.read<FeedBloc>().add(
                      const LoadFeedEvent(refresh: true),
                    );
                  },
                  child: Text(
                    'Все',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: _selectedCategoryIndex == 0
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: _selectedCategoryIndex == 0
                          ? CupertinoColors.systemBlue
                          : CupertinoDynamicColor.resolve(
                              CupertinoColors.secondaryLabel,
                              context,
                            ),
                    ),
                  ),
                ),

                // Кнопка "Подписки"
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minSize: 0,
                  onPressed: () {
                    setState(() {
                      _selectedCategoryIndex = 1;
                    });
                    context.read<FeedBloc>().add(
                      const LoadSubscriptionsEvent(refresh: true),
                    );
                  },
                  child: Text(
                    'Подписки',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: _selectedCategoryIndex == 1
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: _selectedCategoryIndex == 1
                          ? CupertinoColors.systemBlue
                          : CupertinoDynamicColor.resolve(
                              CupertinoColors.secondaryLabel,
                              context,
                            ),
                    ),
                  ),
                ),

                // Кнопка "Закладки"
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minSize: 0,
                  onPressed: () {
                    setState(() {
                      _selectedCategoryIndex = 2;
                    });
                    context.read<FeedBloc>().add(const LoadBookmarksEvent());
                  },
                  child: Text(
                    'Закладки',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: _selectedCategoryIndex == 2
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: _selectedCategoryIndex == 2
                          ? CupertinoColors.systemBlue
                          : CupertinoDynamicColor.resolve(
                              CupertinoColors.secondaryLabel,
                              context,
                            ),
                    ),
                  ),
                ),

                // Кнопка "Рекомендации"
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minSize: 0,
                  onPressed: () {
                    setState(() {
                      _selectedCategoryIndex = 3;
                    });
                    context.read<FeedBloc>().add(
                      const LoadRecommendationsEvent(refresh: true),
                    );
                  },
                  child: Text(
                    'Рекомендации',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: _selectedCategoryIndex == 3
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: _selectedCategoryIndex == 3
                          ? CupertinoColors.systemBlue
                          : CupertinoDynamicColor.resolve(
                              CupertinoColors.secondaryLabel,
                              context,
                            ),
                    ),
                  ),
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Кнопка "Обновить" (иконка)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minSize: 0,
                  onPressed: _refreshFeed,
                  child: Icon(
                    CupertinoIcons.arrow_clockwise,
                    size: 22,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.systemBlue,
                      context,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Кнопка "Добавить пост" (иконка)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minSize: 0,
                  onPressed: () => _showPostDialog(context),
                  child: Icon(
                    CupertinoIcons.add_circled,
                    size: 26,
                    color: CupertinoDynamicColor.resolve(
                      CupertinoColors.systemBlue,
                      context,
                    ),
                  ),
                ),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Контент ленты
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Основной контент (лента)
                      Expanded(
                        child: Column(
                          children: [
                            // Индикатор загрузки при начальной загрузке
                            if (state.isLoading && state.posts.isEmpty)
                              const LinearProgressIndicator(),

                            // Контент ленты
                            Expanded(
                              child: state.isLoading && state.posts.isEmpty
                                  ? const Center(
                                      child: CupertinoActivityIndicator(),
                                    )
                                  : RefreshIndicator(
                                      onRefresh: () async {
                                        _refreshFeed();
                                        await Future.delayed(
                                          const Duration(seconds: 1),
                                        );
                                      },
                                      child: _buildContent(state),
                                    ),
                            ),
                          ],
                        ),
                      ),

                      // Боковая панель с сайдбарами
                      if (isWideScreen)
                        Container(
                          width: 320,
                          margin: const EdgeInsets.only(top: 16),
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Премиум подписка (над трендами)
                                PremiumSubscriptionCard(
                                  accentColor: CupertinoColors.systemBlue,
                                  onSubscribeTap: () {
                                    // Обработка нажатия на подписку
                                  },
                                ),

                                const SizedBox(height: 16),

                                // Трендовые хештеги
                                TrendingHashtagsSidebar(
                                  hashtags: state.trendingHashtags,
                                  onHashtagTap: (hashtag) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Хештег: #$hashtag'),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  onShowAllTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Показать все тренды'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                ),

                                const SizedBox(height: 16),

                                // Популярные люди
                                PopularPeopleSidebar(
                                  people:
                                      PopularPeopleSidebar.getDummyPopularPeople(),
                                  onPersonTap: (personId) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Открыт профиль пользователя',
                                        ),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  onShowAllTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Показать всех популярных людей',
                                        ),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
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
}
