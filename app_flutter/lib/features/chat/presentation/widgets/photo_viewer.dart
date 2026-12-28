import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';

/// Фото из переписки на весь экран с увеличением: в пузыре шириной 200 dp не
/// разглядеть ни поломку, ни шильдик.
Future<void> showChatPhoto(BuildContext context, String url) =>
    showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (_) => _ChatPhotoViewer(url: url),
    );

class _ChatPhotoViewer extends StatelessWidget {
  const _ChatPhotoViewer({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: InteractiveViewer(
          maxScale: 5,
          child: Semantics(
            image: true,
            label: context.l10n.photoMessage,
            child: CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.contain,
              memCacheWidth: 1600,
              placeholder: (_, _) =>
                  const Center(child: CircularProgressIndicator()),
              errorWidget: (_, _, _) => const Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  size: 48,
                  color: Colors.white70,
                ),
              ),
            ),
          ),
        ),
      ),
      SafeArea(
        child: Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: IconButton.filled(
              key: const Key('chat_photo_close'),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black54,
                foregroundColor: Colors.white,
              ),
              tooltip: context.l10n.close,
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ),
    ],
  );
}
