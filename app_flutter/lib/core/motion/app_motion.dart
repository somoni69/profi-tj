import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Единая motion-система приложения.
///
/// Решения принимаются по лестнице motion (Emil Kowalski):
/// **частота → цель → инструмент → свойства → кривая/длительность →
/// прерывание → доступность**.
///
/// Правила, зафиксированные здесь:
/// * **Частота.** Навигация, списки и нажатия — десятки раз в день, поэтому
///   движение быстрое и едва заметное ([fast], 150 мс). Редкие события
///   (смена состояния, появление контента) — стандартное движение
///   ([standard], 220 мс). Праздничные моменты — [emphasized], 280 мс.
/// * **Цель.** У каждой анимации есть причина: снять резкий скачок
///   (loading → данные), показать откуда пришёл элемент (пробел контекста),
///   подтвердить действие (отправленное сообщение) или показать смену
///   состояния. Декоративной анимации здесь нет.
/// * **Свойства.** Только `opacity` и `transform` — композитёрные свойства.
///   Анимировать `width`/`height`/`padding` нельзя: это пересчёт layout.
/// * **Кривая.** Вход — всегда ease-out (decelerate): интерфейс не «висит»
///   на старте. Выход — ease-in (accelerate): элемент уходит быстрее, чем
///   приходит. Перемещение — ease-in-out.
/// * **Доступность.** Если в системе включено «уменьшение движения»
///   (`MediaQuery.disableAnimations`), вся анимация отключается: элементы
///   появляются сразу.
class AppMotion {
  const AppMotion._();

  // ── Длительности ─────────────────────────────────────────────────────────

  /// Быстрое движение: переход навигации, нажатие, смена вкладки.
  static const Duration fast = Duration(milliseconds: 150);

  /// Стандартное движение: смена состояния, появление контента, тосты.
  static const Duration standard = Duration(milliseconds: 220);

  /// Акцентное движение: редкие, «праздничные» моменты (первый запуск).
  static const Duration emphasized = Duration(milliseconds: 280);

  /// Длительность одного элемента при каскадном появлении списка.
  static const Duration revealItem = Duration(milliseconds: 180);

  /// Шаг каскада между соседними элементами списка.
  static const Duration staggerStep = Duration(milliseconds: 30);

  /// Сколько первых элементов списка участвуют в каскаде. Длинные списки
  /// не анимируются целиком — это дорого и никто не смотрит на 40-й элемент.
  static const int maxStaggeredItems = 6;

  /// Полная длительность каскадного появления списка.
  static Duration get revealTotal =>
      staggerStep * (maxStaggeredItems - 1) + revealItem;

  // ── Кривые ───────────────────────────────────────────────────────────────

  /// Вход: decelerate. Канонический `--ease-out` — cubic-bezier(0.23, 1, 0.32, 1).
  static const Curve enter = Cubic(0.23, 1, 0.32, 1);

  /// Выход: accelerate. Канонический `--ease-in-out` — cubic-bezier(0.77, 0, 0.175, 1).
  static const Curve exit = Cubic(0.77, 0, 0.175, 1);

  /// Перемещение между точками: ease-in-out.
  static const Curve move = Cubic(0.77, 0, 0.175, 1);

  // ── Свойства (только transform/opacity) ──────────────────────────────────

  /// Сдвиг элемента списка при появлении, px.
  static const double listOffsetPx = 8;

  /// Сдвиг блока при появлении, px.
  static const double blockOffsetPx = 14;

  // ── Доступность ──────────────────────────────────────────────────────────

  /// Пользователь отключил анимации в системе (iOS «Уменьшение движения»,
  /// Android «Remove animations», Windows «Визуальные эффекты»).
  static bool disabled(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// Длительность с учётом системной настройки.
  static Duration duration(BuildContext context, Duration token) =>
      disabled(context) ? Duration.zero : token;
}

/// Появление блока: прозрачность + сдвиг. Только `opacity` и `transform`.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.offsetPx = AppMotion.blockOffsetPx,
    this.duration = AppMotion.standard,
  });

  final Widget child;
  final double offsetPx;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.disabled(context)) return child;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: AppMotion.enter,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, offsetPx * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Отклик на нажатие: карточка чуть «поджимается» под пальцем.
