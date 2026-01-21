import 'package:flutter/material.dart';

/// AppBar в стиле Apple (iOS) с белым фоном и тонкой линией снизу
class AppleAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showBackButton;
  final List<Widget>? actions;
  final Widget? leading;
  final Color backgroundColor;
  final bool centerTitle;
  final TextStyle? titleStyle;
  final double? toolbarHeight;
  final EdgeInsets? titlePadding;
  final PreferredSizeWidget? bottom;
  final VoidCallback? onBackPressed;
  final bool showDivider;

  const AppleAppBar({
    super.key,
    required this.title,
    this.showBackButton = true,
    this.actions,
    this.leading,
    this.backgroundColor = Colors.white,
    this.centerTitle = false,
    this.titleStyle,
    this.toolbarHeight,
    this.titlePadding,
    this.bottom,
    this.onBackPressed,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    return AppBar(
      // Основные свойства
      backgroundColor: backgroundColor,
      foregroundColor: Colors.black,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,

      // Высота и отступы
      toolbarHeight: toolbarHeight ?? 56.0,
      titleSpacing: 0,

      // Кнопка назад (стиль iOS)
      automaticallyImplyLeading: false,
      leading:
          leading ??
          (showBackButton && Navigator.canPop(context)
              ? _buildBackButton(context, isIOS)
              : null),

      // Заголовок в стиле Apple
      title: Padding(
        padding:
            titlePadding ??
            EdgeInsets.only(
              left: centerTitle
                  ? 0
                  : (showBackButton && leading == null ? 0 : 16),
              right: 16,
            ),
        child: Text(
          title,
          style:
              titleStyle ??
              TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Colors.black,
                fontFamily: isIOS ? '.SF Pro Display' : 'Roboto',
                letterSpacing: -0.41,
              ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      centerTitle: centerTitle,

      // Действия справа
      actions: actions != null && actions!.isNotEmpty
          ? [
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: Row(mainAxisSize: MainAxisSize.min, children: actions!),
              ),
            ]
          : null,

      // Нижняя часть (для табов и т.д.)
      bottom: bottom,

      // Форма с тонкой линией
      shape: showDivider
          ? const Border(
              bottom: BorderSide(color: Color(0xFFC6C6C8), width: 0.5),
            )
          : null,
    );
  }

  Widget _buildBackButton(BuildContext context, bool isIOS) {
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
          isIOS ? Icons.chevron_left : Icons.arrow_back,
          size: isIOS ? 28 : 24,
          color: Colors.blue,
        ),
      ),
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
    toolbarHeight ?? 56.0 + (bottom?.preferredSize.height ?? 0),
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

  const AppleLargeTitleAppBar({
    super.key,
    required this.title,
    this.largeTitle,
    this.showBackButton = true,
    this.actions,
    this.backgroundColor = Colors.white,
    this.bottom,
    this.onBackPressed,
  });

  @override
  Widget build(BuildContext context) {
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
      shape: const Border(
        bottom: BorderSide(color: Color(0xFFC6C6C8), width: 0.5),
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
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                  fontFamily: isIOS ? '.SF Pro Display' : 'Roboto',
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
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                    fontFamily: isIOS ? '.SF Pro Display' : 'Roboto',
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
          isIOS ? Icons.chevron_left : Icons.arrow_back,
          size: isIOS ? 28 : 24,
          color: Colors.blue,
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
  final Color backgroundColor;
  final TextEditingController? controller;
  final bool autoFocus;

  const AppleSearchAppBar({
    super.key,
    required this.placeholder,
    required this.onSearchChanged,
    this.onCancel,
    this.actions,
    this.showCancelButton = true,
    this.backgroundColor = Colors.white,
    this.controller,
    this.autoFocus = false,
  });

  @override
  State<AppleSearchAppBar> createState() => _AppleSearchAppBarState();

  @override
  Size get preferredSize => const Size.fromHeight(56);
}

class _AppleSearchAppBarState extends State<AppleSearchAppBar> {
  late TextEditingController _controller;
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
  }

  @override
  Widget build(BuildContext context) {
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    return AppBar(
      backgroundColor: widget.backgroundColor,
      foregroundColor: Colors.black,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 56,
      leading: Container(
        margin: const EdgeInsets.only(left: 8),
        child: const Icon(Icons.search, color: Color(0xFF8E8E93), size: 22),
      ),
      title: Focus(
        onFocusChange: (hasFocus) {
          setState(() {
            _hasFocus = hasFocus;
          });
        },
        child: TextField(
          controller: _controller,
          onChanged: widget.onSearchChanged,
          autofocus: widget.autoFocus,
          decoration: InputDecoration(
            hintText: widget.placeholder,
            hintStyle: TextStyle(
              color: const Color(0xFF8E8E93),
              fontSize: 17,
              fontFamily: isIOS ? '.SF Pro Display' : 'Roboto',
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          style: TextStyle(
            fontSize: 17,
            color: Colors.black,
            fontFamily: isIOS ? '.SF Pro Display' : 'Roboto',
          ),
          cursorColor: Colors.blue,
        ),
      ),
      actions: [
        if (_hasFocus && widget.showCancelButton)
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: TextButton(
              onPressed: () {
                _controller.clear();
                widget.onSearchChanged('');
                FocusScope.of(context).unfocus();
                widget.onCancel?.call();
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                minimumSize: const Size(0, 44),
              ),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.blue,
                  fontSize: 17,
                  fontFamily: isIOS ? '.SF Pro Display' : 'Roboto',
                ),
              ),
            ),
          ),
        if (widget.actions != null && widget.actions!.isNotEmpty)
          ...widget.actions!,
      ],
      shape: const Border(
        bottom: BorderSide(color: Color(0xFFC6C6C8), width: 0.5),
      ),
    );
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }
}

