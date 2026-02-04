import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class PopularPeopleSidebar extends StatelessWidget {
  final List<Map<String, dynamic>> people;
  final ValueChanged<String>? onPersonTap;
  final VoidCallback? onShowAllTap;
  final Color? accentColor;

  const PopularPeopleSidebar({
    Key? key,
    required this.people,
    this.onPersonTap,
    this.onShowAllTap,
    this.accentColor,
  }) : super(key: key);

  // Заглушка для демонстрации, если не переданы реальные данные
  static List<Map<String, dynamic>> getDummyPopularPeople() {
    return [
      {
        'id': '1',
        'name': 'Александр Иванов',
        'username': 'alex_ivanov',
        'bio': 'Дизайнер интерфейсов',
        'avatarUrl': 'https://randomuser.me/api/portraits/men/1.jpg',
      },
      {
        'id': '2',
        'name': 'Мария Петрова',
        'username': 'maria_petrova',
        'bio': 'Frontend разработчик',
        'avatarUrl': 'https://randomuser.me/api/portraits/women/2.jpg',
      },
      {
        'id': '3',
        'name': 'Дмитрий Сидоров',
        'username': 'dmitry_sidorov',
        'bio': 'Mobile разработчик',
        'avatarUrl': 'https://randomuser.me/api/portraits/men/3.jpg',
      },
      {
        'id': '4',
        'name': 'Екатерина Смирнова',
        'username': 'ekaterina_smirnova',
        'bio': 'Product менеджер',
        'avatarUrl': 'https://randomuser.me/api/portraits/women/4.jpg',
      },
      {
        'id': '5',
        'name': 'Иван Кузнецов',
        'username': 'ivan_kuznetsov',
        'bio': 'Backend разработчик',
        'avatarUrl': 'https://randomuser.me/api/portraits/men/5.jpg',
      },
      {
        'id': '6',
        'name': 'Ольга Морозова',
        'username': 'olga_morozova',
        'bio': 'UX/UI дизайнер',
        'avatarUrl': 'https://randomuser.me/api/portraits/women/6.jpg',
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Используем переданные данные или заглушку
    final displayPeople = people.isNotEmpty ? people : getDummyPopularPeople();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resolvedAccentColor = accentColor ?? CupertinoColors.systemBlue;
    final cardColor = isDark
        ? CupertinoColors.systemGrey6.darkColor
        : CupertinoColors.systemBackground;

    return Container(
      width: 320,
      margin: const EdgeInsets.only(left: 16, top: 12, bottom: 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: CupertinoColors.systemGrey.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 8),
              spreadRadius: -2,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Заголовок
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isDark
                        ? CupertinoColors.separator.darkColor
                        : CupertinoColors.separator.withOpacity(0.2),
                    width: 0.5,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: resolvedAccentColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      CupertinoIcons.person_2_fill,
                      size: 18,
                      color: resolvedAccentColor,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Популярные люди',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? CupertinoColors.label.darkColor
                                : CupertinoColors.label,
                            letterSpacing: -0.41,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'На кого стоит подписаться',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? CupertinoColors.secondaryLabel.darkColor
                                : CupertinoColors.secondaryLabel,
                            letterSpacing: -0.08,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minSize: 0,
                    onPressed: onShowAllTap,
                    child: Text(
                      'Все',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: resolvedAccentColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Список людей
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: displayPeople
                    .take(5)
                    .map(
                      (person) => _buildPersonItem(
                        context,
                        person: person,
                        accentColor: resolvedAccentColor,
                        cardColor: cardColor,
                        isDark: isDark,
                      ),
                    )
                    .toList(),
              ),
            ),

            // Кнопка показать больше
            if (displayPeople.length > 5)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: isDark
                          ? CupertinoColors.separator.darkColor
                          : CupertinoColors.separator.withOpacity(0.15),
                      width: 0.5,
                    ),
                  ),
                ),
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minSize: 0,
                  onPressed: onShowAllTap,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Показать ещё ${displayPeople.length - 5}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: resolvedAccentColor,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        CupertinoIcons.chevron_down,
                        size: 14,
                        color: resolvedAccentColor,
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

  Widget _buildPersonItem(
    BuildContext context, {
    required Map<String, dynamic> person,
    required Color accentColor,
    required Color cardColor,
    required bool isDark,
  }) {
    // Получаем индекс для ранжирования
    final displayPeople = people.isNotEmpty ? people : getDummyPopularPeople();
    final rank = displayPeople.indexOf(person) + 1;

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      minSize: 0,
      pressedOpacity: 0.7,
      borderRadius: BorderRadius.circular(12),
      onPressed: () => onPersonTap?.call(person['id'] ?? ''),
      child: Row(
        children: [
          // Аватар
          Stack(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  gradient: _getRankGradient(rank, accentColor),
                  boxShadow: [
                    if (rank <= 3)
                      BoxShadow(
                        color: _getRankColor(
                          rank,
                          accentColor,
                        ).withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(25),
                  child: person['avatarUrl'] != null
                      ? Image.network(
                          person['avatarUrl']!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                            CupertinoIcons.person_fill,
                            size: 24,
                            color: CupertinoColors.white,
                          ),
                        )
                      : Icon(
                          CupertinoIcons.person_fill,
                          size: 24,
                          color: CupertinoColors.white,
                        ),
                ),
              ),
              if (rank <= 3)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: _getRankColor(rank, accentColor),
                      shape: BoxShape.circle,
                      border: Border.all(color: cardColor, width: 2),
                    ),
                    child: Icon(
                      _getRankIcon(rank),
                      size: 10,
                      color: CupertinoColors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),

          // Информация о человеке
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  person['name'] ?? 'Пользователь',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? CupertinoColors.label.darkColor
                        : CupertinoColors.label,
                    letterSpacing: -0.32,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '@${person['username'] ?? 'username'}',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? CupertinoColors.secondaryLabel.darkColor
                        : CupertinoColors.secondaryLabel,
                  ),
                ),
                const SizedBox(height: 4),
                if (person['bio'] != null && person['bio'].isNotEmpty)
                  Text(
                    person['bio'],
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? CupertinoColors.secondaryLabel.darkColor
                          : CupertinoColors.secondaryLabel,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),

          // Кнопка подписки
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minSize: 0,
            borderRadius: BorderRadius.circular(20),
            color: isDark
                ? CupertinoColors.systemGrey5.darkColor
                : CupertinoColors.systemGrey5,
            onPressed: () {
              // Логика подписки на пользователя
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Вы подписались на ${person['name'] ?? 'пользователя'}',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            child: Text(
              'Подписаться',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? CupertinoColors.label.darkColor
                    : CupertinoColors.label,
              ),
            ),
          ),
        ],
      ),
    );
  }

  LinearGradient _getRankGradient(int rank, Color baseColor) {
    switch (rank) {
      case 1:
        return LinearGradient(
          colors: [CupertinoColors.systemOrange, CupertinoColors.systemYellow],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 2:
        return LinearGradient(
          colors: [CupertinoColors.systemGrey, CupertinoColors.systemGrey4],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 3:
        return LinearGradient(
          colors: [
            CupertinoColors.systemBrown,
            Color(0xFFCD7F32), // Бронзовый
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      default:
        return LinearGradient(
          colors: [baseColor.withOpacity(0.8), baseColor.withOpacity(0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  Color _getRankColor(int rank, Color baseColor) {
    switch (rank) {
      case 1:
        return CupertinoColors.systemOrange;
      case 2:
        return CupertinoColors.systemGrey;
      case 3:
        return Color(0xFFCD7F32); // Бронзовый
      default:
        return baseColor;
    }
  }

  IconData _getRankIcon(int rank) {
    switch (rank) {
      case 1:
        return CupertinoIcons.person_crop_circle;
      case 2:
        return CupertinoIcons.star_fill;
      case 3:
        return CupertinoIcons.star_fill;
      default:
        return CupertinoIcons.person_fill;
    }
  }
}
