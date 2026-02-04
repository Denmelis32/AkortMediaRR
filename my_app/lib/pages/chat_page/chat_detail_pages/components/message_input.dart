import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../../../core/models/chat_models/chat.dart';
import '../../../../core/models/user_model.dart';
import '../../../../providers/chat_providers/chat_provider.dart';
import '../utils/chat_utils.dart';
import '../utils/constants.dart';

class MessageInput extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSending;
  final Chat chat;
  final User currentUser;
  final VoidCallback onSend;
  final bool canWrite;
  final void Function(String photoUrl, String? caption)? onAttachPhoto;
  final VoidCallback? onPhotoUploadStart;
  final bool showPhotoPreview;

  const MessageInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.isSending,
    required this.chat,
    required this.currentUser,
    required this.onSend,
    required this.canWrite,
    this.onAttachPhoto,
    this.onPhotoUploadStart,
    this.showPhotoPreview = false,
  });

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  bool _showAttachMenu = false;
  String? _attachedPhotoUrl;
  bool _isValidatingUrl = false;
  String? _urlValidationError;
  String _currentText = '';

  @override
  void initState() {
    super.initState();
    _currentText = widget.controller.text;
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {
      _currentText = widget.controller.text;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isChannel = widget.chat.type == 'channel';

    if (isChannel && !widget.canWrite) {
      return _buildReadOnlyIndicator(theme);
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.dividerColor.withOpacity(0.3)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_attachedPhotoUrl != null) _buildPhotoPreview(theme),

          if (_isValidatingUrl) _buildValidationIndicator(theme),
          if (_urlValidationError != null) _buildValidationError(theme),

          Row(
            children: [
              _buildAttachButton(theme),
              const SizedBox(width: 8),
              Expanded(child: _buildTextField(theme)),
              const SizedBox(width: 8),
              _buildSendButton(theme),
            ],
          ),

          if (_showAttachMenu) _buildAttachMenu(theme),
        ],
      ),
    );
  }

  Widget _buildReadOnlyIndicator(ThemeData theme) {
    return Container(
      padding: ChatDetailConstants.defaultPadding,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.dividerColor.withOpacity(0.3)),
        ),
      ),
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.info_outline,
              size: 16,
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
            const SizedBox(width: 8),
            Text(
              'Только администраторы могут писать в канал',
              style: TextStyle(
                fontSize: 14,
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachButton(ThemeData theme) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant,
        shape: BoxShape.circle,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: _toggleAttachMenu,
          child: Center(
            child: Icon(
              _showAttachMenu
                  ? Icons.close
                  : Icons.add_photo_alternate_outlined,
              size: 22,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(ThemeData theme) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44, maxHeight: 120),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              decoration: InputDecoration(
                hintText: _attachedPhotoUrl != null
                    ? 'Добавьте подпись к фото...'
                    : widget.chat.type == 'channel'
                    ? 'Написать в канал...'
                    : 'Сообщение...',
                hintStyle: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              style: TextStyle(
                fontSize: 16,
                color: theme.colorScheme.onSurface,
              ),
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              onChanged: (value) {
                setState(() {
                  _currentText = value;
                });
              },
              onSubmitted: (value) => _handleSend(),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildSendButton(ThemeData theme) {
    final canSend = _canSend();

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: canSend
            ? theme.colorScheme.primary
            : theme.colorScheme.primary.withOpacity(0.3),
        shape: BoxShape.circle,
        boxShadow: canSend
            ? [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: canSend ? _handleSend : null,
          child: Center(
            child: widget.isSending
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white,
                      ),
                    ),
                  )
                : Icon(Icons.send, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoPreview(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: theme.colorScheme.surfaceVariant,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                _attachedPhotoUrl!,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                          : null,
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
                          size: 24,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ошибка загрузки',
                          style: TextStyle(
                            fontSize: 10,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.photo,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Фото будет отправлено',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                if (_currentText.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _currentText,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                Text(
                  'Нажмите "Отправить"',
                  style: TextStyle(
                    fontSize: 10,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.close,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            onPressed: _removeAttachedPhoto,
          ),
        ],
      ),
    );
  }

  Widget _buildValidationIndicator(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(
                theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Проверяем ссылку...',
            style: TextStyle(
              fontSize: 14,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildValidationError(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.colorScheme.errorContainer.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: theme.colorScheme.error,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _urlValidationError!,
              style: TextStyle(
                fontSize: 14,
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.close,
              size: 18,
              color: theme.colorScheme.onErrorContainer,
            ),
            onPressed: () => setState(() => _urlValidationError = null),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachMenu(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(
              'Прикрепить фото',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () async {
                _toggleAttachMenu();
                await _attachPhotoFromUrl();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 12,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.link_outlined,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Фото по ссылке',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleAttachMenu() {
    setState(() {
      _showAttachMenu = !_showAttachMenu;
      if (_showAttachMenu) _urlValidationError = null;
    });
  }

  Future<void> _attachPhotoFromUrl() async {
    try {
      final result = await showDialog<String>(
        context: context,
        builder: (context) => UrlInputDialog(),
      );

      if (result != null && result.isNotEmpty) {
        final url = result.trim();

        setState(() {
          _isValidatingUrl = true;
          _urlValidationError = null;
        });

        final validationResult = await _validateImageUrl(url);

        if (mounted) setState(() => _isValidatingUrl = false);

        if (validationResult.success) {
          setState(() {
            _attachedPhotoUrl = url;
            _urlValidationError = null;
          });
          ChatUtils.showSuccessSnackbar(context, 'Фото прикреплено');
        } else {
          setState(() => _urlValidationError = validationResult.error);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isValidatingUrl = false;
          _urlValidationError = 'Ошибка: $e';
        });
      }
    }
  }

  Future<({bool success, String? error})> _validateImageUrl(String url) async {
    try {
      final uri = Uri.tryParse(url);
      if (uri == null) return (success: false, error: 'Некорректный URL');
      if (!uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https')) {
        return (success: false, error: 'Используйте http:// или https://');
      }
      if (uri.host.isEmpty)
        return (success: false, error: 'URL должен содержать домен');

      return (success: true, error: null);
    } catch (e) {
      return (success: false, error: 'Ошибка проверки: ${e.toString()}');
    }
  }

  void _removeAttachedPhoto() {
    setState(() {
      _attachedPhotoUrl = null;
      _showAttachMenu = false;
      _urlValidationError = null;
    });
  }

  bool _canSend() {
    if (widget.isSending) return false;

    final hasText = _currentText.trim().isNotEmpty;
    final hasPhoto = _attachedPhotoUrl != null;

    return hasText || hasPhoto;
  }

  void _handleSend() {
    if (!_canSend()) return;

    final text = _currentText.trim();

    if (_attachedPhotoUrl != null && widget.onAttachPhoto != null) {
      widget.onPhotoUploadStart?.call();
      widget.onAttachPhoto!(_attachedPhotoUrl!, text.isNotEmpty ? text : null);
      _removeAttachedPhoto();
      widget.controller.clear();
      setState(() => _currentText = '');
    } else {
      widget.onSend();
    }
  }
}

class UrlInputDialog extends StatefulWidget {
  @override
  State<UrlInputDialog> createState() => _UrlInputDialogState();
}

class _UrlInputDialogState extends State<UrlInputDialog> {
  final TextEditingController _urlController = TextEditingController();
  bool _isValidating = false;
  bool _basicValid = false;
  String? _validationMessage;
  Timer? _debounceTimer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('Прикрепить фото по ссылке'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Введите ссылку на изображение:',
            style: TextStyle(
              fontSize: 14,
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _urlController,
            decoration: InputDecoration(
              hintText: 'https://example.com/photo.jpg',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.link),
              suffixIcon: _isValidating
                  ? const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : _basicValid
                  ? Icon(
                      Icons.check_circle,
                      color: _validationMessage == null
                          ? Colors.green
                          : Colors.orange,
                    )
                  : null,
              errorText: _validationMessage != null && !_basicValid
                  ? _validationMessage
                  : null,
            ),
            onChanged: _debouncedValidateUrl,
            keyboardType: TextInputType.url,
            autofocus: true,
          ),
          const SizedBox(height: 8),
          if (_validationMessage != null && _basicValid)
            Text(
              _validationMessage!,
              style: TextStyle(fontSize: 12, color: Colors.orange[700]),
            ),
          Text(
            'Примеры: Яндекс.Картинки, Imgur, Gyazo и другие',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _basicValid && !_isValidating
              ? () => Navigator.pop(context, _urlController.text.trim())
              : null,
          child: const Text('Прикрепить'),
        ),
      ],
    );
  }

  void _debouncedValidateUrl(String url) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(
      const Duration(milliseconds: 500),
      () => _validateUrl(url),
    );
  }

  Future<void> _validateUrl(String url) async {
    final trimmed = url.trim();

    if (trimmed.isEmpty) {
      setState(() {
        _basicValid = false;
        _isValidating = false;
        _validationMessage = null;
      });
      return;
    }

    final uri = Uri.tryParse(trimmed);
    final basicValid =
        uri != null &&
        uri.hasScheme &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;

    setState(() {
      _basicValid = basicValid;
      _isValidating = basicValid;
      _validationMessage = basicValid ? 'Проверяем...' : 'Некорректный URL';
    });

    if (basicValid && mounted) {
      await Future.delayed(const Duration(seconds: 1));
      setState(() => _isValidating = false);
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }
}
