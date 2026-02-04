import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_app/providers/news_providers/notification_provider.dart';
import 'package:my_app/providers/news_providers/search_provider.dart';
import 'package:my_app/core/models/feed_models/notification.dart';
import '../../providers/auth_provider.dart';

/// Базовый AppBar с поддержкой адаптивной ширины
abstract class BaseAkortAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final Color backgroundColor;
  final bool showDivider;
  final double? maxContentWidth;
  final String? layoutType;
  final double? toolbarHeight;

  const BaseAkortAppBar({
    super.key,
    this.backgroundColor = Colors.white,
    this.showDivider = true,
    this.maxContentWidth,
    this.layoutType,
    this.toolbarHeight,
  });

  // Метод для определения типа layout
  String _getLayoutType(BuildContext context) {
    if (layoutType != null) return layoutType!;

    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    if (screenWidth < 768) {
      return 'mobile';
    } else if (screenWidth < 1260) {
      return 'tablet';
    } else {
      return 'desktop';
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLayoutType = _getLayoutType(context);
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;

    final useMaxWidth = currentLayoutType == 'desktop' &&
        screenWidth > 1260.0 &&
        maxContentWidth != null;

    Widget content = Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: showDivider
            ? Border(
          bottom: BorderSide(
            color: Theme
                .of(context)
                .dividerColor
                .withOpacity(0.1),
            width: 0.5,
          ),
        )
            : null,
      ),
      child: buildContent(context, currentLayoutType),
    );

    if (useMaxWidth) {
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth!),
          child: content,
        ),
      );
    }

    return content;
  }

  Widget buildContent(BuildContext context, String layoutType);

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight ?? 56);
}

/// AppBar в стиле Apple (iOS) с белым фоном и тонкой линией снизу
class AppleAppBar extends BaseAkortAppBar {
  final String title;
  final bool showBackButton;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;
  final TextStyle? titleStyle;
  final EdgeInsets? titlePadding;
  final PreferredSizeWidget? bottom;
  final VoidCallback? onBackPressed;
  final bool forceBackButton;
  final Color? backButtonColor;

  const AppleAppBar({
    super.key,
    required this.title,
    this.showBackButton = true,
    this.actions,
    this.leading,
    super.backgroundColor = Colors.white,
    this.centerTitle = false,
    this.titleStyle,
    super.toolbarHeight,
    this.titlePadding,
    this.bottom,
    this.onBackPressed,
    super.showDivider = true,
    super.maxContentWidth,
    super.layoutType,
    this.forceBackButton = false,
    this.backButtonColor,
  });

  @override
  Widget buildContent(BuildContext context, String layoutType) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    return SizedBox(
      height: toolbarHeight ?? 56,
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                // Кнопка назад
                if (showBackButton &&
                    (Navigator.canPop(context) || forceBackButton))
                  _buildBackButton(context, isIOS),
                if (leading != null) leading!,

                // Заголовок
                Expanded(
                  child: Padding(
                    padding: titlePadding ??
                        EdgeInsets.only(
                          left: centerTitle
                              ? 0
                              : (showBackButton && leading == null ? 0 : 16),
                          right: 16,
                        ),
                    child: Text(
                      title,
                      style: titleStyle ??
                          theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : Colors.black87,
                            letterSpacing: -0.41,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: centerTitle ? TextAlign.center : TextAlign
                          .left,
                    ),
                  ),
                ),

                // Действия справа
                if (actions != null && actions!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Row(
                        mainAxisSize: MainAxisSize.min, children: actions!),
                  ),
              ],
            ),
          ),
          if (bottom != null) bottom!,
        ],
      ),
    );
  }

  Widget _buildBackButton(BuildContext context, bool isIOS) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = backButtonColor ??
        (isDark ? Colors.white : theme.primaryColor);

    return IconButton(
      onPressed: () {
        if (onBackPressed != null) {
          onBackPressed!();
        } else {
          Navigator.pop(context);
        }
      },
      icon: Container(
        margin: const EdgeInsets.only(left: 8),
        child: Icon(
          isIOS ? Icons.chevron_left : Icons.arrow_back_ios_rounded,
          size: isIOS ? 28 : 24,
          color: color,
        ),
      ),
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
    (toolbarHeight ?? 56.0) + (bottom?.preferredSize.height ?? 0),
  );
}

