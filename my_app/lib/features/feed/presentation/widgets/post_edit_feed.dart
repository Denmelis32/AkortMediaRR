import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_app/core/utils/screen_constants.dart';
import 'package:my_app/features/feed/presentation/bloc/feed_bloc.dart';
import 'package:my_app/features/feed/presentation/bloc/feed_event.dart';
import 'package:my_app/features/feed/presentation/bloc/feed_state.dart';

typedef PostCallback =
    void Function(
      String content,
      String title,
      List<String> hashtags,
      List<String> mediaUrls,
    );

class PostEditDialog extends StatefulWidget {
  final VoidCallback? onClose;
  final PostCallback onPost;
  final bool isPosting;

  const PostEditDialog({
    Key? key,
    this.onClose,
    required this.onPost,
    this.isPosting = false,
  }) : super(key: key);

  static Future<void> show({
    required BuildContext context,
    required PostCallback onPost,
    bool isPosting = false,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      enableDrag: false,
      builder: (context) {
        return FractionallySizedBox(
          heightFactor: 0.95,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 32,
                    offset: const Offset(0, -8),
                  ),
                ],
              ),
              child: PostEditDialog(
                onPost: onPost,
                isPosting: isPosting,
                onClose: () => Navigator.pop(context),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  PostEditDialogState createState() => PostEditDialogState();
}

class PostEditDialogState extends State<PostEditDialog> {
  final TextEditingController _postController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _hashtagController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _hashtagFocusNode = FocusNode();

  int _charCount = 0;
  final int _maxChars = 280;
  bool _hasText = false;

  List<String> _hashtags = [];
  List<File> _localImages = [];
  List<String> _imageUrls = [];

  bool _showTitle = false;
  bool _showHashtags = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _postController.addListener(_onTextChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _postController.dispose();
    _titleController.dispose();
    _hashtagController.dispose();
    _focusNode.dispose();
    _titleFocusNode.dispose();
    _hashtagFocusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final text = _postController.text;
    setState(() {
      _charCount = text.length;
      _hasText = text.trim().isNotEmpty;
    });
  }

  void _resetForm() {
    _postController.clear();
    _titleController.clear();
    _hashtagController.clear();
    _hashtags.clear();
    _localImages.clear();
    _imageUrls.clear();
    _showTitle = false;
    _showHashtags = false;
    _charCount = 0;
    _hasText = false;
  }

  void _toggleTitle() {
    setState(() {
      _showTitle = !_showTitle;
      if (_showTitle) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _titleFocusNode.requestFocus();
        });
      }
    });
  }

  void _toggleHashtags() {
    setState(() {
      _showHashtags = !_showHashtags;
      if (_showHashtags) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _hashtagFocusNode.requestFocus();
        });
      }
    });
  }

  void _addHashtag() {
    final hashtag = _hashtagController.text.trim();
    if (hashtag.isNotEmpty) {
      String formattedHashtag = hashtag;
      if (!hashtag.startsWith('#')) {
        formattedHashtag = '#$hashtag';
      }

      formattedHashtag = formattedHashtag.replaceAll(' ', '');

      if (!_hashtags.contains(formattedHashtag)) {
        setState(() {
          _hashtags.add(formattedHashtag);
          _hashtagController.clear();
        });
      }
    }
  }

  void _removeHashtag(String hashtag) {
    setState(() {
      _hashtags.remove(hashtag);
    });
  }

  Future<void> _pickImage() async {
    if (ScreenConstants.isWeb) {
      _showUrlInputDialog();
      return;
    }

    try {
      final pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        final file = File(pickedFile.path);
        final length = await file.length();

        if (length > 10 * 1024 * 1024) {
          _showErrorDialog(
            'Слишком большой файл',
            'Максимальный размер изображения: 10MB',
          );
          return;
        }

        setState(() {
          _localImages.add(file);
        });
      }
    } catch (e) {
      _showErrorDialog(
        'Ошибка выбора изображения',
        'Не удалось выбрать изображение',
      );
    }
  }

  void _showUrlInputDialog() {
    final urlController = TextEditingController();
    final focusNode = FocusNode();

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Добавить изображение по URL',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200, width: 1.5),
                  ),
                  child: TextField(
                    controller: urlController,
                    focusNode: focusNode,
                    decoration: const InputDecoration(
                      hintText: 'https://example.com/image.jpg',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.all(16),
                    ),
                    autofocus: true,
                    style: TextStyle(fontSize: 16, color: Colors.black87),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Вставьте ссылку на изображение (jpg, png, gif, webp)',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      child: Text(
                        'Отмена',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        final url = urlController.text.trim();
                        if (url.isNotEmpty) {
                          Navigator.pop(context);
                          _addImageUrl(url);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: Text(
                        'Добавить',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ).then((_) {
      urlController.dispose();
      focusNode.dispose();
    });
  }

  void _addImageUrl(String url) {
    final cleanedUrl = url.trim();
    final uri = Uri.tryParse(cleanedUrl);

    if (uri == null ||
        (!uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https'))) {
      _showErrorDialog(
        'Некорректный URL',
        'URL должен начинаться с http:// или https://',
      );
      return;
    }

    if (_imageUrls.contains(cleanedUrl)) {
      _showErrorDialog('Дублирование', 'Это изображение уже добавлено');
      return;
    }

    setState(() {
      _imageUrls.add(cleanedUrl);
    });
  }

  void _removeImage(int index) {
    setState(() {
      if (index < _localImages.length) {
        _localImages.removeAt(index);
      } else {
        final urlIndex = index - _localImages.length;
        if (urlIndex < _imageUrls.length) {
          _imageUrls.removeAt(urlIndex);
        }
      }
    });
  }

  Widget _buildCharCounter() {
    final remaining = _maxChars - _charCount;
    final isError = remaining < 0;
    final isWarning = remaining <= 20 && remaining >= 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isError
            ? Colors.red.shade50
            : isWarning
            ? Colors.orange.shade50
            : Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isError
              ? Colors.red.shade200
              : isWarning
              ? Colors.orange.shade200
              : Colors.green.shade200,
          width: 1,
        ),
      ),
      child: Text(
        '$remaining',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: isError
              ? Colors.red.shade700
              : isWarning
              ? Colors.orange.shade700
              : Colors.green.shade700,
        ),
      ),
    );
  }

  Widget _buildImageGrid() {
    final allImages = [..._localImages, ..._imageUrls.map((url) => url)];
    if (allImages.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 20),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: allImages.length,
        itemBuilder: (context, index) {
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  Container(
                    color: Colors.grey.shade100,
                    child: index < _localImages.length
                        ? Image.file(
                            _localImages[index],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image,
                                      color: Colors.grey.shade400,
                                      size: 32,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Ошибка',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          )
                        : Image.network(
                            _imageUrls[index - _localImages.length],
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  value:
                                      loadingProgress.expectedTotalBytes != null
                                      ? loadingProgress.cumulativeBytesLoaded /
                                            loadingProgress.expectedTotalBytes!
                                      : null,
                                  strokeWidth: 2,
                                  color: Colors.blue,
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image,
                                      color: Colors.grey.shade400,
                                      size: 24,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Ошибка',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => _removeImage(index),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(Icons.close, size: 18, color: Colors.red),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTitleField() {
    if (!_showTitle) return const SizedBox.shrink();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(top: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.blue.withOpacity(0.2), width: 1.5),
        ),
        child: TextField(
          controller: _titleController,
          focusNode: _titleFocusNode,
          decoration: const InputDecoration(
            hintText: 'Заголовок (необязательно)',
            hintStyle: TextStyle(color: Colors.grey),
            border: InputBorder.none,
            contentPadding: EdgeInsets.all(16),
          ),
          maxLines: 2,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildHashtagField() {
    if (!_showHashtags) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.only(top: 16),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.blue.withOpacity(0.2),
                      width: 1.5,
                    ),
                  ),
                  child: TextField(
                    controller: _hashtagController,
                    focusNode: _hashtagFocusNode,
                    decoration: InputDecoration(
                      hintText: 'Введите хештег',
                      hintStyle: TextStyle(color: Colors.grey.shade500),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(16),
                      suffixIcon: _hashtagController.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.add_circle,
                                color: Colors.blue,
                                size: 24,
                              ),
                              onPressed: _addHashtag,
                            )
                          : null,
                    ),
                    onSubmitted: (_) => _addHashtag(),
                    style: const TextStyle(fontSize: 16, color: Colors.black87),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_hashtags.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 16),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _hashtags.map((hashtag) {
                return AnimatedScale(
                  scale: 1,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue.shade100, Colors.purple.shade100],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          hashtag,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.blue.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _removeHashtag(hashtag),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: Colors.red.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.red.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildBottomIcons() {
    final allImages = [..._localImages, ..._imageUrls];
    final hasImages = allImages.isNotEmpty;

    return Row(
      children: [
        _buildIconButton(
          icon: ScreenConstants.isWeb ? Icons.link : Icons.image,
          label: 'Фото',
          isActive: hasImages,
          onTap: _pickImage,
          color: hasImages ? Colors.blue : Colors.grey.shade600,
        ),
        const SizedBox(width: 16),
        _buildIconButton(
          icon: _showTitle ? Icons.title : Icons.title_outlined,
          label: 'Заголовок',
          isActive: _showTitle,
          onTap: _toggleTitle,
          color: _showTitle ? Colors.blue : Colors.grey.shade600,
        ),
        const SizedBox(width: 16),
        _buildIconButton(
          icon: _showHashtags ? Icons.tag : Icons.tag_outlined,
          label: 'Хештеги',
          isActive: _showHashtags || _hashtags.isNotEmpty,
          onTap: _toggleHashtags,
          color: _showHashtags || _hashtags.isNotEmpty
              ? Colors.blue
              : Colors.grey.shade600,
        ),
      ],
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isActive ? color.withOpacity(0.1) : Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline,
                  color: Colors.red.shade600,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey.shade600,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text(
                    'OK',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handlePost() {
    if (!_hasText || widget.isPosting) return;

    widget.onPost(
      _postController.text.trim(),
      _titleController.text.trim(),
      _hashtags.map((h) => h.substring(1)).toList(),
      _imageUrls,
    );

    if (widget.onClose != null) {
      widget.onClose!();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allImages = [..._localImages, ..._imageUrls];
    final canPost = _hasText && !widget.isPosting;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Заголовок и кнопка закрытия
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: widget.onClose ?? () => Navigator.pop(context),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 22,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  Text(
                    'Новый пост',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                  _buildCharCounter(),
                ],
              ),
            ),

            // Основной контент
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Аватар и имя пользователя
                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.blue.shade100,
                              width: 2.5,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 24,
                            backgroundImage: const NetworkImage(
                              'https://ui-avatars.com/api/?name=User&background=0A7CFF&color=fff',
                            ),
                            backgroundColor: Colors.grey.shade200,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Вы',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
                              ),
                            ),
                            Text(
                              'Публикуется сейчас',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.green.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Поле для текста
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: TextField(
                        controller: _postController,
                        focusNode: _focusNode,
                        decoration: const InputDecoration(
                          hintText: 'Что у вас нового?',
                          hintStyle: TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                            fontWeight: FontWeight.w400,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.all(4),
                        ),
                        maxLines: null,
                        minLines: 6,
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.black87,
                          height: 1.6,
                        ),
                        keyboardType: TextInputType.multiline,
                      ),
                    ),

                    // Дополнительные поля
                    _buildTitleField(),
                    _buildHashtagField(),
                    _buildImageGrid(),
                  ],
                ),
              ),
            ),

            // Нижняя панель
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildBottomIcons(),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    child: ElevatedButton(
                      onPressed: canPost ? _handlePost : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: canPost
                            ? Colors.blue
                            : Colors.grey.shade300,
                        foregroundColor: canPost
                            ? Colors.white
                            : Colors.grey.shade500,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 14,
                        ),
                        elevation: 0,
                      ),
                      child: widget.isPosting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Опубликовать',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(Icons.send, size: 18),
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
  }
}

// Статический метод для вызова диалога
Future<void> showPostEditDialog({
  required BuildContext context,
  required PostCallback onPost,
}) async {
  return await PostEditDialog.show(context: context, onPost: onPost);
}
