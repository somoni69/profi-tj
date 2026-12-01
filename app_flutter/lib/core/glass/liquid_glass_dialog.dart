import 'package:flutter/material.dart';

import 'liquid_glass_surface.dart';
import 'liquid_glass_tokens.dart';

/// Диалог на стекле: мягкий скрим вместо чёрного барьера и размытая панель.
///
/// [builder] возвращает обычный `AlertDialog` с `insetPadding: EdgeInsets.zero`
/// и прозрачным фоном (тема) — стекло рисует единственную поверхность.
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final light = Theme.of(context).brightness == Brightness.light;
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: Colors.black.withValues(alpha: light ? 0.25 : 0.45),
    builder: (dialogContext) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: LiquidGlassSurface(
        sigma: LiquidGlassTokens.sigma(dialogContext, LiquidGlassTokens.blurXl),
        borderRadius: BorderRadius.circular(28),
        child: builder(dialogContext),
      ),
    ),
  );
}