import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../motion/app_motion.dart';
import '../widgets/unread_dot.dart';
import 'liquid_glass_surface.dart';
import 'liquid_glass_tokens.dart';

class LiquidTabItem {
  const LiquidTabItem({
    required this.icon,
    this.activeIcon,
    required this.title,
    this.unreadLabel,
  });

  final IconData icon;
  final IconData? activeIcon;
  final String title;

  /// Задан — на вкладке есть непрочитанное: у иконки точка, а скринридер
  /// читает этот текст после названия.
  final String? unreadLabel;
}

/// Плавающая стеклянная капсула с expanding label: активная вкладка —
/// мягкая felt-pill с подписью; остальные — иконки.
///
/// При смене вкладки пилюля переезжает к новой, иконки расступаются. Размеры
/// при этом не меняются: всё движение — сдвиг и прозрачность внутри [Flow],
/// без пересчёта layout на каждом кадре.
class LiquidGlassSplitBottomBar extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduced = LiquidGlassQuality.reducedOf(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, barMargin),
        child: SizedBox(
          height: barHeight,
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
                  borderRadius: BorderRadius.circular(barHeight / 2),
                  child: _Tabs(
                    items: items,
                    selectedIndex: selectedIndex,
                    onTabSelected: onTabSelected,
                  ),
                ),
              ),
              if (onActionPressed != null) ...[
                const SizedBox(width: 8),
                _ActionButton(
                  icon: actionIcon,
                  label: actionLabel,
                  onPressed: onActionPressed!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Tabs extends StatefulWidget {
  const _Tabs({
    required this.items,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  final List<LiquidTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> with SingleTickerProviderStateMixin {
  static const _padding = EdgeInsets.symmetric(horizontal: 6, vertical: 7);

  /// Место пилюли в номерах вкладок: 0 — у первой, 1.5 — между второй и
  /// третьей.
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.selectedIndex.toDouble(),
  )..addStatusListener(_onStatus);

  /// Вкладки, с подписями которых идёт переезд. Подписи вкладок, мимо которых
  /// пилюля проезжает, не показываем: они бы мелькали.
  late Set<int> _labelled = {widget.selectedIndex};

  bool _moving = false;

  @override
  void didUpdateWidget(_Tabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = widget.selectedIndex;
    if (oldWidget.selectedIndex == target) return;
    if (AppMotion.disabled(context)) {
      _position.value = target.toDouble();
      _settle();
      return;
    }
    _moving = true;
    _labelled = {..._labelled, target};
    // Нажали ещё раз на полпути — пружина продолжает с того же места и с той
    // же скоростью.
    _position.animateWith(
      SpringSimulation(
        AppMotion.travel,
        _position.value,
        target.toDouble(),
        _position.velocity,
        snapToEnd: true,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.disabled(context) && _moving) {
      _position.value = widget.selectedIndex.toDouble();
      _settle();
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) setState(_settle);
  }

  void _settle() {
    _moving = false;
    _labelled = {widget.selectedIndex};
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (index == widget.selectedIndex) return;
    HapticFeedback.selectionClick();
    widget.onTabSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = widget.items;
    return LayoutBuilder(
      builder: (context, constraints) {
        final geometry = _TabsGeometry(
          size: _padding.deflateSize(constraints.biggest),
          count: items.length,
        );
        // Нажимается вся высота капсулы, а соседние вкладки — шириной 48: место
        // берут у пилюли, она и так выбрана.
        final zone = math.min(
          48.0,
          _padding.left / (items.length - 1) + geometry.compact + 3,
        );
        final wideZone = constraints.maxWidth - zone * (items.length - 1);
        // Подписи нужны все только в пути: по их ширине иконка встаёт на
        // место внутри пилюли.
        final labels = [
          for (var i = 0; i < items.length; i++)
            if (_moving || i == widget.selectedIndex) i,
        ];
        final unread = [
          for (var i = 0; i < items.length; i++)
            if (items[i].unreadLabel != null) i,
        ];
        return Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: _padding,
              child: ExcludeSemantics(
                // Flow сам кладёт каждую часть на свой слой: пилюля едет, а
                // иконки и подписи не рисуются заново на каждом кадре.
                child: Flow(
                  delegate: _TabsFlow(
                    position: _position,
                    geometry: geometry,
                    labels: labels,
                    labelled: _labelled,
                    unread: unread,
                  ),
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(
                          (LiquidGlassSplitBottomBar.barHeight - 14) / 2,
                        ),
                      ),
                    ),
                    for (final item in items) ...[
                      Icon(
                        item.icon,
                        size: _TabsGeometry.icon,
                        color: scheme.onSurfaceVariant,
                      ),
                      Icon(
                        item.activeIcon ?? item.icon,
                        size: _TabsGeometry.icon,
                        color: scheme.primary,
                      ),
                    ],
                    for (final i in labels)
                      _TabLabel(items[i].title, color: scheme.primary),
                    for (final _ in unread) const UnreadDot(),
                  ],
                ),
              ),
            ),
            // Нажатия — в готовой раскладке: вкладка отзывается там, где она
            // окажется, даже если пилюля ещё едет.
            Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  SizedBox(
                    width: i == widget.selectedIndex ? wideZone : zone,
                    height: constraints.maxHeight,
                    child: Semantics(
                      key: Key('nav_tab_$i'),
                      button: true,
                      selected: i == widget.selectedIndex,
                      label: [items[i].title, ?items[i].unreadLabel].join(', '),
                      onTap: () => _select(i),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        excludeFromSemantics: true,
                        onTap: () => _select(i),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Подпись активной вкладки. Крупный шрифт и длинное слово ужимаются под
/// пилюлю, а не обрезаются по краю.
class _TabLabel extends StatelessWidget {
  const _TabLabel(this.title, {required this.color});

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Padding(
      padding: const EdgeInsets.only(left: 6, right: 4),
      child: Text(
        title,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
          letterSpacing: -0.2,
        ),
      ),
    ),
  );
}

/// Размеры вкладок. Активная занимает всё, что осталось от остальных, поэтому
/// ширина пилюли постоянна и при смене вкладки меняется только её место.
@immutable
class _TabsGeometry {
  _TabsGeometry({required this.size, required this.count})
    : compact = math.min(
        44,
        // На экране 320 dp соседние вкладки чуть теснятся ради подписи.
        math.max(36, (size.width - _minExpanded) / (count - 1)),
      );

  static const double icon = 22;
  static const double _gap = 2;
  static const double _minExpanded = 84;

  final Size size;
  final int count;

  /// Ширина неактивной вкладки.
  final double compact;

  double get expanded => math.max(compact, size.width - compact * (count - 1));

  double get pillWidth => expanded - _gap * 2;
  double get pillHeight =>
      math.min(size.height, LiquidGlassSplitBottomBar.barHeight - 14);
  double get labelMax => math.max(0, pillWidth - icon);

  double pillX(double position) => position * compact + _gap;

  /// Левый край иконки [index], когда пилюля стоит в [position].
  double iconX(int index, double position, double labelWidth) {
    final active = index * compact + _gap + (pillWidth - icon - labelWidth) / 2;
    final distance = (position - index).clamp(-1.0, 1.0);
    final rest =
        (distance > 0 ? index * compact : expanded + (index - 1) * compact) +
        (compact - icon) / 2;
    return active + (rest - active) * distance.abs();
  }

  @override
  bool operator ==(Object other) =>
      other is _TabsGeometry && other.size == size && other.count == count;

  @override
  int get hashCode => Object.hash(size, count);
}

/// Дети: пилюля, пары иконок (обычная, активная), подписи [labels], точки
/// вкладок [unread].
class _TabsFlow extends FlowDelegate {
  _TabsFlow({
    required this.position,
    required this.geometry,
    required this.labels,
    required this.labelled,
    required this.unread,
  }) : super(repaint: position);

  final Animation<double> position;
  final _TabsGeometry geometry;
  final List<int> labels;
  final Set<int> labelled;
  final List<int> unread;

  int get _firstLabel => 1 + geometry.count * 2;
  int get _firstDot => _firstLabel + labels.length;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) {
    if (i == 0) {
      return BoxConstraints.tightFor(
        width: geometry.pillWidth,
        height: geometry.pillHeight,
      );
    }
    if (i < _firstLabel || i >= _firstDot) return const BoxConstraints();
    return BoxConstraints(
      maxWidth: geometry.labelMax,
      maxHeight: geometry.size.height,
    );
  }

  @override
  void paintChildren(FlowPaintingContext context) {
    final place = position.value;

    void paint(int child, double x, double opacity) {
      if (opacity <= 0) return;
      final height = context.getChildSize(child)!.height;
      context.paintChild(
        child,
        transform: Matrix4.translationValues(
          x,
          (context.size.height - height) / 2,
          0,
        ),
        opacity: math.min(1, opacity),
      );
    }

    paint(0, geometry.pillX(place), 1);

    for (var i = 0; i < geometry.count; i++) {
      final slot = labels.indexOf(i);
      final label = slot < 0 ? null : _firstLabel + slot;
      final x = geometry.iconX(
        i,
        place,
        label == null ? 0 : context.getChildSize(label)!.width,
      );
      final active = 1 - math.min(1.0, (place - i).abs());
      // Обе иконки в середине пути видны целиком: полупрозрачная пара
      // выглядела бы провалом.
      paint(1 + i * 2, x, (1 - active) * 2);
      paint(2 + i * 2, x, active * 2);
      if (label != null && labelled.contains(i)) {
        // Подпись уходит раньше, чем на её место встанет соседняя иконка.
        paint(label, x + _TabsGeometry.icon, active * 2 - 1);
      }
      final dot = unread.indexOf(i);
      if (dot >= 0) {
        // Едет вместе с иконкой, у её правого верхнего угла.
        context.paintChild(
          _firstDot + dot,
          transform: Matrix4.translationValues(
            x + _TabsGeometry.icon - UnreadDot.size * 0.75,
            (context.size.height - _TabsGeometry.icon) / 2 -
                UnreadDot.size * 0.25,
            0,
          ),
        );
      }
    }
  }

  @override
  bool shouldRelayout(_TabsFlow oldDelegate) =>
      geometry != oldDelegate.geometry;

  @override
  bool shouldRepaint(_TabsFlow oldDelegate) =>
      position != oldDelegate.position ||
      geometry != oldDelegate.geometry ||
      !listEquals(labels, oldDelegate.labels) ||
      !setEquals(labelled, oldDelegate.labelled) ||
      !listEquals(unread, oldDelegate.unread);
}

/// Главное действие рядом с панелью: сплошной круг в цвете primary, той же
/// высоты, что и капсула.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String? label;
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
        onTap: _press,
        child: PressableScale(
          scale: 0.92,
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