///
/// Только `transform`. [Listener] не участвует в арене жестов, поэтому тап и
/// прокрутка работают как раньше; сдвиг пальца дальше порога отпускает.
class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child});

  final Widget child;

  static const double pressedScale = 0.98;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  Offset? _downAt;

  void _release() {
    if (_downAt != null) setState(() => _downAt = null);
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.disabled(context)) return widget.child;

    return Listener(
      onPointerDown: (event) => setState(() => _downAt = event.position),
      onPointerMove: (event) {
        final start = _downAt;
        if (start != null && (event.position - start).distance > kTouchSlop) {
          _release();
        }
      },
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: AnimatedScale(
        scale: _downAt == null ? 1 : PressableScale.pressedScale,
        duration: AppMotion.fast,
        curve: AppMotion.enter,
        child: widget.child,
      ),
    );
  }
}

/// Плавная смена состояния контента: loading → данные → пусто.
///
/// Оба ребёнка должны иметь разные `key`, иначе перехода не будет.
class AppStateSwitcher extends StatelessWidget {
  const AppStateSwitcher({
    super.key,
    required this.child,
    this.duration = AppMotion.standard,
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.duration(context, duration),
    switchInCurve: AppMotion.enter,
    switchOutCurve: AppMotion.exit,
    transitionBuilder: (child, animation) =>
        FadeTransition(opacity: animation, child: child),
    child: child,
  );
}

/// Список с каскадным появлением элементов.
///
/// Один контроллер на весь список: при прокрутке элементы не перезапускают
/// анимацию (контроллер уже доигран), а длинные списки анимируются только
/// первыми [AppMotion.maxStaggeredItems] элементами.
class RevealList extends StatefulWidget {
  const RevealList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = EdgeInsets.zero,
    this.separatorBuilder,
    this.controller,
    this.physics,
    this.shrinkWrap = false,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsetsGeometry padding;

  /// Если задан — используется `ListView.separated`.
  final IndexedWidgetBuilder? separatorBuilder;

  final ScrollController? controller;
  final ScrollPhysics? physics;
  final bool shrinkWrap;

  @override
  State<RevealList> createState() => _RevealListState();
}

class _RevealListState extends State<RevealList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.revealTotal,
  );

  /// Отключены ли анимации в системе — тогда элементы показываются как есть.
  bool _enabled = true;

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Пользователь отключил анимации в системе — список показываем сразу,
    // без анимационного слоя вообще.
    if (AppMotion.disabled(context)) {
      _enabled = false;
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _reveal(int index, Widget child) {
    if (!_enabled) return child;
    if (index >= AppMotion.maxStaggeredItems) return child;

    final total = AppMotion.revealTotal.inMilliseconds;
    final startMs = index * AppMotion.staggerStep.inMilliseconds;
    final start = (startMs / total).clamp(0.0, 1.0);
    final end = ((startMs + AppMotion.revealItem.inMilliseconds) / total).clamp(
      0.0,
      1.0,
    );

    // drive() вместо CurvedAnimation в build: у результата нет dispose.
    final animation = _controller.drive(
      CurveTween(curve: Interval(start, end, curve: AppMotion.enter)),
    );

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) => Opacity(
        opacity: animation.value,
        child: Transform.translate(
          offset: Offset(0, AppMotion.listOffsetPx * (1 - animation.value)),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget itemBuilder(BuildContext context, int index) {
      return _reveal(index, widget.itemBuilder(context, index));
    }

    final separator = widget.separatorBuilder;

    if (separator != null) {
      return ListView.separated(
        padding: widget.padding,
        controller: widget.controller,
        physics: widget.physics,
        shrinkWrap: widget.shrinkWrap,
        itemCount: widget.itemCount,
        itemBuilder: itemBuilder,
        separatorBuilder: (context, index) => separator(context, index),
      );
    }

    return ListView.builder(
      padding: widget.padding,
      controller: widget.controller,
      physics: widget.physics,
      shrinkWrap: widget.shrinkWrap,
      itemCount: widget.itemCount,
      itemBuilder: itemBuilder,
    );
  }
}
