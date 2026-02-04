// lib/pages/chat_page/chat_pages/new_chat_screen.dart - ОБНОВЛЕННАЯ ВЕРСИЯ С ИСПРАВЛЕННОЙ ЗАГРУЗКОЙ ПО URL И ПРАВИЛЬНОЙ ОЧЕРЕДНОСТЬЮ
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../../../core/models/chat_models/chat.dart';
import '../../../core/models/user_model.dart';
import '../../../providers/chat_providers/chat_provider.dart';
import '../../../providers/auth_provider.dart';

class NewChatScreen extends StatefulWidget {
  final Function()? onChatCreated;
  final String? initialChatType;
  final User? selectedUser;
  final Chat? chatToEdit;

  const NewChatScreen({
    super.key,
    this.onChatCreated,
    this.initialChatType,
    this.selectedUser,
    this.chatToEdit,
  });

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  // КОНТРОЛЛЕРЫ
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _searchController = TextEditingController();
  final _tagController = TextEditingController();
  final _avatarUrlController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _searchFocusNode = FocusNode();
  final FocusNode _descriptionFocusNode = FocusNode();
  final FocusNode _avatarUrlFocusNode = FocusNode();

  // СОСТОЯНИЯ
  String _selectedType = 'group';
  String? _nameError;
  String? _searchError;
  String? _errorMessage;
  bool _isLoading = false;
  bool _isPublic = false;
  int _maxMembers = 100;
  String? _selectedCategory;
  final List<String> _tags = [];

  // АВАТАРКА
  String? _avatarUrl;
  bool _isAvatarLoading = false;
  bool _showAvatarUrlField = false;
  Uint8List? _avatarBytes;
  bool _avatarUrlValid = false;
  bool _avatarUrlLoaded = false;

  // ПОИСК ПОЛЬЗОВАТЕЛЕЙ
  Timer? _searchDebounceTimer;
  bool _isSearching = false;

  // КОНСТАНТЫ
  static const double _kDesktopBreakpoint = 768.0;
  static const double _kMaxContentWidth = 600.0;

  // ОПЦИИ
  final List<String> _categories = [
    'Общее',
    'Работа',
    'Учеба',
    'Хобби',
    'Спорт',
    'Путешествия',
    'Технологии',
    'Искусство',
    'Музыка',
    'Игры',
    'Фильмы',
    'Книги',
  ];

