import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/widgets.dart';

/// Защита окна от лишнего нажатия.
///
/// Человек часто нажимает дважды. Второе нажатие попадало в фон только что
/// открытого окна и закрывало его, а при выборе из списка — проваливалось
/// сквозь уходящее окно и открывало то, что под ним. Поэтому весь экран не
/// принимает касаний, пока длится двойное нажатие после открытия, и пока окно
/// закрывается.
mixin ModalTapGuard<T> on ModalRoute<T> {
  @override
  Iterable<OverlayEntry> createOverlayEntries() => [
    ...super.createOverlayEntries(),
    OverlayEntry(builder: (_) => _TapGuard(closing: () => !isActive)),
  ];
}

class _TapGuard extends StatefulWidget {
  const _TapGuard({required this.closing});

  final ValueGetter<bool> closing;

  @override
  State<_TapGuard> createState() => _TapGuardState();
}

class _TapGuardState extends State<_TapGuard>
    with SingleTickerProviderStateMixin {
  /// Отсчёт от первого кадра окна. Это не движение: «уменьшить анимацию» его не
  /// ускоряет.
  late final AnimationController _opened;

  @override
  void initState() {
    super.initState();
    _opened = AnimationController(
      vsync: this,
      duration: kDoubleTapTimeout,
      animationBehavior: AnimationBehavior.preserve,
    )..forward();
  }

  @override
  void dispose() {
    _opened.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _TapGate(blocked: () => !_opened.isCompleted || widget.closing());
}

class _TapGate extends LeafRenderObjectWidget {
  const _TapGate({required this.blocked});

  final ValueGetter<bool> blocked;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTapGate(blocked);

  @override
  void updateRenderObject(BuildContext context, _RenderTapGate renderObject) =>
      renderObject.blocked = blocked;
}

/// Невидимый слой: решает при самом касании, без перестройки кадра.
class _RenderTapGate extends RenderBox {
  _RenderTapGate(this.blocked);

  ValueGetter<bool> blocked;

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool hitTestSelf(Offset position) => blocked();
}
