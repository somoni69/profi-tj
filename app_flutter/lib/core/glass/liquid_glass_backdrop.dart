import 'package:flutter/material.dart';

/// Мягкий свет за стеклом. Краски берутся из текущей схемы, без новой палитры.
/// Слои статичны: blur семплит живой фон, но GPU не гоняет анимацию каждый кадр.
///
/// Фон изолирован RepaintBoundary: градиенты на весь экран рисуются один раз
/// и кэшируются слоем, а не перерисовываются каждый кадр скролла контента.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = scheme.brightness == Brightness.light;
    final background = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.surface,
            Color.alphaBlend(
              scheme.primary.withValues(alpha: 0.10),
              scheme.surface,
            ),
            scheme.surfaceContainerLow,
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.9, -0.9),
                radius: 1.1,
                colors: [
                  scheme.primary.withValues(alpha: light ? 0.14 : 0.16),
                  scheme.primary.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.9, 0.9),
                radius: 1.0,
                colors: [
                  scheme.secondary.withValues(alpha: light ? 0.10 : 0.08),
                  scheme.secondary.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: RepaintBoundary(child: background)),
        child,
      ],
    );
  }
}
