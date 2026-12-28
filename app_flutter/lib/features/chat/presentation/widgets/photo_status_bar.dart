import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';
import '../../../../core/l10n/l10n.dart';
import '../cubit/chat_cubit.dart';

/// Полоса над полем ввода: фото уходит или не ушло. Без неё на медленной сети
/// минуту ничего не происходит, а после сбоя фото пришлось бы искать заново.
class PhotoStatusBar extends StatelessWidget {
  const PhotoStatusBar({
    super.key,
    required this.state,
    required this.onRetry,
    required this.onDiscard,
  });

  final ChatState state;
  final VoidCallback onRetry;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final failed = state.failedPhoto;
    if (!state.sendingPhoto && failed == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LiquidGlassSurface(
        sigma: LiquidGlassQuality.reducedOf(context)
            ? 0
            : LiquidGlassTokens.blurMd,
        borderRadius: BorderRadius.circular(16),
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: state.sendingPhoto
              ? Row(
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(l10n.photoSending)),
                  ],
                )
              : Row(
                  children: [
                    if (failed!.attachmentPath case final path?)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(path),
                          width: 40,
                          height: 40,
                          cacheWidth: 120,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.image_outlined),
                        ),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.photoNotSent,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.error,
                            ),
                          ),
                          if (failed.body.isNotEmpty)
                            Text(
                              failed.body,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('chat_photo_retry'),
                      tooltip: l10n.retry,
                      icon: const Icon(Icons.refresh),
                      onPressed: state.sending ? null : onRetry,
                    ),
                    IconButton(
                      key: const Key('chat_photo_discard'),
                      tooltip: l10n.deletePhoto,
                      icon: const Icon(Icons.close),
                      onPressed: state.sending ? null : onDiscard,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
