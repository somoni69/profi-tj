import 'package:flutter/material.dart';

import 'app_motion.dart';

/// Содержимое вкладок нижней панели: все живут одновременно, видна одна.
///
/// Новая вкладка подъезжает с той стороны, куда едет пилюля в панели, прежняя
/// под ней быстро гаснет. Спрятанные вкладки не рисуются и не анимируются.
class TabSwitcher extends StatefulWidget {
  const TabSwitcher({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  /// Сдвиг новой вкладки в начале, px.
  static const double shiftPx = 24;

  @override
  State<TabSwitcher> createState() => _TabSwitcherState();
}

class _TabSwitcherState extends State<TabSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
    value: 1,
  )..addStatusListener(_onStatus);

  /// С чего началось текущее переключение: видимость и сдвиг каждой видимой
  /// вкладки. Нажали на полпути — новое продолжает с того же кадра.
  late Map<int, ({double opacity, double shift})> _from = {
    widget.index: (opacity: 1, shift: 0),
  };

  @override
  void didUpdateWidget(TabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.index;
    if (oldWidget.index == next) return;
    if (AppMotion.disabled(context)) {
      _from = {next: (opacity: 1, shift: 0)};
      _controller.value = 1;
      return;
    }
    final direction = next > oldWidget.index ? 1.0 : -1.0;
    _from = {
      for (final i in _from.keys) i: _frame(i, oldWidget.index),
      if (!_from.containsKey(next))
        next: (opacity: 0, shift: TabSwitcher.shiftPx * direction),
    };
    _controller.forward(from: 0);
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    setState(() => _from = {widget.index: (opacity: 1, shift: 0)});
  }

  ({double opacity, double shift}) _frame(int i, int current) {
    final start = _from[i]!;
    final t = _controller.value;
    if (i == current) {
      final entered = AppMotion.enter.transform(t);
      return (
        opacity: start.opacity + (1 - start.opacity) * entered,
        shift: start.shift * (1 - entered),
      );
    }
    // Прежняя вкладка уходит за первую половину пути и стоит на месте.
    final left = AppMotion.enter.transform((t * 2).clamp(0, 1));
    return (opacity: start.opacity * (1 - left), shift: start.shift);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      for (var i = 0; i < widget.children.length; i++)
        Offstage(
          offstage: !_from.containsKey(i),
          child: TickerMode(
            enabled: i == widget.index,
            child: IgnorePointer(
              ignoring: i != widget.index,
              child: AnimatedBuilder(
                animation: _controller,
                child: widget.children[i],
                builder: (context, child) {
                  final frame = _from.containsKey(i)
                      ? _frame(i, widget.index)
                      : (opacity: 1.0, shift: 0.0);
                  return Opacity(
                    opacity: frame.opacity,
                    child: Transform.translate(
                      offset: Offset(frame.shift, 0),
                      child: child,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
    ],
  );
}
