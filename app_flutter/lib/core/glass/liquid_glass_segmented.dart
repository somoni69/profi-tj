import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/app_motion.dart';
import 'liquid_glass_tokens.dart';

/// Скользящая капсула. Желоб стеклянный, сама пилюля сплошная.
class LiquidGlassSegment<T> {
  const LiquidGlassSegment({
    required this.value,
    required this.title,
    this.icon,
  });

  final T value;
  final String title;
  final IconData? icon;
}

/// Подписи не помещаются в ряд (крупный шрифт, длинный таджикский перевод) —
/// варианты встают столбиком, каждый строкой в полный размер. Раньше подпись
/// ужималась, и при шрифте 1.5 её было не прочитать.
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

  static const double _iconSize = 18;
  static const double _iconGap = 4;
  static const double _labelPadding = 8;

  /// Зона нажатия по нормам Android. Сам желоб тоньше: выше и ниже него
  /// нажатие тоже срабатывает.
  static const double _minTap = 48;

  /// Насколько подпись может ужаться, прежде чем варианты встанут столбиком.
  static const double _maxShrink = 0.92;

  static TextStyle _style(BuildContext context) =>
      // От темы: голый TextStyle терял шрифт приложения.
      Theme.of(context).textTheme.labelLarge!.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
      );

  /// Размер самой крупной подписи без ужатия.
  Size _labelSize(BuildContext context) {
    var width = 0.0;
    var lineHeight = 0.0;
    for (final segment in segments) {
      final painter = TextPainter(
        text: TextSpan(text: segment.title, style: _style(context)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final icon = segment.icon == null ? 0 : _iconSize + _iconGap;
      width = math.max(width, painter.width + icon + _labelPadding * 2);
      lineHeight = math.max(lineHeight, painter.height);
      painter.dispose();
    }
    return Size(width, lineHeight);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final label = _labelSize(context);
      final itemWidth = constraints.maxWidth / segments.length;
      final stacked = label.width * _maxShrink > itemWidth;
      final count = segments.length;
      final row = stacked ? math.max(_minTap, label.height + 16) : height;
      final trackHeight = stacked ? row * count : height;
      final tapHeight = math.max(_minTap, row);
      final selectedIndex = segments.indexWhere((s) => s.value == selected);

      return SizedBox(
        height: stacked ? trackHeight : tapHeight,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              height: trackHeight,
              width: double.infinity,
              child: _track(
                context,
                index: math.max(0, selectedIndex),
                // Рамка желоба — по пикселю с краёв.
                item: Size(
                  (constraints.maxWidth - 2) / (stacked ? 1 : count),
                  row,
                ),
                stacked: stacked,
              ),
            ),
            Positioned.fill(
              child: Flex(
                direction: stacked ? Axis.vertical : Axis.horizontal,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final segment in segments)
                    Expanded(child: _segment(context, segment)),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _track(
    BuildContext context, {
    required int index,
    required Size item,
    required bool stacked,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final light = scheme.brightness == Brightness.light;
    final solid = LiquidGlassTokens.reduceTransparency(context);
    final reduced = LiquidGlassQuality.reducedOf(context);
    final radius = BorderRadius.circular(
      stacked ? item.height / 2 : height / 2,
    );
    const inset = 3.0;
    final pill = Size(item.width - inset * 2, item.height - inset * 2 - 2);

    final track = Container(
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
      child: Stack(
        children: [
          Positioned(
            left: inset,
            top: inset,
            width: pill.width,
            height: pill.height,
            // Сдвиг, а не left: пилюля едет без пересчёта layout.
            child: AnimatedSlide(
              duration: AppMotion.duration(context, AppMotion.standard),
              curve: AppMotion.enter,
              offset: stacked
                  ? Offset(0, index * item.height / pill.height)
                  : Offset(index * item.width / pill.width, 0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: light ? Colors.white : scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(pill.height / 2),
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
        ],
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

  Widget _segment(BuildContext context, LiquidGlassSegment<T> segment) {
    final scheme = Theme.of(context).colorScheme;
    final active = segment.value == selected;
    final color = active ? scheme.onSurface : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (active) return;
          HapticFeedback.selectionClick();
          onChanged(segment.value);
        },
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _labelPadding),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (segment.icon != null) ...[
                    Icon(segment.icon, color: color, size: _iconSize),
                    const SizedBox(width: _iconGap),
                  ],
                  Text(
                    segment.title,
                    style: _style(context).copyWith(
                      color: color,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