/// AppBar с большим заголовком (как в iOS контактах, заметках и т.д.)
class AppleLargeTitleAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final String? largeTitle;
  final bool showBackButton;
  final List<Widget>? actions;
  final Color backgroundColor;
  final PreferredSizeWidget? bottom;
  final VoidCallback? onBackPressed;
  final Color? backButtonColor;

  const AppleLargeTitleAppBar({
    super.key,
    required this.title,
    this.largeTitle,
    this.showBackButton = true,
    this.actions,
    this.backgroundColor = Colors.white,
    this.bottom,
    this.onBackPressed,
    this.backButtonColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    return SliverAppBar(
      floating: true,
      snap: true,
      pinned: true,
      expandedHeight: 140,
      backgroundColor: backgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leading: showBackButton && Navigator.canPop(context)
          ? _buildBackButton(context, isIOS)
          : null,
      title: _buildCollapsedTitle(context, isIOS),
      actions: actions != null && actions!.isNotEmpty
          ? [
        Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: Row(mainAxisSize: MainAxisSize.min, children: actions!),
        ),
      ]
          : null,
      bottom: bottom,
      shape: Border(
        bottom: BorderSide(
          color: theme.dividerColor.withOpacity(0.1),
          width: 0.5,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Container(
          color: backgroundColor,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 16, right: 16),
              child: Text(
                largeTitle ?? title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : Colors.black87,
                  letterSpacing: -0.41,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCollapsedTitle(BuildContext context, bool isIOS) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedOpacity(
      opacity: 1.0,
      duration: const Duration(milliseconds: 200),
      child: Container(
        color: backgroundColor,
        child: Row(
          children: [
            if (showBackButton && Navigator.canPop(context))
              const SizedBox(width: 48),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: showBackButton && Navigator.canPop(context) ? 0 : 16,
                ),
                child: Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                    letterSpacing: -0.41,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackButton(BuildContext context, bool isIOS) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = backButtonColor ??
        (isDark ? Colors.white : theme.primaryColor);

    return IconButton(
      onPressed: () {
        if (onBackPressed != null) {
          onBackPressed!();
        } else {
          Navigator.pop(context);
        }
      },
      icon: Container(
        margin: const EdgeInsets.only(left: 8),
        child: Icon(
          isIOS ? Icons.chevron_left : Icons.arrow_back_ios_rounded,
          size: isIOS ? 28 : 24,
          color: color,
        ),
      ),
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(140 + (bottom?.preferredSize.height ?? 0));
}

/// AppBar с поиском в стиле iOS
class AppleSearchAppBar extends StatefulWidget implements PreferredSizeWidget {
  final String placeholder;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback? onCancel;
  final List<Widget>? actions;
  final bool showCancelButton;
  final TextEditingController? controller;
  final bool autoFocus;
  final double? maxContentWidth;
  final String? layoutType;
  final bool showSearchResults;
  final Color? backgroundColor;
  final Color? searchIconColor;
  final Color? textColor;

  const AppleSearchAppBar({
    super.key,
    required this.placeholder,
    required this.onSearchChanged,
    this.onCancel,
    this.actions,
    this.showCancelButton = true,
    this.controller,
    this.autoFocus = false,
    this.maxContentWidth,
    this.layoutType,
    this.showSearchResults = true,
    this.backgroundColor,
    this.searchIconColor,
    this.textColor,
  });

  @override
  State<AppleSearchAppBar> createState() => _AppleSearchAppBarState();

  @override
  Size get preferredSize => const Size.fromHeight(56);
}

class _AppleSearchAppBarState extends State<AppleSearchAppBar> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _hasFocus = false;
  Timer? _searchDebounceTimer;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = FocusNode();

    _focusNode.addListener(() {
      setState(() {
        _hasFocus = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _focusNode.dispose();
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _handleSearch(String query) {
    // Дебаунс поиска (500ms)
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        widget.onSearchChanged(query);

        final searchProvider = context.read<SearchProvider>();
        searchProvider.addToHistory(query);

        // Если строка не пустая, выполняем поиск
        if (query
            .trim()
            .isNotEmpty) {
          searchProvider.search(
            query: query,
            type: 'posts',
            clearPrevious: true,
          );
        } else {
          searchProvider.clearResults();
        }
      }
    });
  }

  void _handleClear() {
    _controller.clear();
    widget.onSearchChanged('');

    final searchProvider = context.read<SearchProvider>();
    searchProvider.clearResults();

    _focusNode.unfocus();
    widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;

    String currentLayoutType = widget.layoutType ?? 'mobile';
    if (screenWidth < 768) {
      currentLayoutType = 'mobile';
    } else if (screenWidth < 1260) {
      currentLayoutType = 'tablet';
    } else {
      currentLayoutType = 'desktop';
    }

    final useMaxWidth = currentLayoutType == 'desktop' &&
        screenWidth > 1260.0 &&
        widget.maxContentWidth != null;

    final backgroundColor = widget.backgroundColor ??
        (isDark ? theme.colorScheme.surface : Colors.white);
    final searchIconColor = widget.searchIconColor ??
        (isDark ? Colors.grey[400] : Colors.grey[600]);
    final textColor = widget.textColor ??
        (isDark ? Colors.white : Colors.black87);

    Widget content = Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor.withOpacity(0.1),
            width: 0.5,
          ),
        ),
      ),
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            // Иконка поиска
            Container(
              margin: const EdgeInsets.only(left: 16),
              child: Icon(
                  Icons.search_rounded,
                  color: searchIconColor,
                  size: 22
              ),
            ),
            const SizedBox(width: 8),

            // Поле поиска
            Expanded(
              child: Focus(
                onFocusChange: (hasFocus) {
                  setState(() {
                    _hasFocus = hasFocus;
                  });
                },
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  onChanged: _handleSearch,
                  autofocus: widget.autoFocus,
                  decoration: InputDecoration(
                    hintText: widget.placeholder,
                    hintStyle: theme.textTheme.bodyLarge?.copyWith(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.only(right: 8),
                  ),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: textColor,
                  ),
                  cursorColor: theme.primaryColor,
                ),
              ),
            ),

            // Кнопка отмены и другие действия
            if (_hasFocus && widget.showCancelButton)
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: TextButton(
                  onPressed: _handleClear,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    minimumSize: const Size(0, 44),
                  ),
                  child: Text(
                    'Отмена',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.primaryColor,
                    ),
                  ),
                ),
              ),
            if (widget.actions != null && widget.actions!.isNotEmpty)
              ...widget.actions!,
          ],
        ),
      ),
    );

    if (useMaxWidth) {
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: widget.maxContentWidth!),
          child: content,
        ),
      );
    }

    return content;
  }
}

