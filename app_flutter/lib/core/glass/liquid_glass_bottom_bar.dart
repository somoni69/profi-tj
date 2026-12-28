import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/app_motion.dart';
import 'liquid_glass_surface.dart';
import 'liquid_glass_tokens.dart';

class LiquidTabItem {
  const LiquidTabItem({
    required this.icon,
    this.activeIcon,
    required this.title,
  });

  final IconData icon;
  final IconData? activeIcon;
  final String title;
}

/// Плавающая стеклянная капсула с expanding label: активная вкладка —
/// мягкая felt-pill, раскрывающаяся вместе с подписью; остальные — иконки.
/// Без линзы и drag-скраба: меньше перерисовок, плавнее на слабых GPU.
class LiquidGlassSplitBottomBar extends StatefulWidget {
  const LiquidGlassSplitBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.items,
    this.onActionPressed,
    this.actionIcon = Icons.add,
    this.actionLabel,
  }) : assert(items.length >= 2, 'Нужно хотя бы две вкладки.');

  /// Геометрия плавающей капсулы. Используется и для подъёма контента/FAB.
  static const double barHeight = 64;
  static const double barMargin = 12;

  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final List<LiquidTabItem> items;
  final VoidCallback? onActionPressed;
  final IconData actionIcon;

  /// Подпись кнопки действия для скринридера.
  final String? actionLabel;

  @override
  State<LiquidGlassSplitBottomBar> createState() =>
      _LiquidGlassSplitBottomBarState();
}

class _LiquidGlassSplitBottomBarState extends State<LiquidGlassSplitBottomBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _actionScale = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    lowerBound: 0.92,
    upperBound: 1,
    value: 1,
  );

  @override
  void dispose() {
    _actionScale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduced = LiquidGlassQuality.reducedOf(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          16,
          0,
          16,
          LiquidGlassSplitBottomBar.barMargin,
        ),
        child: SizedBox(
          height: LiquidGlassSplitBottomBar.barHeight,
          child: Row(
            children: [
              Expanded(
                child: LiquidGlassSurface(
                  // Как AppBar: на слабых GPU (reduced) плавающая панель
                  // не blur-ит скролл под собой каждый кадр — только заливка.
                  // Без blur она сплошная: иначе текст списка читается сквозь
                  // панель и спорит с вкладками.
                  sigma: reduced ? 0 : LiquidGlassTokens.blurMd,
                  tint: reduced
                      ? LiquidGlassTokens.fill(scheme, solid: true)
                      : null,
                  borderRadius: BorderRadius.circular(
                    LiquidGlassSplitBottomBar.barHeight / 2,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 7,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final count = widget.items.length;
                      const compact = 44.0;
                      final expanded =
                          (constraints.maxWidth - compact * (count - 1)).clamp(
                            compact,
                            double.infinity,
                          );
                      final duration = AppMotion.duration(
                        context,
                        AppMotion.standard,
                      );
                      return Row(
                        children: [
                          for (var i = 0; i < count; i++)
                            AnimatedContainer(
                              duration: duration,
                              curve: AppMotion.enter,
                              width: i == widget.selectedIndex
                                  ? expanded
                                  : compact,
                              child: _TabSlot(
                                key: Key('nav_tab_$i'),
                                item: widget.items[i],
                                active: i == widget.selectedIndex,
                                width: i == widget.selectedIndex
                                    ? expanded
                                    : compact,
                                onTap: () {
                                  if (i != widget.selectedIndex) {
                                    HapticFeedback.selectionClick();
                                    widget.onTabSelected(i);
                                  }
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              if (widget.onActionPressed != null) ...[
                const SizedBox(width: 8),
                _ActionButton(
                  icon: widget.actionIcon,
                  label: widget.actionLabel,
                  scale: _actionScale,
                  onPressed: widget.onActionPressed!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Вкладка: неактивная — иконка в круге, активная — felt-pill на всю ширину
/// слота с иконкой и раскрывающейся подписью. Ширину слота анимирует родитель.
class _TabSlot extends StatelessWidget {
  const _TabSlot({
    super.key,
    required this.item,
    required this.active,
    required this.width,
    required this.onTap,
  });

  final LiquidTabItem item;
  final bool active;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotion.duration(context, AppMotion.standard);
    final pillHeight = LiquidGlassSplitBottomBar.barHeight - 14;
    final color = active ? scheme.primary : scheme.onSurfaceVariant;
    // Слот минус внешние поля (4) и иконка (22).
    final labelMax = (width - 26).clamp(0.0, double.infinity);

    return Semantics(
      button: true,
      selected: active,
      label: item.title,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: AnimatedContainer(
            duration: duration,
            curve: AppMotion.enter,
            clipBehavior: Clip.antiAlias,
            height: pillHeight,
            decoration: BoxDecoration(
              color: active ? scheme.primaryContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(pillHeight / 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  active && item.activeIcon != null
                      ? item.activeIcon!
                      : item.icon,
                  size: 22,
                  color: color,
                ),
                AnimatedSize(
                  duration: duration,
                  curve: AppMotion.enter,
                  alignment: Alignment.centerLeft,
                  child: active
                      ? ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: labelMax),
                          child: Padding(
                            padding: const EdgeInsets.only(left: 6, right: 4),
                            child: Text(
                              item.title,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.fade,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: scheme.primary,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Главное действие рядом с панелью: сплошной круг в цвете primary, той же
/// высоты, что и капсула.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.scale,
    required this.onPressed,
  });

  final IconData icon;
  final String? label;
  final AnimationController scale;
  final VoidCallback onPressed;

  void _press() {
    HapticFeedback.lightImpact();
    onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: _press,
      child: GestureDetector(
        key: const Key('nav_action'),
        onTapDown: (_) => scale.reverse(),
        onTapUp: (_) {
          scale.forward();
          _press();
        },
        onTapCancel: scale.forward,
        child: ScaleTransition(
          scale: scale,
          child: Container(
            width: LiquidGlassSplitBottomBar.barHeight,
            height: LiquidGlassSplitBottomBar.barHeight,
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
              // Ободок отделяет кнопку от красных элементов списка под ней.
              border: Border.all(
                color: LiquidGlassTokens.fill(scheme, solid: true),
                width: 3,
              ),
              boxShadow: LiquidGlassTokens.depth(scheme.primary),
            ),
            child: Icon(icon, color: scheme.onPrimary, size: 28),
          ),
        ),
      ),
    );
  }
}
