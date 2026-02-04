import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class TrendingHashtagsSidebar extends StatelessWidget {
  final List<dynamic> hashtags;
  final ValueChanged<String>? onHashtagTap;
  final VoidCallback? onShowAllTap;
  final Color? accentColor;
  final bool showPostsCount;

  const TrendingHashtagsSidebar({
    Key? key,
    required this.hashtags,
    this.onHashtagTap,
    this.onShowAllTap,
    this.accentColor,
    this.showPostsCount = true,
  }) : super(key: key);

  // Метод для извлечения имени хештега из объекта Hashtag
  String _getHashtagName(dynamic hashtag) {
    if (hashtag is String) {
      return hashtag;
    } else if (hashtag is Map<String, dynamic>) {
      final name =
          hashtag['name']?.toString() ?? hashtag['hashtag']?.toString() ?? '';
      return name.startsWith('#') ? name.substring(1) : name;
    } else {
      try {
        final str = hashtag.toString();
        if (str.contains('Hashtag{') && str.contains('name:')) {
          final start = str.indexOf('name:') + 5;
          final end = str.indexOf(',', start);
          if (end != -1) {
            final namePart = str.substring(start, end).trim();
            if (namePart.startsWith('#')) {
              return namePart.substring(1);
            }
            return namePart;
          }
        }
        return str;
      } catch (e) {
        return '';
      }
    }
  }

  // Метод для извлечения количества постов
  int _getHashtagPostsCount(dynamic hashtag) {
    if (hashtag is Map<String, dynamic>) {
      return (hashtag['posts'] ??
              hashtag['postsCount'] ??
              hashtag['count'] ??
              0)
          .toInt();
    } else {
      try {
        final str = hashtag.toString();
        if (str.contains('Hashtag{') && str.contains('posts:')) {
          final start = str.indexOf('posts:') + 6;
          final end = str.indexOf(',', start);
          if (end != -1) {
            final postsStr = str.substring(start, end).trim();
            return int.tryParse(postsStr) ?? 0;
          }
        }
        return 0;
      } catch (e) {
        return 0;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Фильтруем пустые хештеги
    final validHashtags = hashtags.where((h) {
      final name = _getHashtagName(h);
      return name.isNotEmpty;
    }).toList();

    if (validHashtags.isEmpty) {
      return Container(
        width: 320,
        margin: const EdgeInsets.only(left: 16, top: 16, bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Theme.of(context).dividerColor.withOpacity(0.1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.trending_up_rounded,
              size: 48,
              color: Theme.of(context).colorScheme.outline.withOpacity(0.5),
            ),
            const SizedBox(height: 12),
            Text(
              'Тренды появятся здесь',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ),
      );
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resolvedAccentColor =
        accentColor ?? Theme.of(context).colorScheme.primary;

    return Container(
      width: 320,
      margin: const EdgeInsets.only(left: 16, top: 16, bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Theme.of(context).dividerColor.withOpacity(0.1),
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 25,
              spreadRadius: -5,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Заголовок
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            resolvedAccentColor.withOpacity(0.15),
                            resolvedAccentColor.withOpacity(0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.trending_up_rounded,
                        size: 22,
                        color: resolvedAccentColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Тренды',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          'Популярные темы',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (onShowAllTap != null)
                  TextButton(
                    onPressed: onShowAllTap,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Все',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: resolvedAccentColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Основные тренды (первые 5)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              children: validHashtags
                  .take(5)
                  .map(
                    (hashtag) => _buildMainHashtagItem(
                      context,
                      hashtag: hashtag,
                      index: validHashtags.indexOf(hashtag),
                      accentColor: resolvedAccentColor,
                    ),
                  )
                  .toList(),
            ),
          ),

          // Разделитель
          if (validHashtags.length > 5)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Divider(
                height: 32,
                color: theme.dividerColor.withOpacity(0.1),
              ),
            ),

          // Дополнительные тренды (6-10)
          if (validHashtags.length > 5)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Ещё в тренде',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface.withOpacity(0.8),
                      ),
                    ),
                  ),
                  Column(
                    children: validHashtags
                        .skip(5)
                        .take(5)
                        .map(
                          (hashtag) => _buildSecondaryHashtagItem(
                            context,
                            hashtag: hashtag,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMainHashtagItem(
    BuildContext context, {
    required dynamic hashtag,
    required int index,
    required Color accentColor,
  }) {
    final theme = Theme.of(context);
    final rank = index + 1;
    final name = _getHashtagName(hashtag);
    final postsCount = _getHashtagPostsCount(hashtag);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => onHashtagTap?.call(name),
          borderRadius: BorderRadius.circular(14),
          splashColor: accentColor.withOpacity(0.1),
          highlightColor: accentColor.withOpacity(0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Ранг с цветным фоном
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _getRankColor(rank, accentColor, theme),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$rank',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: _getRankTextColor(rank, theme),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Информация о хештеге
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '#',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: accentColor,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (showPostsCount)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.article_outlined,
                                size: 12,
                                color: theme.colorScheme.outline,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${_formatPostCount(postsCount)} постов',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.outline,
                                ),
                              ),
                              const Spacer(),
                              if (postsCount > 1000)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getTrendBadgeColor(rank, theme),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _getTrendIcon(postsCount),
                                        size: 10,
                                        color: _getTrendIconColor(rank, theme),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _getTrendText(postsCount),
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: _getTrendIconColor(
                                                rank,
                                                theme,
                                              ),
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                // Стрелка
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: theme.colorScheme.outline.withOpacity(0.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryHashtagItem(
    BuildContext context, {
    required dynamic hashtag,
  }) {
    final theme = Theme.of(context);
    final name = _getHashtagName(hashtag);
    final postsCount = _getHashtagPostsCount(hashtag);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () => onHashtagTap?.call(name),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.6),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '#$name',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (showPostsCount)
                Text(
                  _formatPostCount(postsCount),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPostCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }

  Color _getRankColor(int rank, Color accentColor, ThemeData theme) {
    switch (rank) {
      case 1:
        return accentColor.withOpacity(0.15);
      case 2:
        return theme.colorScheme.secondary.withOpacity(0.1);
      case 3:
        return theme.colorScheme.tertiary.withOpacity(0.1);
      default:
        return theme.colorScheme.surfaceVariant.withOpacity(0.3);
    }
  }

  Color _getRankTextColor(int rank, ThemeData theme) {
    switch (rank) {
      case 1:
        return theme.colorScheme.primary;
      case 2:
        return theme.colorScheme.secondary;
      case 3:
        return theme.colorScheme.tertiary;
      default:
        return theme.colorScheme.onSurface.withOpacity(0.6);
    }
  }

  IconData _getTrendIcon(int postsCount) {
    if (postsCount > 10000) return Icons.whatshot_rounded;
    if (postsCount > 1000) return Icons.trending_up_rounded;
    if (postsCount > 100) return Icons.arrow_upward_rounded;
    return Icons.circle_rounded;
  }

  Color _getTrendBadgeColor(int rank, ThemeData theme) {
    switch (rank) {
      case 1:
        return theme.colorScheme.primary.withOpacity(0.1);
      case 2:
        return theme.colorScheme.secondary.withOpacity(0.1);
      case 3:
        return theme.colorScheme.tertiary.withOpacity(0.1);
      default:
        return theme.colorScheme.surfaceVariant;
    }
  }

  Color _getTrendIconColor(int rank, ThemeData theme) {
    switch (rank) {
      case 1:
        return theme.colorScheme.primary;
      case 2:
        return theme.colorScheme.secondary;
      case 3:
        return theme.colorScheme.tertiary;
      default:
        return theme.colorScheme.onSurface.withOpacity(0.6);
    }
  }

  String _getTrendText(int postsCount) {
    if (postsCount > 10000) return 'Viral';
    if (postsCount > 1000) return 'Trending';
    if (postsCount > 100) return 'Rising';
    return 'New';
  }
}
