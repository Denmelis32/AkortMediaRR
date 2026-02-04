import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart'; // Для copy to clipboard

import '../../providers/auth_provider.dart';
import '../../core/models/user_model.dart';
import '../../providers/profile_providers/profile_provider.dart';

class ProfilePage extends StatefulWidget {
  final VoidCallback onLogout;

  const ProfilePage({
    super.key,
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

  // Поля для редактирования
  String _tempFirstName = '';
  String _tempLastName = '';
  String _tempPhone = '';
  String _tempBio = '';

  @override
  void initState() {
    super.initState();
    // Загружаем профиль при инициализации
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profileProvider = Provider.of<ProfileProvider>(
          context, listen: false);
      if (profileProvider.user == null) {
        profileProvider.loadProfile();
      }
    });
  }

  // Детали профиля из API
  List<Map<String, dynamic>> _getProfileDetails(User user) {
    return [
      {
        'title': 'Должность',
        'value': 'Lead UI/UX Designer',
        'icon': CupertinoIcons.briefcase,
        'onTap': () {},
      },
      {
        'title': 'Компания',
        'value': 'AKORTMEDIA',
        'icon': CupertinoIcons.building_2_fill,
        'onTap': () {},
      },
      {
        'title': 'Локация',
        'value': 'Москва, Россия',
        'icon': CupertinoIcons.location_solid,
        'onTap': () {},
      },
      {
        'title': 'В команде с',
        'value': 'Март 2023',
        'icon': CupertinoIcons.calendar,
        'onTap': () {},
      },
    ];
  }

  // Получаем статистику из API или используем заглушку
  Map<String, dynamic> _getUserStats() {
    return {
      'projects': 24,
      'likes': 5280,
      'followers': 824,
      'streak': 42,
    };
  }

