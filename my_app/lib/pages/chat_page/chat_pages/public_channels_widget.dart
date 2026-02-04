import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/chat_models/chat.dart';
import '../../../providers/chat_providers/chat_provider.dart';

class PublicChatsWidget extends StatefulWidget {
  final ChatProvider chatProvider;
  final ValueChanged<Chat> onChatSelected;
  final Future<void> Function() onRefresh;
  final bool showChannelsOnly;

  const PublicChatsWidget({
    super.key,
    required this.chatProvider,
    required this.onChatSelected,
    required this.onRefresh,
    this.showChannelsOnly = false,
  });

  @override
  State<PublicChatsWidget> createState() => _PublicChatsWidgetState();
}

class _PublicChatsWidgetState extends State<PublicChatsWidget> {
  final ScrollController _scrollController = ScrollController();
  bool _isRefreshing = false;
  String _selectedCategory = 'all';
  String _sortBy = 'popular';
  String _chatType = 'all';
  bool _showHeader = true;
  double _lastOffset = 0;

  final List<String> _categories = [
    'all',
    'general',
    'technology',
    'entertainment',
    'education',
    'sports',
    'business',
    'gaming',
    'music',
    'art',
  ];

  final Map<String, String> _sortOptions = {
    'popular': 'Популярные',
    'new': 'Новые',
    'active': 'Активные',
    'members': 'По участникам',
  };

  final Map<String, String> _chatTypeOptions = {
    'all': 'Все чаты',
    'channel': 'Каналы',
    'group': 'Группы',
  };

  final Map<String, List<Chat>> _cachedChats = {};
  bool _hasMoreChats = true;
  int _currentOffset = 0;
  final int _limit = 20;
  String? _currentCacheKey;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    if (widget.showChannelsOnly) {
      _chatType = 'channel';
    }

    _loadInitialChats();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final currentOffset = _scrollController.offset;

    // Плавное скрытие/показ заголовка при скролле
    if (currentOffset > _lastOffset && currentOffset > 20 && _showHeader) {
      // Скроллим вниз - скрываем заголовок
      setState(() {
        _showHeader = false;
      });
    } else if (currentOffset < _lastOffset &&
        currentOffset <= 10 &&
        !_showHeader) {
      // Скроллим вверх - показываем заголовок
      setState(() {
        _showHeader = true;
      });
    }

    _lastOffset = currentOffset;

    // Пагинация
    if (!_hasMoreChats ||
        widget.chatProvider.chatState == ChatLoadingState.loadingMore) {
      return;
    }