  final List<Map<String, dynamic>> _chatTypes = [
    {
      'type': 'group',
      'icon': Icons.group,
      'label': 'Группа',
      'description': 'Для нескольких участников',
      'color': Colors.purple,
    },
    {
      'type': 'private',
      'icon': Icons.person,
      'label': 'Приватный',
      'description': 'Один на один',
      'color': Colors.blue,
    },
    {
      'type': 'channel',
      'icon': Icons.campaign,
      'label': 'Канал',
      'description': 'Для широкой аудитории',
      'color': Colors.green,
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialChatType ?? 'group';

    if (widget.chatToEdit != null) {
      _loadExistingChat(widget.chatToEdit!);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _searchController.dispose();
    _tagController.dispose();
    _avatarUrlController.dispose();
    _nameFocusNode.dispose();
    _searchFocusNode.dispose();
    _descriptionFocusNode.dispose();
    _avatarUrlFocusNode.dispose();
    _searchDebounceTimer?.cancel();
    _avatarBytes = null;
    super.dispose();
  }

  void _loadExistingChat(Chat chat) {
    setState(() {
      _nameController.text = chat.name;
      _selectedType = chat.type;
      _isPublic = chat.isPublic;
      _maxMembers = chat.maxMembers ?? 100;
      _selectedCategory = chat.category;
      _avatarUrl = chat.avatarUrl;
      if (chat.avatarUrl != null) {
        _avatarUrlController.text = chat.avatarUrl!;
        _showAvatarUrlField = true;
        _avatarUrlValid = true;
        _avatarUrlLoaded = true;
      }
      if (chat.tags != null) {
        _tags.addAll(chat.tags!);
      }
      if (chat.description != null) {
        _descriptionController.text = chat.description!;
      }
    });
  }

  void _clearErrors() {
    if (_nameError != null || _searchError != null || _errorMessage != null) {
      setState(() {
        _nameError = null;
        _searchError = null;
        _errorMessage = null;
      });
    }
  }

  bool _validateForm() {
    _clearErrors();

    if (_selectedType != 'private') {
      final name = _nameController.text.trim();
      if (name.isEmpty) {
        setState(() => _nameError = 'Введите название');
        _nameFocusNode.requestFocus();
        return false;
      }
      if (name.length < 3) {
        setState(() => _nameError = 'Название должно быть не менее 3 символов');
        _nameFocusNode.requestFocus();
        return false;
      }
    }

    return true;
  }

  Future<void> _createChat() async {
    if (_isLoading) return;

    if (!_validateForm()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final chatProvider = Provider.of<ChatProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentUser = authProvider.user;

      if (currentUser == null) {
        throw Exception('Пользователь не авторизован');
      }

      print('📤 Creating $_selectedType chat...');

      Chat? chat;

      // ПРЕДВАРИТЕЛЬНО ПРОВЕРЯЕМ АВАТАРКУ
      String? finalAvatarUrl;
      if (_avatarUrl != null &&
          _avatarUrl!.isNotEmpty &&
          _avatarUrlValid &&
          _avatarUrlLoaded) {
        finalAvatarUrl = _avatarUrl;
      }

      if (_selectedType == 'private') {
        // Создание приватного чата
        if (widget.selectedUser != null) {
          chat = await chatProvider.createChatWithAvatar(
            type: 'private',
            otherUserId: widget.selectedUser!.id,
            name: widget.selectedUser!.displayName,
            avatarUrl: finalAvatarUrl,
          );

          if (chat == null) {
            _showErrorSnackbar('Не удалось создать приватный чат');
            return;
          }
        } else {
          _showErrorSnackbar('Выберите пользователя для приватного чата');
          return;
        }
      } else {
        // Создание группы или канала
        chat = await chatProvider.createChatWithAvatar(
          type: _selectedType,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          isPublic: _isPublic,
          maxMembers: _maxMembers,
          category: _selectedCategory,
          tags: _tags.isNotEmpty ? _tags : null,
          avatarUrl: finalAvatarUrl,
        );

        if (chat == null) {
          _showErrorSnackbar(
            'Не удалось создать ${_getChatTypeLabel(_selectedType)}',
          );
          return;
        }
      }

      // Проверяем, что чат успешно создан
      if (chat.isValid) {
        final message = finalAvatarUrl != null
            ? '${_getChatTypeLabel(_selectedType)} создан успешно'
            : '${_getChatTypeLabel(_selectedType)} создан успешно (без аватарки)';

        _showSuccessSnackbar(message);

        if (widget.onChatCreated != null) {
          widget.onChatCreated!();
        }

        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          Navigator.pop(context, chat);
        }
      } else {
        setState(() {
          _errorMessage =
              'Не удалось создать ${_getChatTypeLabel(_selectedType)} (неверные данные)';
        });
      }
    } catch (e) {
      print('❌ Error creating chat: $e');

      String errorMessage = 'Ошибка: ${e.toString()}';

      // Более понятные сообщения об ошибках
      if (e.toString().contains('already exists') ||
          e.toString().contains('уже существует')) {
        errorMessage = 'Чат с таким названием уже существует';
      } else if (e.toString().contains('network') ||
          e.toString().contains('Connection')) {
        errorMessage = 'Проблемы с подключением к интернету';
      } else if (e.toString().contains('permission') ||
          e.toString().contains('доступ')) {
        errorMessage = 'Недостаточно прав для создания чата';
      }

      setState(() {
        _errorMessage = errorMessage;
      });

      _showErrorSnackbar(errorMessage);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _validateAndLoadAvatar(String url) async {
    if (url.isEmpty) {
      throw Exception('URL пустой');
    }

    // Простая валидация URL
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      throw Exception('Некорректный URL');
    }

    try {
      final response = await http.head(Uri.parse(url));

      if (response.statusCode != 200) {
        throw Exception(
          'Не удалось загрузить изображение (статус: ${response.statusCode})',
        );
      }

      // Проверяем тип контента
      final contentType = response.headers['content-type'];
      if (contentType == null || !contentType.startsWith('image/')) {
        throw Exception('URL не ведет к изображению');
      }

      // Проверяем размер (по заголовкам)
      final contentLength = response.headers['content-length'];
      if (contentLength != null) {
        final size = int.tryParse(contentLength) ?? 0;
        if (size > 5 * 1024 * 1024) {
          // 5MB
          throw Exception('Изображение слишком большое (макс. 5MB)');
        }
      }

      return;
    } catch (e) {
      print('❌ Avatar validation error: $e');
      throw e;
    }
  }

  Future<void> _updateAvatarFromUrl() async {
    final url = _avatarUrlController.text.trim();

    if (url.isEmpty) {
      setState(() {
        _avatarUrl = null;
        _avatarBytes = null;
        _avatarUrlValid = false;
        _avatarUrlLoaded = false;
      });
      return;
    }

    setState(() {
      _isAvatarLoading = true;
      _avatarUrlValid = false;
      _avatarUrlLoaded = false;
    });

    try {
      // Сначала валидируем URL
      await _validateAndLoadAvatar(url);

      // Затем загружаем изображение для предпросмотра
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          _avatarUrl = url;
          _avatarBytes = response.bodyBytes;
          _avatarUrlValid = true;
          _avatarUrlLoaded = true;
        });
        _showSuccessSnackbar('Аватарка загружена и готова к использованию');
      } else {
        throw Exception(
          'Не удалось загрузить изображение (код: ${response.statusCode})',
        );
      }
    } catch (e) {
      print('❌ Error loading avatar from URL: $e');
      _showErrorSnackbar('Ошибка загрузки: ${e.toString()}');
      setState(() {
        _avatarUrl = null;
        _avatarBytes = null;
        _avatarUrlValid = false;
        _avatarUrlLoaded = false;
      });
    } finally {
      setState(() {
        _isAvatarLoading = false;
      });
    }
  }

  void _clearAvatar() {
    setState(() {
      _avatarUrl = null;
      _avatarBytes = null;
      _avatarUrlController.clear();
      _showAvatarUrlField = false;
      _avatarUrlValid = false;
      _avatarUrlLoaded = false;
    });
  }

  // SNACKBAR МЕТОДЫ
  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showInfoSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.blue,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // UI ВИДЖЕТЫ
  bool get _isLargeScreen =>
      MediaQuery.of(context).size.width > _kDesktopBreakpoint;

  Widget _buildAvatarSection() {
    if (_selectedType == 'private') return const SizedBox.shrink();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Аватарка чата (необязательно)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
          const SizedBox(height: 16),

          // Предпросмотр аватарки
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _avatarUrlValid && _avatarUrlLoaded
                          ? Colors.green
                          : Theme.of(context).dividerColor.withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                  child: _isAvatarLoading
                      ? const CircularProgressIndicator()
                      : _avatarBytes != null && _avatarBytes!.isNotEmpty
                      ? ClipOval(
                          child: Image.memory(
                            _avatarBytes!,
                            width: 120,
                            height: 120,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 120,
                                height: 120,
                                color: Theme.of(context).hoverColor,
                                child: Icon(
                                  Icons.broken_image,
                                  size: 48,
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.color
                                      ?.withOpacity(0.5),
                                ),
                              );
                            },
                          ),
                        )
                      : _avatarUrl != null &&
                            _avatarUrl!.isNotEmpty &&
                            !_avatarUrlLoaded
                      ? const CircularProgressIndicator()
                      : Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(context).hoverColor,
                          ),
                          child: Icon(
                            _selectedType == 'channel'
                                ? Icons.campaign
                                : _selectedType == 'group'
                                ? Icons.group
                                : Icons.chat,
                            size: 48,
                            color: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.color?.withOpacity(0.5),
                          ),
                        ),
                ),
                if (_avatarUrlValid && _avatarUrlLoaded)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                if ((_avatarBytes != null && _avatarBytes!.isNotEmpty) ||
                    (_avatarUrl != null &&
                        _avatarUrl!.isNotEmpty &&
                        _avatarUrlLoaded))
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: IconButton(
                        onPressed: _clearAvatar,
                        icon: const Icon(
                          Icons.close,
                          size: 16,
                          color: Colors.white,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        style: IconButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          shape: const CircleBorder(),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Кнопка для показа/скрытия поля URL
          Center(
            child: ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _showAvatarUrlField = !_showAvatarUrlField;
                  if (!_showAvatarUrlField) {
                    _avatarUrlController.clear();
                    _avatarUrl = null;
                    _avatarBytes = null;
                    _avatarUrlValid = false;
                    _avatarUrlLoaded = false;
                  }
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).hoverColor,
                foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Icon(
                _showAvatarUrlField ? Icons.remove : Icons.add_photo_alternate,
                size: 20,
              ),
              label: Text(
                _showAvatarUrlField
                    ? 'Скрыть поле для URL'
                    : 'Добавить аватарку по URL',
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Поле для ввода URL аватарки
          if (_showAvatarUrlField)
            Column(
              children: [
                TextField(
                  controller: _avatarUrlController,
                  focusNode: _avatarUrlFocusNode,
                  decoration: InputDecoration(
                    hintText: 'https://example.com/avatar.jpg',
                    contentPadding: const EdgeInsets.all(16),
                    filled: true,
                    fillColor: Theme.of(context).cardColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Theme.of(context).dividerColor.withOpacity(0.3),
                      ),
                    ),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_avatarUrlController.text.isNotEmpty)
                          IconButton(
                            onPressed: () {
                              _avatarUrlController.clear();
                              setState(() {
                                _avatarUrl = null;
                                _avatarBytes = null;
                                _avatarUrlValid = false;
                                _avatarUrlLoaded = false;
                              });
                            },
                            icon: const Icon(Icons.clear, size: 20),
                          ),
                        IconButton(
                          onPressed: _updateAvatarFromUrl,
                          icon: Icon(
                            Icons.download,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  style: const TextStyle(fontSize: 14),
                  onSubmitted: (value) => _updateAvatarFromUrl(),
                ),
                const SizedBox(height: 8),
                if (_avatarUrlValid && _avatarUrlLoaded)
                  Row(
                    children: [
                      Icon(Icons.check_circle, size: 16, color: Colors.green),
                      const SizedBox(width: 4),
                      Text(
                        'Аватарка готова к использованию',
                        style: TextStyle(fontSize: 12, color: Colors.green),
                      ),
                    ],
                  )
                else if (_avatarUrlController.text.isNotEmpty)
                  Text(
                    'Нажмите кнопку загрузки или Enter для проверки',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.color?.withOpacity(0.6),
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  'Введите URL изображения (JPG, PNG, GIF, макс. 5MB)',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.color?.withOpacity(0.6),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // Остальной код остается таким же (type selector, name field, description field и т.д.)
  // ... (остальные методы без изменений)

  Widget _buildTypeSelector() {
    return Container(
      constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).dividerColor.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text(
              'Тип чата',
              style: TextStyle(
                color: Theme.of(context).textTheme.titleLarge?.color,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _chatTypes.map((typeInfo) {
              return _buildTypeButton(
                type: typeInfo['type'] as String,
                icon: typeInfo['icon'] as IconData,
                label: typeInfo['label'] as String,
                description: typeInfo['description'] as String,
                color: typeInfo['color'] as Color,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeButton({
    required String type,
    required IconData icon,
    required String label,
    required String description,
    required Color color,
  }) {
    final isSelected = _selectedType == type;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          _clearErrors();
          setState(() {
            _selectedType = type;
            _maxMembers = type == 'channel'
                ? 10000
                : type == 'group'
                ? 1000
                : 2;
          });
        },
        child: Container(
          width: _isLargeScreen ? 180.0 : double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withOpacity(0.15)
                : Theme.of(context).hoverColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? color
                  : Theme.of(context).dividerColor.withOpacity(0.3),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isSelected ? color : color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.color?.withOpacity(0.7),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected) Icon(Icons.check_circle, color: color, size: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
          child: TextField(
            controller: _nameController,
            focusNode: _nameFocusNode,
            decoration: InputDecoration(
              hintText: 'Название ${_getChatTypeLabel(_selectedType)}',
              contentPadding: const EdgeInsets.all(16),
              filled: true,
              fillColor: Theme.of(context).cardColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: _nameError != null
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).dividerColor.withOpacity(0.3),
                ),
              ),
              errorText: _nameError,
              suffixIcon: _nameController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        _nameController.clear();
                        setState(() => _nameError = null);
                      },
                    )
                  : null,
            ),
            style: const TextStyle(fontSize: 16),
            onChanged: (value) {
              if (_nameError != null && value.trim().isNotEmpty) {
                setState(() => _nameError = null);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDescriptionField() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
      child: TextField(
        controller: _descriptionController,
        focusNode: _descriptionFocusNode,
        decoration: InputDecoration(
          hintText: 'Описание (необязательно)',
          contentPadding: const EdgeInsets.all(16),
          filled: true,
          fillColor: Theme.of(context).cardColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Theme.of(context).dividerColor.withOpacity(0.3),
            ),
          ),
          suffixIcon: _descriptionController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 20),
                  onPressed: () => _descriptionController.clear(),
                )
              : null,
        ),
        maxLines: 3,
        style: const TextStyle(fontSize: 16),
      ),
    );
  }

  Widget _buildCategorySection() {
    if (_selectedType == 'private') return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
          child: Text(
            'Категория (необязательно)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
        ),
        const SizedBox(height: 8),

        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _categories.map((category) {
              return ChoiceChip(
                label: Text(category),
                selected: _selectedCategory == category,
                onSelected: (selected) {
                  setState(() {
                    _selectedCategory = selected ? category : null;
                  });
                },
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildTagsSection() {
    if (_selectedType == 'private') return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
          child: Text(
            'Теги (необязательно)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Выбранные теги
        if (_tags.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _tags.map((tag) {
                return Chip(
                  label: Text(tag),
                  onDeleted: () {
                    setState(() {
                      _tags.remove(tag);
                    });
                  },
                );
              }).toList(),
            ),
          ),

        // Ввод тега
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _tagController,
                  decoration: const InputDecoration(
                    hintText: 'Добавить тег',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  style: const TextStyle(fontSize: 14),
                  onSubmitted: (value) {
                    final tag = value.trim().toLowerCase();
                    if (tag.isNotEmpty && !_tags.contains(tag)) {
                      setState(() {
                        _tags.add(tag);
                        _tagController.clear();
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () {
                  final tag = _tagController.text.trim().toLowerCase();
                  if (tag.isNotEmpty && !_tags.contains(tag)) {
                    setState(() {
                      _tags.add(tag);
                      _tagController.clear();
                    });
                  }
                },
                icon: Icon(
                  Icons.add_circle,
                  color: Theme.of(context).primaryColor,
                  size: 28,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsSection() {
    if (_selectedType == 'private') return const SizedBox.shrink();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Настройки',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
          const SizedBox(height: 12),

          // Публичный/приватный
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    _isPublic ? Icons.public : Icons.lock,
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Тип доступа',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isPublic ? 'Публичный' : 'Приватный',
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.color?.withOpacity(0.6),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Switch(
                value: _isPublic,
                onChanged: (value) {
                  setState(() {
                    _isPublic = value;
                  });
                },
                activeColor: Theme.of(context).primaryColor,
              ),
            ],
          ),

          // Максимальное количество участников
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Максимальное количество участников',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Slider(
                value: _maxMembers.toDouble(),
                min: 2,
                max: _selectedType == 'channel' ? 10000.0 : 1000.0,
                divisions: 10,
                label: '$_maxMembers',
                onChanged: (value) {
                  setState(() {
                    _maxMembers = value.toInt();
                  });
                },
              ),
              Text(
                '$_maxMembers участников',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.color?.withOpacity(0.6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    if (_errorMessage == null) return const SizedBox.shrink();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.error.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.error.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.error,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(_errorMessage!, style: TextStyle(fontSize: 14)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateButton() {
    final hasValidAvatar =
        _avatarUrl != null &&
        _avatarUrl!.isNotEmpty &&
        _avatarUrlValid &&
        _avatarUrlLoaded;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
      child: Column(
        children: [
          if (_avatarUrl != null && _avatarUrl!.isNotEmpty && !_avatarUrlValid)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.orange.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.orange, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Аватарка не проверена. Нажмите кнопку загрузки для проверки.',
                      style: TextStyle(fontSize: 12, color: Colors.orange),
                    ),
                  ),
                ],
              ),
            ),
          ElevatedButton(
            onPressed: _isLoading ? null : _createChat,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    widget.chatToEdit != null
                        ? 'Сохранить изменения'
                        : 'Создать ${_getChatTypeLabel(_selectedType)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  String _getChatTypeLabel(String type) {
    switch (type) {
      case 'group':
        return 'группу';
      case 'channel':
        return 'канал';
      case 'private':
        return 'чат';
      default:
        return 'чат';
    }
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(
        horizontal: _isLargeScreen ? 32 : 16,
        vertical: _isLargeScreen ? 32 : 16,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Заголовок для десктопа
            if (_isLargeScreen)
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.chatToEdit != null
                          ? 'Редактировать чат'
                          : _selectedType == 'private'
                          ? 'Новый чат'
                          : 'Создать ${_getChatTypeLabel(_selectedType)}',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.chatToEdit != null
                          ? 'Измените параметры вашего чата'
                          : 'Выберите тип чата и заполните информацию',
                      style: TextStyle(
                        fontSize: 16,
                        color: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.color?.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),

            // Селектор типа
            Center(child: _buildTypeSelector()),
            const SizedBox(height: 32),

            // Форма
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_selectedType != 'private') ...[
                  _buildNameField(),
                  const SizedBox(height: 20),

                  _buildDescriptionField(),
                  const SizedBox(height: 24),

                  _buildAvatarSection(),
                  const SizedBox(height: 24),
                ],

                // Категории и теги
                if (_selectedType != 'private') ...[
                  _buildCategorySection(),
                  const SizedBox(height: 24),

                  _buildTagsSection(),
                  const SizedBox(height: 24),
                ],

                // Настройки
                if (_selectedType != 'private') ...[
                  _buildSettingsSection(),
                  const SizedBox(height: 24),
                ],

                _buildErrorWidget(),
                const SizedBox(height: 32),

                // Кнопка создания
                _buildCreateButton(),
                const SizedBox(height: 20),

                // Кнопка отмены для десктопа
                if (_isLargeScreen)
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _kMaxContentWidth,
                    ),
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text(
                        'Отмена',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _isLargeScreen
          ? null
          : AppBar(
              backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
              elevation: 0,
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
              title: Text(
                widget.chatToEdit != null
                    ? 'Редактировать чат'
                    : _selectedType == 'private'
                    ? 'Новый чат'
                    : 'Создать ${_getChatTypeLabel(_selectedType)}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
      body: SafeArea(
        top: !_isLargeScreen,
        bottom: true,
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: _buildContent(),
        ),
      ),
    );
  }
}
