import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class ProfilePage extends StatefulWidget {
  final String userName;
  final String userEmail;
  final String? userAvatarUrl;
  final VoidCallback onLogout;

  const ProfilePage({
    super.key,
    required this.userName,
    required this.userEmail,
    this.userAvatarUrl,
    required this.onLogout,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // Apple System Colors
  static const Color _systemBlue = CupertinoColors.systemBlue;
  static const Color _systemGreen = CupertinoColors.systemGreen;
  static const Color _systemRed = CupertinoColors.systemRed;
  static const Color _systemOrange = CupertinoColors.systemOrange;
  static const Color _systemPurple = CupertinoColors.systemPurple;
  static const Color _systemPink = CupertinoColors.systemPink;
  static const Color _systemYellow = CupertinoColors.systemYellow;
  static const Color _systemTeal = CupertinoColors.systemTeal;
  static const Color _systemIndigo = CupertinoColors.systemIndigo;

  // Настройки
  bool _notifications = true;
  bool _privateProfile = false;
  bool _twoFactorAuth = true;
  String _language = 'Русский';
  String _theme = 'Авто';

  // Данные пользователя
  final Map<String, dynamic> _userStats = {
    'projects': 24,
    'likes': 5280,
    'followers': 824,
    'streak': 42,
  };

  // Недавние активности
  final List<Map<String, dynamic>> _recentActivities = [
    {
      'type': 'project',
      'title': 'Добавил проект "Neo Finance"',
      'time': '2 часа назад',
      'icon': CupertinoIcons.plus_square,
      'color': CupertinoColors.systemGreen,
    },
    {
      'type': 'like',
      'title': 'Лайкнул "Space Runner Pro"',
      'time': '5 часов назад',
      'icon': CupertinoIcons.heart,
      'color': CupertinoColors.systemPink,
    },
    {
      'type': 'comment',
      'title': 'Прокомментировал дизайн',
      'time': 'Вчера',
      'icon': CupertinoIcons.chat_bubble,
      'color': CupertinoColors.systemOrange,
    },
    {
      'type': 'follow',
      'title': 'Подписался на AKORTMEDIA',
      'time': '2 дня назад',
      'icon': CupertinoIcons.person_add_solid,
      'color': CupertinoColors.systemBlue,
    },
  ];

  // Детали профиля
  final List<Map<String, dynamic>> _profileDetails = [
    {
      'title': 'Должность',
      'value': 'Lead UI/UX Designer',
      'icon': CupertinoIcons.briefcase,
    },
    {
      'title': 'Компания',
      'value': 'AKORTMEDIA',
      'icon': CupertinoIcons.building_2_fill,
    },
    {
      'title': 'Локация',
      'value': 'Москва, Россия',
      'icon': CupertinoIcons.location_solid,
    },
    {
      'title': 'В команде с',
      'value': 'Март 2023',
      'icon': CupertinoIcons.calendar,
    },
  ];

  void _editProfile() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Редактировать профиль'),
        message: const Text('Выберите действие'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _changeProfilePhoto();
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.photo, size: 20),
                SizedBox(width: 8),
                Text('Изменить фото'),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _editName();
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.person_alt, size: 20),
                SizedBox(width: 8),
                Text('Изменить имя'),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _editBio();
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.text_alignleft, size: 20),
                SizedBox(width: 8),
                Text('Изменить био'),
              ],
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
      ),
    );
  }

  void _changeProfilePhoto() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Изменить фото'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              // Реализация выбора из галереи
            },
            child: const Text('Выбрать фото'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              // Реализация съемки фото
            },
            child: const Text('Сделать фото'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
      ),
    );
  }

  void _editName() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Изменить имя'),
        content: Column(
          children: [
            const SizedBox(height: 16),
            CupertinoTextField(
              placeholder: 'Введите новое имя',
              autofocus: true,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: CupertinoColors.tertiarySystemBackground,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            onPressed: () {
              Navigator.pop(context);
              _showSuccess('Имя успешно изменено');
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _editBio() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Изменить био'),
        content: Column(
          children: [
            const SizedBox(height: 16),
            CupertinoTextField(
              placeholder: 'Расскажите о себе',
              autofocus: true,
              maxLines: 4,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: CupertinoColors.tertiarySystemBackground,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            onPressed: () {
              Navigator.pop(context);
              _showSuccess('Био успешно обновлено');
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _showSuccess(String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Icon(
          CupertinoIcons.checkmark_alt_circle_fill,
          color: CupertinoColors.systemGreen,
          size: 48,
        ),
        content: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
            ),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showLogoutConfirmation() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Выйти из аккаунта'),
        message: const Text('Вы уверены, что хотите выйти?'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              widget.onLogout();
            },
            isDestructiveAction: true,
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

  Widget _buildProfileHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: CupertinoTheme.of(context).scaffoldBackgroundColor,
        border: const Border(
          bottom: BorderSide(
            color: CupertinoColors.separator,
            width: 0.5,
          ),
        ),
      ),
      child: Column(
        children: [
          // Аватар
          Stack(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [_systemBlue, _systemPurple],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Text(
                    widget.userName.isNotEmpty ? widget.userName[0].toUpperCase() : 'A',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _editProfile,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: CupertinoColors.systemBackground,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: CupertinoColors.systemBackground,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      CupertinoIcons.camera_fill,
                      size: 16,
                      color: CupertinoColors.systemBlue,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Имя и email
          Text(
            widget.userName,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: CupertinoTheme.of(context).textTheme.textStyle.color,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                CupertinoIcons.mail,
                size: 14,
                color: CupertinoColors.secondaryLabel,
              ),
              const SizedBox(width: 6),
              Text(
                widget.userEmail,
                style: const TextStyle(
                  fontSize: 14,
                  color: CupertinoColors.secondaryLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: CupertinoColors.systemBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'UI/UX Designer • Flutter Developer',
              style: TextStyle(
                fontSize: 12,
                color: CupertinoColors.systemBlue,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required String value,
    required String label,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Icon(
              icon,
              size: 20,
              color: CupertinoColors.systemBlue,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: CupertinoTheme.of(context).textTheme.textStyle.color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: CupertinoColors.secondaryLabel,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem(Map<String, dynamic> detail) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: CupertinoTheme.of(context).scaffoldBackgroundColor,
        border: const Border(
          bottom: BorderSide(
            color: CupertinoColors.separator,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            detail['icon'],
            size: 20,
            color: CupertinoColors.secondaryLabel,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  detail['title'],
                  style: const TextStyle(
                    fontSize: 13,
                    color: CupertinoColors.secondaryLabel,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail['value'],
                  style: TextStyle(
                    fontSize: 16,
                    color: CupertinoTheme.of(context).textTheme.textStyle.color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: CupertinoTheme.of(context).scaffoldBackgroundColor,
        border: const Border(
          bottom: BorderSide(
            color: CupertinoColors.separator,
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
              color: (activity['color'] as Color).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                activity['icon'],
                size: 18,
                color: activity['color'],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity['title'],
                  style: TextStyle(
                    fontSize: 15,
                    color: CupertinoTheme.of(context).textTheme.textStyle.color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  activity['time'],
                  style: const TextStyle(
                    fontSize: 13,
                    color: CupertinoColors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            CupertinoIcons.chevron_right,
            size: 18,
            color: CupertinoColors.tertiaryLabel,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    required VoidCallback onTap,
    bool showChevron = true,
  }) {
    return CupertinoButton(
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      pressedOpacity: 0.7,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: CupertinoColors.systemBlue.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                icon,
                size: 18,
                color: CupertinoColors.systemBlue,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    color: CupertinoTheme.of(context).textTheme.textStyle.color,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: CupertinoColors.secondaryLabel,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing,
          if (showChevron && trailing == null)
            const Icon(
              CupertinoIcons.chevron_right,
              size: 18,
              color: CupertinoColors.tertiaryLabel,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Профиль'),
        border: null,
      ),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Профиль пользователя
            SliverToBoxAdapter(
              child: _buildProfileHeader(context),
            ),

            // Статистика
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.only(top: 16),
                decoration: BoxDecoration(
                  color: CupertinoTheme.of(context).scaffoldBackgroundColor,
                  border: const Border(
                    top: BorderSide(color: CupertinoColors.separator, width: 0.5),
                    bottom: BorderSide(color: CupertinoColors.separator, width: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    _buildStatItem(
                      value: _userStats['projects'].toString(),
                      label: 'Проекты',
                      icon: CupertinoIcons.rocket_fill,
                    ),
                    Container(
                      width: 0.5,
                      height: 40,
                      color: CupertinoColors.separator,
                    ),
                    _buildStatItem(
                      value: '${(_userStats['likes'] / 1000).toStringAsFixed(1)}K',
                      label: 'Лайки',
                      icon: CupertinoIcons.heart_fill,
                    ),
                    Container(
                      width: 0.5,
                      height: 40,
                      color: CupertinoColors.separator,
                    ),
                    _buildStatItem(
                      value: _userStats['followers'].toString(),
                      label: 'Подписчики',
                      icon: CupertinoIcons.person_2_fill,
                    ),
                  ],
                ),
              ),
            ),

            // Информация о профиле
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.only(top: 16),
                decoration: BoxDecoration(
                  color: CupertinoTheme.of(context).scaffoldBackgroundColor,
                  border: const Border(
                    top: BorderSide(color: CupertinoColors.separator, width: 0.5),
                    bottom: BorderSide(color: CupertinoColors.separator, width: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text(
                        'Информация',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: CupertinoColors.secondaryLabel,
                        ),
                      ),
                    ),
                    ..._profileDetails.map(_buildDetailItem).toList(),
                  ],
                ),
              ),
            ),

            // Активность
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.only(top: 16),
                decoration: BoxDecoration(
                  color: CupertinoTheme.of(context).scaffoldBackgroundColor,
                  border: const Border(
                    top: BorderSide(color: CupertinoColors.separator, width: 0.5),
                    bottom: BorderSide(color: CupertinoColors.separator, width: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Недавняя активность',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: CupertinoColors.secondaryLabel,
                            ),
                          ),
                          CupertinoButton(
                            onPressed: () {},
                            padding: EdgeInsets.zero,
                            minSize: 0,
                            child: Text(
                              'Все',
                              style: TextStyle(
                                fontSize: 13,
                                color: CupertinoColors.systemBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ..._recentActivities.map(_buildActivityItem).toList(),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: Text(
                          'Показать ещё',
                          style: TextStyle(
                            fontSize: 15,
                            color: CupertinoColors.systemBlue,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Настройки
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.only(top: 16),
                decoration: BoxDecoration(
                  color: CupertinoTheme.of(context).scaffoldBackgroundColor,
                  border: const Border(
                    top: BorderSide(color: CupertinoColors.separator, width: 0.5),
                    bottom: BorderSide(color: CupertinoColors.separator, width: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text(
                        'Настройки',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: CupertinoColors.secondaryLabel,
                        ),
                      ),
                    ),
                    _buildSettingsItem(
                      icon: CupertinoIcons.bell_fill,
                      title: 'Уведомления',
                      subtitle: _notifications ? 'Включены' : 'Выключены',
                      trailing: CupertinoSwitch(
                        value: _notifications,
                        onChanged: (value) => setState(() => _notifications = value),
                        activeColor: CupertinoColors.systemBlue,
                      ),
                      onTap: () {},
                      showChevron: false,
                    ),
                    _buildSettingsItem(
                      icon: CupertinoIcons.globe,
                      title: 'Язык',
                      subtitle: _language,
                      onTap: () {
                        showCupertinoModalPopup(
                          context: context,
                          builder: (context) => CupertinoActionSheet(
                            title: const Text('Выберите язык'),
                            actions: [
                              CupertinoActionSheetAction(
                                onPressed: () {
                                  setState(() => _language = 'Русский');
                                  Navigator.pop(context);
                                },
                                child: const Text('Русский'),
                              ),
                              CupertinoActionSheetAction(
                                onPressed: () {
                                  setState(() => _language = 'English');
                                  Navigator.pop(context);
                                },
                                child: const Text('English'),
                              ),
                            ],
                            cancelButton: CupertinoActionSheetAction(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Отмена'),
                            ),
                          ),
                        );
                      },
                    ),
                    _buildSettingsItem(
                      icon: CupertinoIcons.paintbrush_fill,
                      title: 'Тема',
                      subtitle: _theme,
                      onTap: () {
                        showCupertinoModalPopup(
                          context: context,
                          builder: (context) => CupertinoActionSheet(
                            title: const Text('Выберите тему'),
                            actions: [
                              CupertinoActionSheetAction(
                                onPressed: () {
                                  setState(() => _theme = 'Авто');
                                  Navigator.pop(context);
                                },
                                child: const Text('Авто'),
                              ),
                              CupertinoActionSheetAction(
                                onPressed: () {
                                  setState(() => _theme = 'Светлая');
                                  Navigator.pop(context);
                                },
                                child: const Text('Светлая'),
                              ),
                              CupertinoActionSheetAction(
                                onPressed: () {
                                  setState(() => _theme = 'Тёмная');
                                  Navigator.pop(context);
                                },
                                child: const Text('Тёмная'),
                              ),
                            ],
                            cancelButton: CupertinoActionSheetAction(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Отмена'),
                            ),
                          ),
                        );
                      },
                    ),
                    _buildSettingsItem(
                      icon: CupertinoIcons.shield_fill,
                      title: 'Конфиденциальность',
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),

            // Безопасность
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.only(top: 16),
                decoration: BoxDecoration(
                  color: CupertinoTheme.of(context).scaffoldBackgroundColor,
                  border: const Border(
                    top: BorderSide(color: CupertinoColors.separator, width: 0.5),
                    bottom: BorderSide(color: CupertinoColors.separator, width: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text(
                        'Безопасность',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: CupertinoColors.secondaryLabel,
                        ),
                      ),
                    ),
                    _buildSettingsItem(
                      icon: CupertinoIcons.lock_fill,
                      title: 'Двухфакторная аутентификация',
                      subtitle: 'Рекомендуется',
                      trailing: CupertinoSwitch(
                        value: _twoFactorAuth,
                        onChanged: (value) => setState(() => _twoFactorAuth = value),
                        activeColor: CupertinoColors.systemBlue,
                      ),
                      onTap: () {},
                      showChevron: false,
                    ),
                    _buildSettingsItem(
                      icon: CupertinoIcons.eye_slash_fill,
                      title: 'Приватный профиль',
                      subtitle: _privateProfile ? 'Включено' : 'Выключено',
                      trailing: CupertinoSwitch(
                        value: _privateProfile,
                        onChanged: (value) => setState(() => _privateProfile = value),
                        activeColor: CupertinoColors.systemBlue,
                      ),
                      onTap: () {},
                      showChevron: false,
                    ),
                    _buildSettingsItem(
                      icon: CupertinoIcons.device_phone_portrait,
                      title: 'Активные сессии',
                      subtitle: '3 устройства',
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),

            // Выйти
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.only(top: 16, bottom: 32),
                decoration: BoxDecoration(
                  color: CupertinoTheme.of(context).scaffoldBackgroundColor,
                  border: const Border(
                    top: BorderSide(color: CupertinoColors.separator, width: 0.5),
                    bottom: BorderSide(color: CupertinoColors.separator, width: 0.5),
                  ),
                ),
                child: CupertinoButton(
                  onPressed: _showLogoutConfirmation,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  alignment: Alignment.center,
                  child: const Text(
                    'Выйти из аккаунта',
                    style: TextStyle(
                      fontSize: 16,
                      color: CupertinoColors.systemRed,
                    ),
                  ),
                ),
              ),
            ),

            // Версия приложения
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: Center(
                  child: Text(
                    'AKORTMEDIA • v1.0.0',
                    style: TextStyle(
                      fontSize: 13,
                      color: CupertinoColors.secondaryLabel,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}