    final maxScroll = _scrollController.position.maxScrollExtent;
    if (currentOffset >= maxScroll - 300) {
      _loadMoreChats();
    }
  }

  Future<void> _loadInitialChats() async {
    try {
      setState(() {
        _isRefreshing = true;
        _currentOffset = 0;
        _hasMoreChats = true;
      });

      await _fetchChats(offset: 0);

      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    } catch (e) {
      print('❌ Error loading initial chats: $e');
      _showErrorSnackbar('Ошибка загрузки чатов');
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  Future<void> _loadMoreChats() async {
    if (!_hasMoreChats ||
        widget.chatProvider.chatState == ChatLoadingState.loadingMore) {
      return;
    }

    try {
      await _fetchChats(offset: _currentOffset);
    } catch (e) {
      print('❌ Error loading more chats: $e');
    }
  }

  Future<void> _fetchChats({required int offset}) async {
    try {
      final cacheKey = _generateCacheKey(
        chatType: _chatType,
        category: _selectedCategory,
        sortBy: _sortBy,
      );

      List<Chat> fetchedChats;

      if (_chatType == 'channel' && widget.showChannelsOnly) {
        fetchedChats = await widget.chatProvider.getPublicChannels(
          category: _selectedCategory == 'all' ? null : _selectedCategory,
          sortBy: _sortBy,
          limit: _limit,
          offset: offset,
        );
      } else {
        fetchedChats = await widget.chatProvider.getPublicChats(
          type: _chatType,
          category: _selectedCategory == 'all' ? null : _selectedCategory,
          sortBy: _sortBy,
          limit: _limit,
          offset: offset,
        );
      }

      if (offset == 0) {
        _cachedChats[cacheKey] = fetchedChats;
      } else {
        final existingChats = _cachedChats[cacheKey] ?? [];
        _cachedChats[cacheKey] = [...existingChats, ...fetchedChats];
      }

      _hasMoreChats = fetchedChats.length >= _limit;
      _currentOffset = offset + fetchedChats.length;
      _currentCacheKey = cacheKey;

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print('❌ Error fetching chats: $e');
      throw e;
    }
  }

  Future<void> _refreshChats() async {
    try {
      setState(() {
        _isRefreshing = true;
      });

      await _loadInitialChats();

      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    } catch (e) {
      print('❌ Error refreshing chats: $e');
      _showErrorSnackbar('Ошибка обновления чатов');
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  String _generateCacheKey({
    required String chatType,
    required String category,
    required String sortBy,
  }) {
    return '${chatType}_${category}_$sortBy';
  }

  List<Chat> get _displayedChats {
    if (_currentCacheKey == null) return [];
    return _cachedChats[_currentCacheKey!] ?? [];
  }

  void _changeCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _currentOffset = 0;
    });
    _loadInitialChats();
  }

  void _changeSort(String sort) {
    setState(() {
      _sortBy = sort;
      _currentOffset = 0;
    });
    _loadInitialChats();
  }

  void _changeChatType(String chatType) {
    setState(() {
      _chatType = chatType;
      _currentOffset = 0;
    });
    _loadInitialChats();
  }

  String _getCategoryDisplayName(String category) {
    final names = {
      'all': 'Все',
      'general': 'Общие',
      'technology': 'Технологии',
      'entertainment': 'Развлечения',
      'education': 'Образование',
      'sports': 'Спорт',
      'business': 'Бизнес',
      'gaming': 'Игры',
      'music': 'Музыка',
      'art': 'Искусство',
    };
    return names[category] ?? category;
  }

  String _getSortDisplayName(String sort) {
    return _sortOptions[sort] ?? sort;
  }

  String _getChatTypeDisplayName(String chatType) {
    return _chatTypeOptions[chatType] ?? chatType;
  }

  @override
  Widget build(BuildContext context) {
    final isLoadingMore =
        widget.chatProvider.chatState == ChatLoadingState.loadingMore;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).colorScheme.surface,
            Theme.of(context).colorScheme.background,
          ],
        ),
      ),
      child: Column(
        children: [
          // Заголовок с фильтрами (скрывается при скролле)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: _showHeader ? null : 0,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              boxShadow: _showHeader
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: _showHeader
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Типы чатов (если показываем не только каналы)
                      if (!widget.showChannelsOnly)
                        Container(
                          height: 42,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 6),
                            itemCount: _chatTypeOptions.length,
                            itemBuilder: (context, index) {
                              final chatType = _chatTypeOptions.keys.elementAt(
                                index,
                              );
                              return _buildChatTypeChip(chatType);
                            },
                          ),
                        ),

                      // Категории
                      Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 6),
                          itemCount: _categories.length,
                          itemBuilder: (context, index) {
                            final category = _categories[index];
                            return _buildCategoryChip(category);
                          },
                        ),
                      ),

                      // Сортировка
                      Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 6),
                          itemCount: _sortOptions.length,
                          itemBuilder: (context, index) {
                            final sortKey = _sortOptions.keys.elementAt(index);
                            return _buildSortChip(sortKey);
                          },
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                  )
                : const SizedBox.shrink(),
          ),

          // Список чатов
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshChats,
              color: Theme.of(context).colorScheme.primary,
              backgroundColor: Theme.of(context).colorScheme.surface,
              displacement: 40,
              child: _buildChatsList(_displayedChats, isLoadingMore),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatTypeChip(String chatType) {
    final isSelected = _chatType == chatType;

    return GestureDetector(
      onTap: () => _changeChatType(chatType),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.primary.withOpacity(0.9),
                  ],
                )
              : null,
          color: isSelected
              ? null
              : Theme.of(context).colorScheme.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withOpacity(0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _getChatTypeIcon(chatType),
              size: 14,
              color: isSelected
                  ? Colors.white
                  : Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
            const SizedBox(width: 4),
            Text(
              _getChatTypeDisplayName(chatType),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getChatTypeIcon(String chatType) {
    switch (chatType) {
      case 'all':
        return Icons.forum_rounded;
      case 'channel':
        return Icons.campaign_rounded;
      case 'group':
        return Icons.group_rounded;
      default:
        return Icons.chat_rounded;
    }
  }

  Widget _buildCategoryChip(String category) {
    final isSelected = _selectedCategory == category;

    return GestureDetector(
      onTap: () => _changeCategory(category),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.primary.withOpacity(0.9),
                  ],
                )
              : null,
          color: isSelected
              ? null
              : Theme.of(context).colorScheme.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withOpacity(0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          _getCategoryDisplayName(category),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _buildSortChip(String sort) {
    final isSelected = _sortBy == sort;

    return GestureDetector(
      onTap: () => _changeSort(sort),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.onSurface.withOpacity(0.15),
            width: isSelected ? 1.2 : 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _getSortIcon(sort),
              size: 14,
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
            const SizedBox(width: 4),
            Text(
              _getSortDisplayName(sort),
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getSortIcon(String sort) {
    switch (sort) {
      case 'popular':
        return Icons.trending_up_rounded;
      case 'new':
        return Icons.new_releases_rounded;
      case 'active':
        return Icons.flash_on_rounded;
      case 'members':
        return Icons.people_alt_rounded;
      default:
        return Icons.sort_rounded;
    }
  }

  Widget _buildChatsList(List<Chat> chats, bool isLoadingMore) {
    if (_isRefreshing) {
      return _buildLoading();
    }

    if (chats.isEmpty && !_isRefreshing) {
      return _buildEmptyState();
    }

    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            separatorBuilder: (context, index) => Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: Theme.of(context).dividerColor.withOpacity(0.05),
            ),
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chat = chats[index];
              final isSelected =
                  widget.chatProvider.selectedChat?.id == chat.id;
              return _buildChatListItem(chat, isSelected);
            },
          ),
        ),
        if (isLoadingMore)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildChatListItem(Chat chat, bool isSelected) {
    final isChannel = chat.type == 'channel';
    final isGroup = chat.type == 'group';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? Theme.of(context).colorScheme.primary.withOpacity(0.2)
              : Colors.transparent,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => widget.onChatSelected(chat),
          onLongPress: () => _showChannelOptions(context, chat),
          borderRadius: BorderRadius.circular(16),
          splashColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
          highlightColor: Theme.of(
            context,
          ).colorScheme.primary.withOpacity(0.05),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Stack(
                  children: [
                    _buildChatAvatar(chat),
                    if (chat.isVerified ?? false)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.verified_rounded,
                            size: 12,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: isChannel
                                  ? Theme.of(
                                      context,
                                    ).colorScheme.primary.withOpacity(0.1)
                                  : Theme.of(
                                      context,
                                    ).colorScheme.secondary.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isChannel
                                  ? Icons.campaign_rounded
                                  : Icons.group_rounded,
                              size: 12,
                              color: isChannel
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.secondary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              chat.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isChannel)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Канал',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (isGroup)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.secondary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Группа',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.secondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _getChatSubtitle(chat),
                              style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withOpacity(0.6),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _buildJoinButton(chat),
                        ],
                      ),
                      if (chat.tags != null && chat.tags!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: chat.tags!.take(2).map((tag) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.surfaceVariant.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '#$tag',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface.withOpacity(0.6),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatAvatar(Chat chat) {
    final isChannel = chat.type == 'channel';
    final isGroup = chat.type == 'group';

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: isChannel
              ? [
                  Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  Theme.of(context).colorScheme.primary.withOpacity(0.05),
                ]
              : isGroup
              ? [
                  Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                  Theme.of(context).colorScheme.secondary.withOpacity(0.05),
                ]
              : [
                  Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
                  Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: chat.avatarUrl != null && chat.avatarUrl!.isNotEmpty
            ? Image.network(
                chat.avatarUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _buildAvatarFallback(chat),
              )
            : _buildAvatarFallback(chat),
      ),
    );
  }

  Widget _buildAvatarFallback(Chat chat) {
    final isChannel = chat.type == 'channel';
    final isGroup = chat.type == 'group';

    IconData icon;
    Color color;

    if (isChannel) {
      icon = Icons.campaign_rounded;
      color = Theme.of(context).colorScheme.primary;
    } else if (isGroup) {
      icon = Icons.group_rounded;
      color = Theme.of(context).colorScheme.secondary;
    } else {
      icon = Icons.chat_rounded;
      color = Theme.of(context).colorScheme.onSurfaceVariant;
    }

    return Center(child: Icon(icon, size: 24, color: color.withOpacity(0.7)));
  }

  Widget _buildJoinButton(Chat chat) {
    final isMember = chat.isMember;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => isMember ? _leaveChat(chat) : _joinChat(chat),
        child: Container(
          width: 10, // Было 36
          height: 10, // Было 36
          decoration: BoxDecoration(
            color: isMember
                ? Theme.of(context).colorScheme.error.withOpacity(0.1)
                : Theme.of(context).colorScheme.primary.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(
              color: isMember
                  ? Theme.of(context).colorScheme.error.withOpacity(0.3)
                  : Theme.of(context).colorScheme.primary.withOpacity(0.3),
              width: 1.0, // Было 1.5
            ),
          ),
          child: Center(
            child: Icon(
              isMember ? Icons.remove_rounded : Icons.add_rounded,
              size: 10, // Было 18
              color: isMember
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }

  String _getChatSubtitle(Chat chat) {
    final parts = [];

    if (chat.description != null && chat.description!.isNotEmpty) {
      parts.add(chat.description!);
    }

    parts.add('${chat.participantsCount} участников');

    if (chat.category != null && chat.category!.isNotEmpty) {
      parts.add(_getCategoryDisplayName(chat.category!));
    }

    if (chat.lastMessagePreview != null &&
        chat.lastMessagePreview!.isNotEmpty) {
      parts.add('Последнее: ${chat.lastMessagePreview!}');
    }

    return parts.join(' • ');
  }

  Future<void> _joinChat(Chat chat) async {
    try {
      final success = await widget.chatProvider.joinChat(chat.id);

      if (success) {
        await _refreshChats();
        widget.onChatSelected(chat);
        _showSuccessSnackbar(
          chat.type == 'channel'
              ? 'Вы подписались на "${chat.name}"'
              : 'Вы вступили в "${chat.name}"',
        );
      } else {
        _showErrorSnackbar('Не удалось присоединиться');
      }
    } catch (e) {
      print('❌ Error joining chat: $e');
      _showErrorSnackbar('Ошибка присоединения');
    }
  }

  Future<void> _leaveChat(Chat chat) async {
    try {
      final success = await widget.chatProvider.leaveChat(chat.id);

      if (success) {
        await _refreshChats();
        _showSuccessSnackbar(
          chat.type == 'channel'
              ? 'Вы отписались от "${chat.name}"'
              : 'Вы вышли из "${chat.name}"',
        );
      } else {
        _showErrorSnackbar(
          chat.type == 'channel' ? 'Не удалось отписаться' : 'Не удалось выйти',
        );
      }
    } catch (e) {
      print('❌ Error leaving chat: $e');
      _showErrorSnackbar(
        chat.type == 'channel' ? 'Ошибка при отписке' : 'Ошибка при выходе',
      );
    }
  }

  void _showChannelOptions(BuildContext context, Chat chat) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.only(top: 60),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 30,
                spreadRadius: -5,
                offset: const Offset(0, -10),
              ),
            ],
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      _buildChatAvatar(chat),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    chat.name,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                if (chat.isVerified ?? false)
                                  Icon(
                                    Icons.verified_rounded,
                                    size: 20,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _getChatSubtitle(chat),
                              style: TextStyle(
                                fontSize: 14,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withOpacity(0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1, thickness: 0.5),

                _buildOptionTile(
                  icon: Icons.info_outline_rounded,
                  title: 'Информация о чате',
                  onTap: () {
                    Navigator.pop(context);
                    _showChatInfo(chat);
                  },
                ),

                _buildOptionTile(
                  icon: Icons.share_rounded,
                  title: 'Поделиться',
                  onTap: () {
                    Navigator.pop(context);
                    _shareChat(chat);
                  },
                ),

                if (chat.isMember)
                  _buildOptionTile(
                    icon: Icons.remove_circle_outline_rounded,
                    title: chat.type == 'channel' ? 'Отписаться' : 'Выйти',
                    color: Theme.of(context).colorScheme.error,
                    onTap: () {
                      Navigator.pop(context);
                      _showLeaveChatConfirmation(chat);
                    },
                  ),

                const SizedBox(height: 12),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.7),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      side: BorderSide(
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.withOpacity(0.2),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Закрыть'),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    Color? color,
    required VoidCallback onTap,
  }) {
    final tileColor = color ?? Theme.of(context).colorScheme.onSurface;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          child: Row(
            children: [
              Icon(icon, size: 24, color: tileColor),
              const SizedBox(width: 20),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 16, color: tileColor),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: tileColor.withOpacity(0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChatInfo(Chat chat) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Stack(
                    children: [
                      _buildChatAvatar(chat),
                      if (chat.isVerified ?? false)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.verified_rounded,
                              size: 20,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        chat.name,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      if (chat.isVerified ?? false)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Icon(
                            Icons.verified_rounded,
                            size: 24,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                    ],
                  ),
                ),
                if (chat.description != null && chat.description!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 8),
                    child: Text(
                      chat.description!,
                      style: TextStyle(
                        fontSize: 16,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.8),
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 24),
                _buildInfoItem(
                  'Тип',
                  chat.type == 'channel'
                      ? 'Канал'
                      : (chat.type == 'group' ? 'Группа' : 'Чат'),
                ),
                _buildInfoItem('Участников', '${chat.participantsCount}'),
                _buildInfoItem(
                  'Статус',
                  chat.isPublic ? 'Публичный' : 'Приватный',
                ),
                if (chat.category != null && chat.category!.isNotEmpty)
                  _buildInfoItem(
                    'Категория',
                    _getCategoryDisplayName(chat.category!),
                  ),
                _buildInfoItem('Создан', _formatDate(chat.createdAt)),
                const SizedBox(height: 32),
                Center(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.7),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      side: BorderSide(
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.withOpacity(0.2),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 12,
                      ),
                    ),
                    child: const Text('Закрыть'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontSize: 15,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  void _shareChat(Chat chat) {
    final shareText = chat.type == 'channel'
        ? 'Присоединяйтесь к каналу "${chat.name}"!'
        : 'Присоединяйтесь к группе "${chat.name}"!';
    _showSuccessSnackbar('Скопировано: $shareText');
  }

  Future<void> _showLeaveChatConfirmation(Chat chat) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          chat.type == 'channel' ? 'Отписаться?' : 'Выйти из группы?',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          chat.type == 'channel'
              ? 'Вы уверены, что хотите отписаться от канала "${chat.name}"?'
              : 'Вы уверены, что хотите выйти из группы "${chat.name}"?',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
            fontSize: 16,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Отмена',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(
              chat.type == 'channel' ? 'Отписаться' : 'Выйти',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final success = await widget.chatProvider.leaveChat(chat.id);

        if (success) {
          await _refreshChats();
          _showSuccessSnackbar(
            chat.type == 'channel'
                ? 'Вы отписались от канала "${chat.name}"'
                : 'Вы вышли из группы "${chat.name}"',
          );
        } else {
          _showErrorSnackbar(
            chat.type == 'channel'
                ? 'Не удалось отписаться'
                : 'Не удалось выйти из группы',
          );
        }
      } catch (e) {
        print('❌ Error leaving chat: $e');
        _showErrorSnackbar(
          chat.type == 'channel'
              ? 'Ошибка при отписке'
              : 'Ошибка при выходе из группы',
        );
      }
    }
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  Theme.of(context).colorScheme.primary.withOpacity(0.05),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: Stack(
              children: [
                Center(
                  child: Icon(
                    widget.showChannelsOnly
                        ? Icons.campaign_rounded
                        : Icons.forum_rounded,
                    size: 30,
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withOpacity(0.5),
                  ),
                ),
                Center(
                  child: SizedBox(
                    width: 45,
                    height: 45,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            widget.showChannelsOnly
                ? 'Загрузка каналов...'
                : 'Загрузка чатов...',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return RefreshIndicator(
      onRefresh: _refreshChats,
      color: Theme.of(context).colorScheme.primary,
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.7,
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).colorScheme.surfaceVariant,
                        Theme.of(
                          context,
                        ).colorScheme.surfaceVariant.withOpacity(0.5),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      widget.showChannelsOnly
                          ? Icons.campaign_outlined
                          : Icons.forum_outlined,
                      size: 56,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.3),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  widget.showChannelsOnly
                      ? 'Нет публичных каналов'
                      : 'Нет публичных чатов',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.8),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    widget.showChannelsOnly
                        ? 'Создайте свой канал или дождитесь появления новых'
                        : 'Создайте свой чат или дождитесь появления новых',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.6),
                      height: 1.6,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                if (!widget.showChannelsOnly)
                  ElevatedButton(
                    onPressed: () {
                      // TODO: Навигация к созданию чата
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 2,
                    ),
                    child: Text(
                      'Создать ${widget.showChannelsOnly ? 'канал' : 'чат'}',
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(12),
        elevation: 3,
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(12),
        elevation: 3,
      ),
    );
  }
}
