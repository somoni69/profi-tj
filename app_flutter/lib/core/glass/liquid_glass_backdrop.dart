import 'package:flutter/material.dart';

/// Мягкий нейтральный свет за стеклом: без цветной заливки, чтобы красный
/// оставался только у действий.
/// Слои статичны: blur семплит живой фон, но GPU не гоняет анимацию каждый кадр.
///
/// Фон изолирован RepaintBoundary: градиенты на весь экран рисуются один раз
/// и кэшируются слоем, а не перерисовываются каждый кадр скролла контента.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(
          child: RepaintBoundary(child: LiquidGlassBackground()),
        ),
        child,
      ],
    );
  }
}

/// Сам фон, без содержимого. Отдельно — для экрана, который едет поверх
/// другого: каркас прозрачный, и нижний экран просвечивал бы насквозь.
class LiquidGlassBackground extends StatelessWidget {
  const LiquidGlassBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = scheme.brightness == Brightness.light;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.surface, scheme.surfaceContainerHigh],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.9, -0.9),
            radius: 1.1,
            colors: [
              scheme.onSurface.withValues(alpha: light ? 0.05 : 0.07),
              scheme.onSurface.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
