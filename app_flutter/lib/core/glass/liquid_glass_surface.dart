import 'dart:ui';

import 'package:flutter/material.dart';

import 'liquid_glass_tokens.dart';

/// Один слой стекла. Дочерние элементы должны быть сплошными:
/// второе стекло поверх этого виджета не кладётся.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.sigma = LiquidGlassTokens.blurLg,
    this.borderRadius = const BorderRadius.all(Radius.circular(28)),
    this.padding = EdgeInsets.zero,
    this.tint,
    this.showShadow = true,
    this.specular = true,
  });

  final Widget child;
  final double sigma;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? tint;
  final bool showShadow;

  /// Градиентный блик на кромке. Для панелей на всю ширину (radius zero)
  /// выключается — шов по краям экрана выглядит инородно.
  final bool specular;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final solid = LiquidGlassTokens.reduceTransparency(context);
    // Слабый GPU: шторка, диалог и плавающие кнопки двигаются поверх экрана,
    // и blur пересчитывался бы каждый кадр. Без него заливка сплошная, иначе
    // текст под панелью читается сквозь неё. Шапка и панель вкладок сами
    // просят sigma 0 и сплошную заливку.
    final opaque =
        solid || (sigma > 0 && LiquidGlassQuality.reducedOf(context));
    final color = tint ?? LiquidGlassTokens.fill(scheme, solid: opaque);
    const rimWidth = 1.2;
    final useRim = specular && !solid && borderRadius != BorderRadius.zero;
    final innerRadius = useRim
        ? borderRadius - const BorderRadius.all(Radius.circular(rimWidth))
        : borderRadius;

    final content = Padding(padding: padding, child: child);
    final fill = ColoredBox(color: color, child: content);
    // sigma <= 0 — полупрозрачная заливка без blur (дешёвый frosted-вид).
    final layer = opaque || sigma <= 0
        ? fill
        : BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: fill,
          );
    // Обрезка нужна и без blur: иначе заливка выходит прямоугольником за
    // скругление.
    final frosted = innerRadius == BorderRadius.zero && identical(layer, fill)
        ? layer
        : ClipRRect(borderRadius: innerRadius, child: layer);

    if (useRim) {
      final rim = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: LiquidGlassTokens.specularBorder(scheme.brightness),
          boxShadow: showShadow && !opaque
              ? LiquidGlassTokens.depth(scheme.primary)
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(rimWidth),
          child: frosted,
        ),
      );
      return RepaintBoundary(
        // Блик почти прозрачен снизу: сквозь кромку сплошной шторки
        // просвечивала красной чертой кнопка экрана под ней.
        child: opaque
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: borderRadius,
                  boxShadow: showShadow
                      ? LiquidGlassTokens.depth(scheme.primary)
                      : null,
                ),
                child: rim,
              )
            : rim,
      );
    }

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: showShadow && !solid
              ? LiquidGlassTokens.depth(scheme.primary)
              : null,
          // У панели на всю ширину рамка светилась по краям экрана.
          border: solid || borderRadius == BorderRadius.zero
              ? null
              : Border.all(
                  color: Colors.white.withValues(alpha: 0.65),
                  width: 1.2,
                ),
        ),
        child: frosted,
      ),
    );
  }
}
