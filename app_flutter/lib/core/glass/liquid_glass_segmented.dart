import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/app_motion.dart';
import 'liquid_glass_tokens.dart';

/// Скользящая капсула. Желоб стеклянный, сама пилюля сплошная.
class LiquidGlassSegment<T> {
  const LiquidGlassSegment({required this.value, required this.label});

  final T value;
  final Widget label;
}

class LiquidGlassSegmentedControl<T> extends StatelessWidget {
  const LiquidGlassSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.height = 44,
  });

  final List<LiquidGlassSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = scheme.brightness == Brightness.light;
    final solid = LiquidGlassTokens.reduceTransparency(context);
    final reduced = LiquidGlassQuality.reducedOf(context);
    final selectedIndex = segments.indexWhere(
      (segment) => segment.value == selected,
    );
    final index = selectedIndex < 0 ? 0 : selectedIndex;
    final radius = BorderRadius.circular(height / 2);

    final track = Container(
      height: height,
      decoration: BoxDecoration(
        color: solid
            ? scheme.surfaceContainerLow
            : light
            ? Colors.black.withValues(alpha: 0.05)
            : Colors.white.withValues(alpha: 0.08),
        borderRadius: radius,
        border: Border.all(
          color: Colors.white.withValues(
            alpha: solid ? 0 : (light ? 0.40 : 0.18),
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / segments.length;
          return Stack(
            children: [
              Positioned(
                left: 3,
                top: 3,
                bottom: 3,
                width: itemWidth - 6,
                // Сдвиг, а не left: пилюля едет без пересчёта layout.
                child: AnimatedSlide(
                  duration: AppMotion.duration(context, AppMotion.standard),
                  curve: AppMotion.enter,
                  offset: Offset(index * itemWidth / (itemWidth - 6), 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: light
                          ? Colors.white
                          : scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular((height - 6) / 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final segment in segments)
                    Expanded(
                      child: Semantics(
                        button: true,
                        inMutuallyExclusiveGroup: true,
                        selected: segment.value == selected,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (segment.value == selected) return;
                            HapticFeedback.selectionClick();
                            onChanged(segment.value);
                          },
                          child: Center(
                            // Подпись ужимается под сегмент: на 360 dp и с
                            // крупным шрифтом она вылезала за край.
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _SegmentLabel(
                                  selected: segment.value == selected,
                                  child: segment.label,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return solid || reduced
        ? track
        : ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: LiquidGlassTokens.blurMd,
                sigmaY: LiquidGlassTokens.blurMd,
              ),
              child: track,
            ),
          );
  }
}

class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel({required this.selected, required this.child});

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.onSurface : scheme.onSurfaceVariant;
    return IconTheme(
      data: IconThemeData(color: color, size: 18),
      child: DefaultTextStyle(
        // От темы: голый TextStyle терял шрифт приложения.
        style: Theme.of(context).textTheme.labelLarge!.copyWith(
          fontSize: 13,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: color,
        ),
        child: child,
      ),
    );
  }
}