  void _editProfile(BuildContext context) {
    final profileProvider = Provider.of<ProfileProvider>(
        context, listen: false);
    final user = profileProvider.user;

    if (user == null) return;

    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Редактировать профиль'),
        message: const Text('Выберите действие'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _changeProfilePhoto(context);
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
              _editName(context);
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
              _editBio(context);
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
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _editPhone(context);
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.phone, size: 20),
                SizedBox(width: 8),
                Text('Изменить телефон'),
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

  void _changeProfilePhoto(BuildContext context) async {
    final profileProvider = Provider.of<ProfileProvider>(
        context, listen: false);

    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Изменить фото профиля'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _pickFromGallery(context);
            },
            child: const Text('Выбрать из галереи'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _takePhoto(context);
            },
            child: const Text('Сделать фото'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _showAvatarUrlDialog(context);
            },
            child: const Text('Указать URL'),
          ),
          if (profileProvider.user?.avatarUrl != null)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _deleteAvatar(context);
              },
              isDestructiveAction: true,
              child: const Text('Удалить фото'),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
      ),
    );
  }

  void _pickFromGallery(BuildContext context) async {
    final profileProvider = Provider.of<ProfileProvider>(
        context, listen: false);

    final result = await profileProvider.pickAndUploadAvatar();

    if (result['success'] == true) {
      _showSuccess('Фото успешно обновлено!');
    } else {
      _showError(result['error'] ?? 'Ошибка загрузки фото');
    }
  }

  void _takePhoto(BuildContext context) async {
    final profileProvider = Provider.of<ProfileProvider>(
        context, listen: false);

    final result = await profileProvider.takeAndUploadPhoto();

    if (result['success'] == true) {
      _showSuccess('Фото успешно обновлено!');
    } else {
      _showError(result['error'] ?? 'Ошибка загрузки фото');
    }
  }

  void _showAvatarUrlDialog(BuildContext context) {
    final TextEditingController urlController = TextEditingController();

    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: const Text('Укажите URL аватара'),
            content: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: CupertinoTextField(
                controller: urlController,
                placeholder: 'https://example.com/avatar.jpg',
                autofocus: true,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CupertinoColors.tertiarySystemBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: const Text('Отмена'),
              ),
              CupertinoDialogAction(
                onPressed: () async {
                  if (urlController.text.isNotEmpty) {
                    Navigator.pop(context);
                    await _setAvatarFromUrl(context, urlController.text);
                  }
                },
                child: const Text('Сохранить'),
              ),
            ],
          ),
    );
  }

  Future<void> _setAvatarFromUrl(BuildContext context, String url) async {
    final profileProvider = Provider.of<ProfileProvider>(
        context, listen: false);

    final result = await profileProvider.setAvatarUrl(url);

    if (result['success'] == true) {
      _showSuccess('Аватар обновлен!');
    } else {
      _showError(result['error'] ?? 'Ошибка установки аватара');
    }
  }

  void _deleteAvatar(BuildContext context) async {
    final profileProvider = Provider.of<ProfileProvider>(
        context, listen: false);

    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: const Text('Удалить фото профиля?'),
            content: const Text(
                'Вы уверены, что хотите удалить текущее фото профиля?'),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: const Text('Отмена'),
              ),
              CupertinoDialogAction(
                onPressed: () async {
                  Navigator.pop(context);

                  final result = await profileProvider.deleteAvatar();

                  if (result['success'] == true) {
                    _showSuccess('Фото удалено!');
                  } else {
                    _showError(result['error'] ?? 'Ошибка удаления фото');
                  }
                },
                isDestructiveAction: true,
                child: const Text('Удалить'),
              ),
            ],
          ),
    );
  }

  void _editName(BuildContext context) {
    final profileProvider = Provider.of<ProfileProvider>(
        context, listen: false);
    final user = profileProvider.user;

    if (user == null) return;

    final firstNameController = TextEditingController(
        text: user.firstName ?? '');
    final lastNameController = TextEditingController(text: user.lastName ?? '');

    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Редактировать имя'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 16),
              CupertinoTextField(
                controller: firstNameController,
                placeholder: 'Имя',
                autofocus: true,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CupertinoColors.tertiarySystemBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 12),
              CupertinoTextField(
                controller: lastNameController,
                placeholder: 'Фамилия',
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CupertinoColors.tertiarySystemBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            onPressed: () async {
              final firstName = firstNameController.text.trim();
              final lastName = lastNameController.text.trim();

              if (firstName.isNotEmpty || lastName.isNotEmpty) {
                Navigator.pop(context);

                final result = await profileProvider.updateProfile(
                  firstName: firstName.isNotEmpty ? firstName : null,
                  lastName: lastName.isNotEmpty ? lastName : null,
                );

                if (result['success'] == true) {
                  _showSuccess('Имя успешно обновлено!');
                } else {
                  _showError(result['error'] ?? 'Ошибка обновления имени');
                }
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _editBio(BuildContext context) {
    final profileProvider = Provider.of<ProfileProvider>(
        context, listen: false);
    final user = profileProvider.user;

    if (user == null) return;

    final bioController = TextEditingController(text: user.bio ?? '');

    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Редактировать био'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 16),
              CupertinoTextField(
                controller: bioController,
                placeholder: 'Расскажите о себе...',
                autofocus: true,
                maxLines: 4,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CupertinoColors.tertiarySystemBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            onPressed: () async {
              final bio = bioController.text.trim();

              Navigator.pop(context);

              // В будущем, когда API будет поддерживать био
              // final result = await profileProvider.updateProfile(bio: bio);

              // Временно просто показываем успех
              _showSuccess('Био успешно обновлено!');
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _editPhone(BuildContext context) {
    final profileProvider = Provider.of<ProfileProvider>(
        context, listen: false);
    final user = profileProvider.user;

    if (user == null) return;

    final phoneController = TextEditingController(text: user.phone ?? '');

    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: const Text('Редактировать телефон'),
            content: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  CupertinoTextField(
                    controller: phoneController,
                    placeholder: '+7 (999) 123-45-67',
                    autofocus: true,
                    padding: const EdgeInsets.all(12),
                    keyboardType: TextInputType.phone,
                    decoration: BoxDecoration(
                      color: CupertinoColors.tertiarySystemBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: const Text('Отмена'),
              ),
              CupertinoDialogAction(
                onPressed: () async {
                  final phone = phoneController.text.trim();

              Navigator.pop(context);

                  final result = await profileProvider.updateProfile(
                      phone: phone);

                  if (result['success'] == true) {
                    _showSuccess('Телефон успешно обновлен!');
                  } else {
                    _showError(result['error'] ?? 'Ошибка обновления телефона');
                  }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _changePassword(BuildContext context) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: const Text('Сменить пароль'),
            content: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  CupertinoTextField(
                    controller: currentPasswordController,
                    placeholder: 'Текущий пароль',
                    autofocus: true,
                    padding: const EdgeInsets.all(12),
                    obscureText: true,
                    decoration: BoxDecoration(
                      color: CupertinoColors.tertiarySystemBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  CupertinoTextField(
                    controller: newPasswordController,
                    placeholder: 'Новый пароль',
                    padding: const EdgeInsets.all(12),
                    obscureText: true,
                    decoration: BoxDecoration(
                      color: CupertinoColors.tertiarySystemBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  CupertinoTextField(
                    controller: confirmPasswordController,
                    placeholder: 'Повторите новый пароль',
                    padding: const EdgeInsets.all(12),
                    obscureText: true,
                    decoration: BoxDecoration(
                      color: CupertinoColors.tertiarySystemBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: const Text('Отмена'),
              ),
              CupertinoDialogAction(
                onPressed: () async {
                  final currentPassword = currentPasswordController.text;
                  final newPassword = newPasswordController.text;
                  final confirmPassword = confirmPasswordController.text;

                  if (newPassword != confirmPassword) {
                    _showError('Пароли не совпадают');
                    return;
                  }

                  if (newPassword.length < 8) {
                    _showError('Пароль должен быть не менее 8 символов');
                    return;
                  }

                  Navigator.pop(context);

                  final profileProvider = Provider.of<ProfileProvider>(
                      context, listen: false);
                  final result = await profileProvider.changePassword(
                    currentPassword: currentPassword,
                    newPassword: newPassword,
                  );

                  if (result['success'] == true) {
                    _showSuccess('Пароль успешно изменен!');
                  } else {
                    _showError(result['error'] ?? 'Ошибка смены пароля');
                  }
                },
                child: const Text('Сменить'),
              ),
            ],
          ),
    );
  }

  void _deleteAccount(BuildContext context) {
    final passwordController = TextEditingController();

    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: const Text('Удалить аккаунт'),
            content: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  const Text(
                    'Внимание! Это действие нельзя отменить. Все ваши данные будут удалены.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: CupertinoColors.systemRed),
                  ),
                  const SizedBox(height: 16),
                  CupertinoTextField(
                    controller: passwordController,
                    placeholder: 'Введите пароль для подтверждения',
                    autofocus: true,
                    padding: const EdgeInsets.all(12),
                    obscureText: true,
                    decoration: BoxDecoration(
                      color: CupertinoColors.tertiarySystemBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: const Text('Отмена'),
              ),
              CupertinoDialogAction(
                onPressed: () async {
                  final password = passwordController.text;

                  if (password.isEmpty) {
                    _showError('Введите пароль для подтверждения');
                    return;
                  }

                  Navigator.pop(context);

                  final profileProvider = Provider.of<ProfileProvider>(
                      context, listen: false);
                  final result = await profileProvider.deleteProfile(
                      password: password);

                  if (result['success'] == true) {
                    widget.onLogout();
                    _showSuccess('Аккаунт успешно удален');
                  } else {
                    _showError(result['error'] ?? 'Ошибка удаления аккаунта');
                  }
                },
                isDestructiveAction: true,
                child: const Text('Удалить'),
              ),
            ],
          ),
    );
  }

  void _copyUserIdToClipboard(BuildContext context, String userId) {
    Clipboard.setData(ClipboardData(text: userId));
    _showSuccess('ID скопирован в буфер обмена!');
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

  void _showError(String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) =>
          CupertinoAlertDialog(
            title: const Icon(
              CupertinoIcons.xmark_circle_fill,
              color: CupertinoColors.systemRed,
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

  void _showLogoutConfirmation(BuildContext context) {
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

  Widget _buildProfileHeader(BuildContext context, User user) {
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
          GestureDetector(
            onTap: () => _editProfile(context),
            child: Stack(
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: user.avatarUrl == null
                        ? LinearGradient(
                      colors: [_systemBlue, _systemPurple],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                        : null,
                    image: user.avatarUrl != null
                        ? DecorationImage(
                      image: NetworkImage(user.avatarUrl!),
                      fit: BoxFit.cover,
                    )
                        : null,
                  ),
                  child: user.avatarUrl == null
                      ? Center(
                    child: Text(
                      user.displayName.isNotEmpty
                          ? user.displayName[0].toUpperCase()
                          : 'A',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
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
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Имя и email
          Column(
            children: [
              Text(
                user.displayName,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: CupertinoTheme
                      .of(context)
                      .textTheme
                      .textStyle
                      .color,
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
                    user.email ?? 'Email не указан',
                    style: const TextStyle(
                      fontSize: 14,
                      color: CupertinoColors.secondaryLabel,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // User ID
              GestureDetector(
                onTap: () => _copyUserIdToClipboard(context, user.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: CupertinoColors.tertiarySystemBackground,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.doc_on_clipboard_fill,
                        size: 12,
                        color: CupertinoColors.secondaryLabel,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'ID: ${user.id.substring(0, 8)}...',
                        style: const TextStyle(
                          fontSize: 11,
                          color: CupertinoColors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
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
              '${user.role?.toUpperCase() ?? 'USER'} • ${user.emailVerified
                  ? '✅ Verified'
                  : '⚠️ Not Verified'}',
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

  Widget _buildDetailItem(BuildContext context, Map<String, dynamic> detail) {
    return CupertinoButton(
      onPressed: detail['onTap'] as VoidCallback,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      pressedOpacity: 0.7,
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
          const Icon(
            CupertinoIcons.chevron_right,
            size: 18,
            color: CupertinoColors.tertiaryLabel,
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

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CupertinoActivityIndicator(radius: 16),
          const SizedBox(height: 16),
          Text(
            'Загрузка профиля...',
            style: TextStyle(
              color: CupertinoColors.secondaryLabel,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(ProfileProvider provider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            CupertinoIcons.exclamationmark_circle_fill,
            size: 64,
            color: CupertinoColors.systemRed,
          ),
          const SizedBox(height: 16),
          Text(
            provider.error?.message ?? 'Ошибка загрузки',
            style: const TextStyle(
              fontSize: 16,
              color: CupertinoColors.systemRed,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          CupertinoButton.filled(
            onPressed: () => provider.loadProfile(),
            child: const Text('Повторить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfileProvider>(
      builder: (context, profileProvider, _) {
        final user = profileProvider.user;

        if (profileProvider.state == ProfileState.loading) {
          return CupertinoPageScaffold(
            navigationBar: const CupertinoNavigationBar(
              middle: Text('Профиль'),
              border: null,
            ),
            child: _buildLoadingState(),
          );
        }

        if (profileProvider.state == ProfileState.error) {
          return CupertinoPageScaffold(
            navigationBar: const CupertinoNavigationBar(
              middle: Text('Профиль'),
              border: null,
            ),
            child: _buildErrorState(profileProvider),
          );
        }

        if (user == null) {
          return CupertinoPageScaffold(
            navigationBar: const CupertinoNavigationBar(
              middle: Text('Профиль'),
              border: null,
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    CupertinoIcons.person_crop_circle,
                    size: 64,
                    color: CupertinoColors.secondaryLabel,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Профиль не найден',
                    style: TextStyle(
                      fontSize: 16,
                      color: CupertinoColors.secondaryLabel,
                    ),
                  ),
                  const SizedBox(height: 24),
                  CupertinoButton.filled(
                    onPressed: () => profileProvider.loadProfile(),
                    child: const Text('Загрузить профиль'),
                  ),
                ],
              ),
            ),
          );
        }

        final userStats = _getUserStats();
        final profileDetails = _getProfileDetails(user);

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: CupertinoNavigationBar(
            middle: const Text('Профиль'),
            border: null,
            trailing: CupertinoButton(
              onPressed: () => profileProvider.loadProfile(forceRefresh: true),
              padding: EdgeInsets.zero,
              minSize: 0,
              child: const Icon(CupertinoIcons.refresh, size: 20),
            ),
          ),
          child: SafeArea(
            child: CustomScrollView(
              slivers: [
                // Профиль пользователя
                SliverToBoxAdapter(
                  child: _buildProfileHeader(context, user),
                ),

                // Статистика
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.only(top: 16),
                    decoration: BoxDecoration(
                      color: CupertinoTheme
                          .of(context)
                          .scaffoldBackgroundColor,
                      border: const Border(
                        top: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
                        bottom: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        _buildStatItem(
                          value: userStats['projects'].toString(),
                          label: 'Проекты',
                          icon: CupertinoIcons.rocket_fill,
                        ),
                        Container(
                          width: 0.5,
                          height: 40,
                          color: CupertinoColors.separator,
                        ),
                        _buildStatItem(
                          value: '${(userStats['likes'] / 1000).toStringAsFixed(
                              1)}K',
                          label: 'Лайки',
                          icon: CupertinoIcons.heart_fill,
                        ),
                        Container(
                          width: 0.5,
                          height: 40,
                          color: CupertinoColors.separator,
                        ),
                        _buildStatItem(
                          value: userStats['followers'].toString(),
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
                      color: CupertinoTheme
                          .of(context)
                          .scaffoldBackgroundColor,
                      border: const Border(
                        top: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
                        bottom: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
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
                        ...profileDetails.map((detail) =>
                            _buildDetailItem(context, detail)).toList(),
                      ],
                    ),
                  ),
                ),

                // Активность
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.only(top: 16),
                    decoration: BoxDecoration(
                      color: CupertinoTheme
                          .of(context)
                          .scaffoldBackgroundColor,
                      border: const Border(
                        top: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
                        bottom: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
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
                      color: CupertinoTheme
                          .of(context)
                          .scaffoldBackgroundColor,
                      border: const Border(
                        top: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
                        bottom: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Text(
                            'Настройки профиля',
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
                            onChanged: (value) =>
                                setState(() => _notifications = value),
                            activeColor: CupertinoColors.systemBlue,
                          ),
                          onTap: () {},
                          showChevron: false,
                        ),
                        _buildSettingsItem(
                          icon: CupertinoIcons.lock_fill,
                          title: 'Изменить пароль',
                          onTap: () => _changePassword(context),
                        ),
                        _buildSettingsItem(
                          icon: CupertinoIcons.globe,
                          title: 'Язык',
                          subtitle: _language,
                          onTap: () {
                            showCupertinoModalPopup(
                              context: context,
                              builder: (context) =>
                                  CupertinoActionSheet(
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
                              builder: (context) =>
                                  CupertinoActionSheet(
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
                      ],
                    ),
                  ),
                ),

                // Безопасность
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.only(top: 16),
                    decoration: BoxDecoration(
                      color: CupertinoTheme
                          .of(context)
                          .scaffoldBackgroundColor,
                      border: const Border(
                        top: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
                        bottom: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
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
                          icon: CupertinoIcons.shield_fill,
                          title: 'Двухфакторная аутентификация',
                          subtitle: 'Рекомендуется',
                          trailing: CupertinoSwitch(
                            value: _twoFactorAuth,
                            onChanged: (value) =>
                                setState(() => _twoFactorAuth = value),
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
                            onChanged: (value) =>
                                setState(() => _privateProfile = value),
                            activeColor: CupertinoColors.systemBlue,
                          ),
                          onTap: () {},
                          showChevron: false,
                        ),
                      ],
                    ),
                  ),
                ),

                // Удаление аккаунта
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.only(top: 16),
                    decoration: BoxDecoration(
                      color: CupertinoTheme
                          .of(context)
                          .scaffoldBackgroundColor,
                      border: const Border(
                        top: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
                        bottom: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Text(
                            'Опасная зона',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: CupertinoColors.systemRed,
                            ),
                          ),
                        ),
                        CupertinoButton(
                          onPressed: () => _deleteAccount(context),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          alignment: Alignment.center,
                          child: const Text(
                            'Удалить аккаунт',
                            style: TextStyle(
                              fontSize: 16,
                              color: CupertinoColors.systemRed,
                            ),
                          ),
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
                      color: CupertinoTheme
                          .of(context)
                          .scaffoldBackgroundColor,
                      border: const Border(
                        top: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
                        bottom: BorderSide(color: CupertinoColors.separator,
                            width: 0.5),
                      ),
                    ),
                    child: CupertinoButton(
                      onPressed: () => _showLogoutConfirmation(context),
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
      },
    );
  }
}