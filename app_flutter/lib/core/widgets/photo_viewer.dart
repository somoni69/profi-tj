import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';

/// Просмотр фото на весь экран: листание, масштаб щипком и двойным тапом.
///
/// [sources] — адреса из API или пути к файлам черновика. Закрывается крестиком
/// и системным «назад».
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({super.key, required this.sources, this.initialIndex = 0});

  final List<String> sources;
  final int initialIndex;

  static Future<void> open(
    BuildContext context,
    List<String> sources, {
    int initialIndex = 0,
  }) => Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) =>
          PhotoViewer(sources: sources, initialIndex: initialIndex),
    ),
  );

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  /// Увеличенное фото двигают пальцем — листание в это время мешало бы.
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.sources.length;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            PageView.builder(
              key: const Key('photo_viewer_pages'),
              controller: _pages,
              physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
              itemCount: total,
              onPageChanged: (index) => setState(() {
                _index = index;
                _zoomed = false;
              }),
              itemBuilder: (_, index) => _ZoomablePhoto(
                source: widget.sources[index],
                onZoomChanged: (zoomed) {
                  if (index == _index && zoomed != _zoomed) {
                    setState(() => _zoomed = zoomed);
                  }
                },
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('photo_viewer_close'),
                      tooltip: context.l10n.close,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    if (total > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '${_index + 1} / $total',
                          semanticsLabel: context.l10n.photoPosition(
                            _index + 1,
                            total,
                          ),
                          key: const Key('photo_viewer_counter'),
                          style: const TextStyle(color: Colors.white),
                        ),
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
}

class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({required this.source, required this.onZoomChanged});

  final String source;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  static const _doubleTapScale = 2.5;

  final _transform = TransformationController();
  Offset _tapPosition = Offset.zero;
  bool _zoomed = false;

  /// Повтор загрузки: новый ключ пересоздаёт картинку.
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_onTransform);
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _onTransform() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    widget.onZoomChanged(zoomed);
  }

  void _toggleZoom() {
    if (_zoomed) {
      _transform.value = Matrix4.identity();
      return;
    }
    // Точка под пальцем остаётся на месте.
    _transform.value = Matrix4.identity()
      ..translateByDouble(
        -_tapPosition.dx * (_doubleTapScale - 1),
        -_tapPosition.dy * (_doubleTapScale - 1),
        0,
        1,
      )
      ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onDoubleTapDown: (details) => _tapPosition = details.localPosition,
    onDoubleTap: _toggleZoom,
    child: InteractiveViewer(
      transformationController: _transform,
      maxScale: 5,
      // Пока фото не увеличено, движение вбок листает страницы.
      panEnabled: _zoomed,
      child: SizedBox.expand(child: _image(context)),
    ),
  );

  Widget _image(BuildContext context) {
    final source = widget.source;
    if (!source.startsWith('http')) {
      return Image.file(
        File(source),
        fit: BoxFit.contain,
        errorBuilder: (context, _, _) => _failed(context),
      );
    }
    return CachedNetworkImage(
      key: ValueKey(_attempt),
      imageUrl: source,
      fit: BoxFit.contain,
      memCacheWidth: 2048,
      placeholder: (context, _) => Center(
        child: CircularProgressIndicator(
          color: Colors.white,
          semanticsLabel: context.l10n.loading,
        ),
      ),
      errorWidget: (context, _, _) =>
          _failed(context, onRetry: () => setState(() => _attempt++)),
    );
  }

  Widget _failed(BuildContext context, {VoidCallback? onRetry}) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.image_not_supported_outlined,
          color: Colors.white70,
          size: 48,
        ),
        const SizedBox(height: 12),
        Text(
          context.l10n.photoLoadFailed,
          style: const TextStyle(color: Colors.white),
        ),
        if (onRetry != null)
          TextButton(
            key: const Key('photo_viewer_retry'),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: onRetry,
            child: Text(context.l10n.retry),
          ),
      ],
    ),
  );
}

/// Миниатюра, которая открывает [PhotoViewer].
class PhotoThumbnail extends StatelessWidget {
  const PhotoThumbnail({
    super.key,
    required this.sources,
    required this.index,
    required this.child,
  });

  final List<String> sources;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: context.l10n.openPhoto(index + 1, sources.length),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => PhotoViewer.open(context, sources, initialIndex: index),
      child: child,
    ),
  );
}