/// AppBar с табами в стиле iOS
class AppleTabBarAppBar extends BaseAkortAppBar {
  final String title;
  final List<Widget> tabs;
  final TabController? tabController;
  final bool showBackButton;
  final List<Widget>? actions;
  final bool isScrollable;
  final PreferredSizeWidget? bottom;

  const AppleTabBarAppBar({
    super.key,
    required this.title,
    required this.tabs,
    this.tabController,
    this.showBackButton = true,
    this.actions,
    super.backgroundColor = Colors.white,
    this.isScrollable = true,
    super.toolbarHeight = 112,
    super.maxContentWidth,
    super.layoutType,
    this.bottom,
  }) : super(showDivider: false);

  @override
  Widget buildContent(BuildContext context, String layoutType) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        SizedBox(
          height: 64,
          child: Row(
            children: [
              if (showBackButton && Navigator.canPop(context))
                _buildBackButton(context),

              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: showBackButton && Navigator.canPop(context) ? 0 : 16,
                    top: 8,
                  ),
                  child: Text(
                    title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : Colors.black87,
                      letterSpacing: -0.41,
                    ),
                  ),
                ),
              ),

              if (actions != null && actions!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 8.0, top: 8.0),
                  child: Row(
                      mainAxisSize: MainAxisSize.min, children: actions!),
                ),
            ],
          ),
        ),

        Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: theme.dividerColor.withOpacity(0.1),
                width: 0.5,
              ),
            ),
          ),
          height: 48,
          child: TabBar(
            controller: tabController,
            tabs: tabs,
            isScrollable: isScrollable,
            indicatorColor: theme.primaryColor,
            labelColor: theme.primaryColor,
            unselectedLabelColor: isDark ? Colors.grey[400] : Colors.grey[600],
            indicatorSize: TabBarIndicatorSize.label,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            labelStyle: theme.textTheme.labelLarge,
            unselectedLabelStyle: theme.textTheme.labelMedium,
          ),
        ),

        if (bottom != null) bottom!,
      ],
    );
  }

  Widget _buildBackButton(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return IconButton(
      onPressed: () {
        Navigator.pop(context);
      },
      icon: Container(
        margin: const EdgeInsets.only(left: 8, top: 8),
        child: Icon(
          Icons.arrow_back_ios_rounded,
          size: 24,
          color: isDark ? Colors.white : theme.primaryColor,
        ),
      ),
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(
        (toolbarHeight ?? 112) + (bottom?.preferredSize.height ?? 0),
      );
}

/// Постоянный AppBar для Akort Media с логотипом слева и уведомлениями справа
class AkortMediaMainAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback? onNotificationsPressed;
  final VoidCallback? onSearchPressed;
  final Color backgroundColor;
  final double? maxContentWidth;
  final String? layoutType;

  const AkortMediaMainAppBar({
    super.key,
    this.onNotificationsPressed,
    this.onSearchPressed,
    this.backgroundColor = Colors.white,
    this.maxContentWidth,
    this.layoutType,
  });

  Future<void> _refreshNotifications(BuildContext context) async {
    final provider = context.read<NotificationProvider>();
    await provider.refreshNotifications();
  }

  void _handleNotificationsPressed(BuildContext context) {
    final authProvider = context.read<AuthProvider>();

    if (!authProvider.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
              'Для просмотра уведомлений необходимо войти в систему'),
          backgroundColor: Theme
              .of(context)
              .colorScheme
              .error,
        ),
      );
      return;
    }

    if (onNotificationsPressed != null) {
      onNotificationsPressed!();
    } else {
      final screenWidth = MediaQuery
          .of(context)
          .size
          .width;
      final isDesktop = screenWidth >= 768;

      if (isDesktop) {
        _showDesktopNotifications(context);
      } else {
        _showMobileNotifications(context);
      }
    }
  }

  void _showDesktopNotifications(BuildContext context) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    final width = screenWidth >= 1260 ? 380.0 : 320.0;

    showDialog(
      context: context,
      builder: (context) =>
          Dialog(
            insetPadding: EdgeInsets.only(
              top: 56 + MediaQuery
                  .of(context)
                  .padding
                  .top,
              right: 16,
              bottom: 16,
            ),
            alignment: Alignment.topRight,
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            child: NotificationDialog(
              width: width,
            ),
          ),
    );
  }

  void _showMobileNotifications(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          DraggableScrollableSheet(
            initialChildSize: 0.9,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            snap: true,
            builder: (context, scrollController) {
              return NotificationBottomSheet(
                scrollController: scrollController,
                onClose: () => Navigator.pop(context),
              );
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;

    String currentLayoutType = layoutType ?? 'mobile';
    if (screenWidth < 768) {
      currentLayoutType = 'mobile';
    } else if (screenWidth < 1260) {
      currentLayoutType = 'tablet';
    } else {
      currentLayoutType = 'desktop';
    }

    final useMaxWidth = currentLayoutType == 'desktop' &&
        screenWidth > 1260.0 &&
        maxContentWidth != null;

    Widget content = Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor.withOpacity(0.1),
            width: 0.5,
          ),
        ),
      ),
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            // Логотип Akort Media
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: GestureDetector(
                onTap: () {
                  // Навигация на главную
                  Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/',
                          (route) => false
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Akort',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.primaryColor,
                      ),
                    ),
                    Text(
                      'Media',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Spacer(),

            // Уведомления и поиск
            Consumer<NotificationProvider>(
              builder: (context, provider, child) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Кнопка уведомлений
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.notifications_outlined,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          onPressed: () => _handleNotificationsPressed(context),
                        ),
                        if (provider.unreadCount > 0)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),

                    // Кнопка поиска
                    IconButton(
                      icon: Icon(
                        Icons.search_rounded,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      onPressed: onSearchPressed ??
                              () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) =>
                                  DraggableScrollableSheet(
                                    initialChildSize: 0.9,
                                    minChildSize: 0.5,
                                    maxChildSize: 0.95,
                                    snap: true,
                                    builder: (context, scrollController) {
                                      return Container(
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.surface,
                                          borderRadius: const BorderRadius
                                              .vertical(
                                            top: Radius.circular(24),
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            AppleSearchAppBar(
                                              placeholder: 'Поиск постов, людей, хештегов...',
                                              onSearchChanged: (query) {},
                                              showCancelButton: true,
                                              onCancel: () =>
                                                  Navigator.pop(context),
                                            ),
                                            Expanded(
                                              child: Center(
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment
                                                      .center,
                                                  children: [
                                                    Icon(
                                                      Icons.search_rounded,
                                                      size: 64,
                                                      color: theme.dividerColor,
                                                    ),
                                                    const SizedBox(height: 16),
                                                    Text(
                                                      'Начните вводить запрос',
                                                      style: theme.textTheme
                                                          .titleMedium
                                                          ?.copyWith(
                                                        color: theme
                                                            .dividerColor,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                            );
                          },
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );

    if (useMaxWidth) {
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth!),
          child: content,
        ),
      );
    }

    return content;
  }

  @override
  Size get preferredSize => const Size.fromHeight(56);
}

/// Диалог для десктопных уведомлений
class NotificationDialog extends StatelessWidget {
  final double width;

  const NotificationDialog({
    super.key,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: isDark ? theme.colorScheme.surface : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              spreadRadius: 0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Заголовок
            _buildHeader(context),
            // Список уведомлений
            Expanded(
              child: _buildNotificationList(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor.withOpacity(0.1),
          ),
        ),
      ),
      child: Row(
        children: [
          Text(
            'Уведомления',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const Spacer(),
          Consumer<NotificationProvider>(
            builder: (context, provider, child) {
              if (provider.unreadCount > 0) {
                return TextButton(
                  onPressed: () => provider.markAllAsRead(),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    backgroundColor: theme.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Отметить все',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }
              return const SizedBox();
            },
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
              Icons.close_rounded,
              size: 20,
              color: isDark ? Colors.white : Colors.black87,
            ),
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, provider, child) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;

        final authProvider = context.read<AuthProvider>();
        if (!authProvider.isAuthenticated) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.login_rounded,
                    size: 48,
                    color: theme.dividerColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Войдите в систему,\nчтобы видеть уведомления',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.dividerColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        if (provider.isLoading && provider.notifications.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final notifications = provider.notifications;

        if (notifications.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_none_rounded,
                    size: 48,
                    color: theme.dividerColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Уведомлений нет',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.dividerColor,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => provider.refreshNotifications(),
          child: ListView.builder(
            padding: EdgeInsets.zero,
            itemCount: notifications.length +
                (provider.hasMoreNotifications ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == notifications.length) {
                return provider.isLoadingMore
                    ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator()),
                )
                    : provider.hasMoreNotifications
                    ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: TextButton(
                    onPressed: () => provider.loadMoreNotifications(),
                    child: const Text('Загрузить еще'),
                  ),
                )
                    : const SizedBox();
              }

              final notification = notifications[index];
              return _buildNotificationItem(notification, provider, context);
            },
          ),
        );
      },
    );
  }

  Widget _buildNotificationItem(FeedNotification notification,
      NotificationProvider provider, BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final username = notification.fromUser.username;
    final avatarUrl = notification.fromUser.avatarUrl ?? '';
    final message = notification.message;
    final timeAgo = notification.timeAgo;

    return InkWell(
      onTap: () async {
        if (!notification.isRead) {
          await provider.markAsRead(notification.id);
        }

        if (notification.hasEntity && notification.entityId != null) {
          Navigator.pop(context);

          if (notification.isPostLike || notification.isComment ||
              notification.isRepost) {
            Navigator.pushNamed(
              context,
              '/post/${notification.entityId}',
            );
          } else
          if (notification.isCommentReply || notification.isCommentLike) {
            Navigator.pushNamed(
              context,
              '/comments/${notification.entityId}',
            );
          }
        } else if (notification.isFollow) {
          Navigator.pop(context);
          Navigator.pushNamed(
            context,
            '/profile/${notification.fromUser.id}',
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: notification.isRead
              ? Colors.transparent
              : (isDark ? theme.primaryColor.withOpacity(0.1) : theme
              .primaryColor.withOpacity(0.05)),
          border: Border(
            bottom: BorderSide(
              color: theme.dividerColor.withOpacity(0.1),
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Аватарка
            CircleAvatar(
              radius: 20,
              backgroundColor: theme.colorScheme.secondary.withOpacity(0.1),
              backgroundImage: avatarUrl.isNotEmpty
                  ? NetworkImage(avatarUrl)
                  : null,
              child: avatarUrl.isEmpty && username.isNotEmpty
                  ? Text(
                username[0].toUpperCase(),
                style: TextStyle(
                  color: theme.primaryColor,
                  fontWeight: FontWeight.w500,
                ),
              )
                  : null,
            ),
            const SizedBox(width: 12),

            // Контент
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    username,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        timeAgo,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark ? Colors.grey[400] : Colors.grey[500],
                        ),
                      ),
                      if (!notification.isRead)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: theme.primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Боттом шит уведомлений для мобильных
class NotificationBottomSheet extends StatelessWidget {
  final ScrollController scrollController;
  final VoidCallback onClose;

  const NotificationBottomSheet({
    super.key,
    required this.scrollController,
    required this.onClose,
  });

  Future<void> _refreshNotifications(BuildContext context) async {
    final provider = context.read<NotificationProvider>();
    await provider.refreshNotifications();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surface : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Индикатор свайпа
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.dividerColor.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Заголовок
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Text(
                  'Уведомления',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const Spacer(),
                Consumer<NotificationProvider>(
                  builder: (context, provider, child) {
                    if (provider.unreadCount > 0) {
                      return GestureDetector(
                        onTap: () => provider.markAllAsRead(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: theme.primaryColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Прочитать все',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    }
                    return const SizedBox();
                  },
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                  onPressed: onClose,
                ),
              ],
            ),
          ),

          // Список
          Expanded(
            child: Consumer<NotificationProvider>(
              builder: (context, provider, child) {
                final authProvider = context.read<AuthProvider>();
                if (!authProvider.isAuthenticated) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.login_rounded,
                            size: 64,
                            color: theme.dividerColor,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Войдите в систему,\nчтобы видеть уведомления',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.dividerColor,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (provider.isLoading && provider.notifications.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final notifications = provider.notifications;

                if (notifications.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 64,
                            color: theme.dividerColor,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Уведомлений нет',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.dividerColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => _refreshNotifications(context),
                  child: ListView.builder(
                    controller: scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: notifications.length +
                        (provider.hasMoreNotifications ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == notifications.length) {
                        return provider.isLoadingMore
                            ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: CircularProgressIndicator()),
                        )
                            : provider.hasMoreNotifications
                            ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: TextButton(
                            onPressed: () => provider.loadMoreNotifications(),
                            child: const Text('Загрузить еще'),
                          ),
                        )
                            : const SizedBox();
                      }

                      final notification = notifications[index];
                      return _buildNotificationItem(
                          notification, provider, context);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(FeedNotification notification,
      NotificationProvider provider, BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final username = notification.fromUser.username;
    final avatarUrl = notification.fromUser.avatarUrl ?? '';
    final message = notification.message;
    final timeAgo = notification.timeAgo;

    return InkWell(
      onTap: () async {
        if (!notification.isRead) {
          await provider.markAsRead(notification.id);
        }

        if (notification.hasEntity && notification.entityId != null) {
          if (notification.isPostLike || notification.isComment ||
              notification.isRepost) {
            Navigator.pushNamed(
              context,
              '/post/${notification.entityId}',
            );
          } else
          if (notification.isCommentReply || notification.isCommentLike) {
            Navigator.pushNamed(
              context,
              '/comments/${notification.entityId}',
            );
          }
        } else if (notification.isFollow) {
          Navigator.pushNamed(
            context,
            '/profile/${notification.fromUser.id}',
          );
        }
        onClose();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: notification.isRead
              ? Colors.transparent
              : (isDark ? theme.primaryColor.withOpacity(0.1) : theme
              .primaryColor.withOpacity(0.05)),
          border: Border(
            bottom: BorderSide(
              color: theme.dividerColor.withOpacity(0.1),
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: theme.colorScheme.secondary.withOpacity(0.1),
              backgroundImage: avatarUrl.isNotEmpty
                  ? NetworkImage(avatarUrl)
                  : null,
              child: avatarUrl.isEmpty && username.isNotEmpty
                  ? Text(
                username[0].toUpperCase(),
                style: TextStyle(
                  color: theme.primaryColor,
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),
              )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    username,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        timeAgo,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark ? Colors.grey[400] : Colors.grey[500],
                        ),
                      ),
                      if (!notification.isRead)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: theme.primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}