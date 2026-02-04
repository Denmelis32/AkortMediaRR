import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class MediaViewer extends StatefulWidget {
  final List<String> imageUrls;
  final int maxImagesToShow;
  final Function(String, int)? onImageTap;

  const MediaViewer({
    Key? key,
    required this.imageUrls,
    this.maxImagesToShow = 4,
    this.onImageTap,
  }) : super(key: key);

  @override
  State<MediaViewer> createState() => _MediaViewerState();
}

class _MediaViewerState extends State<MediaViewer> {
  final Map<String, Size> _imageSizes = {};
  final Map<String, Completer<Size>> _sizeCompleters = {};

  @override
  Widget build(BuildContext context) {
    if (widget.imageUrls.isEmpty) {
      return const SizedBox.shrink();
    }

    final safeUrls = widget.imageUrls
        .where((url) => url != null && url.isNotEmpty)
        .toList();
    if (safeUrls.isEmpty) return const SizedBox.shrink();

    final displayUrls = safeUrls.take(widget.maxImagesToShow).toList();
    final extraCount = safeUrls.length > widget.maxImagesToShow
        ? safeUrls.length - widget.maxImagesToShow
        : 0;

    // Для одного изображения используем другой layout
    if (displayUrls.length == 1 && extraCount == 0) {
      return _buildSingleImage(displayUrls.first, 0, context);
    }

    return _buildMultipleImages(displayUrls, extraCount, context);
  }

  Widget _buildSingleImage(String imageUrl, int index, BuildContext context) {
    if (imageUrl.isEmpty) {
      return _buildImageErrorWidget('Неверный URL изображения');
    }

    return FutureBuilder<Size?>(
      future: _getImageSize(imageUrl),
      builder: (context, snapshot) {
        double aspectRatio = 16 / 9; // Дефолтное соотношение сторон
        if (snapshot.hasData && snapshot.data != null) {
          final size = snapshot.data!;
          aspectRatio = size.width / size.height;
          // Ограничиваем соотношение сторон
          aspectRatio = aspectRatio.clamp(0.5, 2.0);
        }

        return GestureDetector(
          onTap: () {
            if (widget.onImageTap != null) {
              widget.onImageTap!(imageUrl, index);
            }
          },
          child: Container(
            margin: const EdgeInsets.only(top: 12),
            width: double.infinity,
            constraints: BoxConstraints(maxHeight: 500, minHeight: 200),
            child: AspectRatio(
              aspectRatio: aspectRatio,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.grey.shade100,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    children: [
                      // Основное изображение
                      Positioned.fill(
                        child: CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.contain,
                          // Показываем всё изображение целиком
                          placeholder: (context, url) => Container(
                            color: Colors.grey.shade200,
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                          errorWidget: (context, url, error) {
                            return _buildImageErrorWidget(
                              'Не удалось загрузить фото',
                            );
                          },
                        ),
                      ),

                      // Прозрачный фон вокруг изображения
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.grey.shade300.withOpacity(0.3),
                            width: 0.5,
                          ),
                        ),
                      ),

                      if (widget.onImageTap != null)
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Icon(
                              Icons.fullscreen,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMultipleImages(
    List<String> displayUrls,
    int extraCount,
    BuildContext context,
  ) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          // Определяем количество колонок в зависимости от количества изображений
          if (displayUrls.length == 2)
            _buildTwoImagesRow(displayUrls, extraCount, context)
          else
            _buildGridLayout(displayUrls, extraCount, context),

          if (extraCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'И ещё $extraCount фото',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTwoImagesRow(
    List<String> displayUrls,
    int extraCount,
    BuildContext context,
  ) {
    return Row(
      children: [
        Expanded(child: _buildImageContainer(displayUrls[0], 0, context)),
        const SizedBox(width: 4),
        Expanded(
          child: extraCount > 0
              ? _buildExtraCounter(extraCount, 1, context)
              : _buildImageContainer(displayUrls[1], 1, context),
        ),
      ],
    );
  }

  Widget _buildGridLayout(
    List<String> displayUrls,
    int extraCount,
    BuildContext context,
  ) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
        childAspectRatio: 1.0,
      ),
      itemCount: displayUrls.length + (extraCount > 0 ? 1 : 0),
      itemBuilder: (context, index) {
        if (extraCount > 0 && index == displayUrls.length) {
          return _buildExtraCounter(extraCount, index, context);
        }

        final imageUrl = displayUrls[index];
        return _buildImageContainer(imageUrl, index, context);
      },
    );
  }

  Widget _buildImageContainer(
    String imageUrl,
    int index,
    BuildContext context,
  ) {
    if (imageUrl.isEmpty) {
      return _buildImageGridErrorWidget();
    }

    return GestureDetector(
      onTap: () {
        if (widget.onImageTap != null) {
          widget.onImageTap!(imageUrl, index);
        }
      },
      child: FutureBuilder<Size?>(
        future: _getImageSize(imageUrl),
        builder: (context, snapshot) {
          double aspectRatio = 1.0; // Квадрат по умолчанию
          if (snapshot.hasData && snapshot.data != null) {
            final size = snapshot.data!;
            aspectRatio = size.width / size.height;
            // Ограничиваем соотношение сторон для грида
            aspectRatio = aspectRatio.clamp(0.75, 1.33);
          }

          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Colors.grey.shade100,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AspectRatio(
                aspectRatio: aspectRatio,
                child: Stack(
                  children: [
                    // Основное изображение
                    Positioned.fill(
                      child: CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover, // Для грида используем cover
                        placeholder: (context, url) => Container(
                          color: Colors.transparent,
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        errorWidget: (context, url, error) {
                          return Container(
                            color: Colors.transparent,
                            child: const Center(
                              child: Icon(
                                Icons.broken_image,
                                color: Colors.grey,
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // Легкая граница
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.grey.shade300.withOpacity(0.3),
                          width: 0.5,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),

                    if (widget.onImageTap != null)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.photo,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildExtraCounter(int extraCount, int index, BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (widget.onImageTap != null && widget.imageUrls.isNotEmpty) {
          widget.onImageTap!(widget.imageUrls[0], index);
        }
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B1FA2), Color(0xFF1976D2)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.photo_library, color: Colors.white, size: 24),
              const SizedBox(height: 4),
              Text(
                '+$extraCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'ещё',
                style: TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageErrorWidget(String message) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey.shade200,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.broken_image, size: 40, color: Colors.grey),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildImageGridErrorWidget() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey.shade200,
      ),
      child: const Center(
        child: Icon(Icons.broken_image, color: Colors.grey, size: 24),
      ),
    );
  }

  Future<Size?> _getImageSize(String imageUrl) async {
    if (_imageSizes.containsKey(imageUrl)) {
      return _imageSizes[imageUrl];
    }

    if (_sizeCompleters.containsKey(imageUrl)) {
      return _sizeCompleters[imageUrl]!.future;
    }

    final completer = Completer<Size>();
    _sizeCompleters[imageUrl] = completer;

    try {
      final Image image = Image.network(imageUrl);
      final Completer<Size> completer = Completer<Size>();

      image.image
          .resolve(const ImageConfiguration())
          .addListener(
            ImageStreamListener((ImageInfo info, bool _) {
              completer.complete(
                Size(info.image.width.toDouble(), info.image.height.toDouble()),
              );
            }),
          );

      final size = await completer.future;

      if (mounted) {
        setState(() {
          _imageSizes[imageUrl] = size;
        });
      }

      completer.complete(size);
      return size;
    } catch (e) {
      completer.complete(null);
      return null;
    }
  }
}