/// AppBar с табами в стиле iOS
class AppleTabBarAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget> tabs;
  final TabController? tabController;
  final bool showBackButton;
  final List<Widget>? actions;
  final Color backgroundColor;
  final bool isScrollable;

  const AppleTabBarAppBar({
    super.key,
    required this.title,
    required this.tabs,
    this.tabController,
    this.showBackButton = true,
    this.actions,
    this.backgroundColor = Colors.white,
    this.isScrollable = true,
  });

  @override
  Widget build(BuildContext context) {
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    return AppBar(
      backgroundColor: backgroundColor,
      foregroundColor: Colors.black,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 112,
      // Высота AppBar + TabBar
      automaticallyImplyLeading: false,
      leading: showBackButton && Navigator.canPop(context)
          ? _buildBackButton(context, isIOS)
          : null,
      title: Padding(
        padding: EdgeInsets.only(
          left: showBackButton && Navigator.canPop(context) ? 0 : 16,
          top: 8,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            color: Colors.black,
            fontFamily: isIOS ? '.SF Pro Display' : 'Roboto',
            letterSpacing: -0.41,
          ),
        ),
      ),
      actions: actions != null && actions!.isNotEmpty
          ? [
              Padding(
                padding: const EdgeInsets.only(right: 8.0, top: 8.0),
                child: Row(mainAxisSize: MainAxisSize.min, children: actions!),
              ),
            ]
          : null,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Color(0xFFC6C6C8), width: 0.5),
            ),
          ),
          child: TabBar(
            controller: tabController,
            tabs: tabs,
            isScrollable: isScrollable,
            indicatorColor: Colors.blue,
            labelColor: Colors.blue,
            unselectedLabelColor: Color(0xFF8E8E93),
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              fontFamily: isIOS ? '.SF Pro Display' : 'Roboto',
            ),
            unselectedLabelStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              fontFamily: isIOS ? '.SF Pro Display' : 'Roboto',
            ),
            indicatorSize: TabBarIndicatorSize.label,
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton(BuildContext context, bool isIOS) {
    return IconButton(
      onPressed: () {
        Navigator.pop(context);
      },
      icon: Container(
        margin: const EdgeInsets.only(left: 8, top: 8),
        child: Icon(
          isIOS ? Icons.chevron_left : Icons.arrow_back,
          size: isIOS ? 28 : 24,
          color: Colors.blue,
        ),
      ),
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(112);
}

/// Простой белый AppBar с логотипом Akort Media слева
class AkortMediaAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool showBackButton;
  final List<Widget>? actions;
  final Color backgroundColor;
  final VoidCallback? onLogoPressed;

  const AkortMediaAppBar({
    super.key,
    this.showBackButton = false,
    this.actions,
    this.backgroundColor = Colors.white,
    this.onLogoPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppleAppBar(
      title: '',
      showBackButton: showBackButton,
      backgroundColor: backgroundColor,
      leading: showBackButton ? null : _buildLogo(context),
      actions: actions,
      centerTitle: false,
    );
  }

  Widget _buildLogo(BuildContext context) {
    return GestureDetector(
      onTap: onLogoPressed,
      child: Container(
        padding: const EdgeInsets.only(left: 16),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Akort',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2196F3),
                fontFamily: 'Arial',
              ),
            ),
            Text(
              ' Media',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w400,
                color: Colors.black87,
                fontFamily: 'Arial',
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(56);
}

/// Постоянный AppBar для Akort Media с логотипом слева и кнопками справа
class AkortMediaMainAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final VoidCallback? onNotificationsPressed;
  final VoidCallback? onSearchPressed;
  final Color backgroundColor;

  const AkortMediaMainAppBar({
    super.key,
    this.onNotificationsPressed,
    this.onSearchPressed,
    this.backgroundColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: backgroundColor,
      foregroundColor: Colors.black,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 56.0,
      titleSpacing: 0,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          // Логотип Akort Media слева
          Container(
            padding: const EdgeInsets.only(left: 16),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Akort',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                    fontFamily: 'Arial',
                  ),
                ),
                Text(
                  ' Media',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w400,
                    color: Colors.black87,
                    fontFamily: 'Arial',
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Кнопки справа
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_outlined,
                  color: Colors.black,
                ),
                onPressed:
                    onNotificationsPressed ??
                    () {
                      // TODO: Открыть уведомления
                    },
              ),
              IconButton(
                icon: const Icon(Icons.search, color: Colors.black),
                onPressed:
                    onSearchPressed ??
                    () {
                      // TODO: Открыть поиск
                    },
              ),
            ],
          ),
        ],
      ),
      shape: const Border(
        bottom: BorderSide(color: Color(0xFFC6C6C8), width: 0.5),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(56);
}
