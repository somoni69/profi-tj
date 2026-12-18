import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/app_motion.dart';
import 'liquid_glass_surface.dart';
import 'liquid_glass_tokens.dart';

/// Плавающая стеклянная кнопка: нейтральное стекло, primary-иконка/подпись.
/// [label] задан — расширенная капсула, иначе круг 56px.
///
/// [enabled] false — кнопка заблокирована: тап ничего не делает, иконка
/// приглушена. Нужна действиям, которые уже «в полёте» (отправка сообщения),
/// чтобы повторный тап не выглядел как принятый.
class LiquidGlassFab extends StatefulWidget {
  const LiquidGlassFab({
    super.key,
    required this.onPressed,
    required this.icon,
    this.label,
    this.semanticLabel,
    this.enabled = true,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final Widget? label;
  final String? semanticLabel;
  final bool enabled;

  @override
  State<LiquidGlassFab> createState() => _LiquidGlassFabState();
}

class _LiquidGlassFabState extends State<LiquidGlassFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scale = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    lowerBound: 0.94,
    upperBound: 1,
    value: 1,
  );

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final extended = widget.label != null;
    final enabled = widget.enabled;
    final accent = enabled ? scheme.primary : scheme.onSurfaceVariant;

    final content = SizedBox(
      height: 56,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: extended ? 20 : 0),
        child: Row(
          mainAxisSize: extended ? MainAxisSize.min : MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(widget.icon, color: accent, size: 24),
            if (extended) ...[
              const SizedBox(width: 8),
              DefaultTextStyle(
                style: Theme.of(context).textTheme.labelLarge!.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
                child: widget.label!,
              ),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _scale.reverse() : null,
        onTapUp: enabled
            ? (_) {
                _scale.forward();
                HapticFeedback.lightImpact();
                widget.onPressed();
              }
            : null,
        onTapCancel: enabled ? () => _scale.forward() : null,
        child: ScaleTransition(
          scale: _scale,
          child: LiquidGlassSurface(
            sigma: LiquidGlassTokens.sigma(context, LiquidGlassTokens.blurMd),
            borderRadius: BorderRadius.circular(28),
            child: extended
                ? content
                : SizedBox(width: 56, height: 56, child: content),
          ),
        ),
      ),
    );
  }
}