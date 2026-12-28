import 'dart:math' as math;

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
/// * **Смена на том же месте.** Когда новое содержимое ложится поверх старого
///   (скелетон → список, вкладка → вкладка), старое гаснет сразу ([leave]),
///   а не разгоняется: иначе два текста просвечивают друг через друга.
/// * **Прерывание.** То, что пользователь может нажать ещё раз на полпути
///   (вкладки), двигает пружина [travel]: новая цель подхватывает текущее
///   место и скорость, без скачка.
/// * **Видимость.** Появление начинается, когда экран видно: под заставкой и в
///   скрытой вкладке `TickerMode` выключен, и движение ждёт, а не доигрывает
///   впустую.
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

  /// Открытие экрана. Сдвиг идёт на четверть ширины, 220 мс для него резки.
  static const Duration page = Duration(milliseconds: 300);

  /// Возврат назад: пользователь уже знает, куда вернётся.
  static const Duration pageBack = Duration(milliseconds: 240);

  /// Длительность одного элемента при каскадном появлении списка.
  static const Duration revealItem = Duration(milliseconds: 180);

  /// Шаг каскада между соседними элементами списка.
  static const Duration staggerStep = Duration(milliseconds: 20);

  /// Сколько первых элементов списка участвуют в каскаде — один экран.
  /// Длинные списки не анимируются целиком: это дорого и никто не смотрит на
  /// 40-й элемент. Меньше экрана тоже нельзя: нижние карточки появлялись
  /// раньше верхних.
  static const int maxStaggeredItems = 12;

  /// Сколько элементов идут друг за другом; остальные приходят вместе с
  /// последним, чтобы каскад не растягивался.
  static const int maxStaggerSteps = 5;

  /// Полная длительность каскадного появления списка.
  static Duration get revealTotal =>
      staggerStep * maxStaggerSteps + revealItem;

  // ── Кривые ───────────────────────────────────────────────────────────────

  /// Вход: decelerate. Канонический `--ease-out` — cubic-bezier(0.23, 1, 0.32, 1).
  static const Curve enter = Cubic(0.23, 1, 0.32, 1);

  /// Выход: accelerate. Канонический `--ease-in-out` — cubic-bezier(0.77, 0, 0.175, 1).
  static const Curve exit = Cubic(0.77, 0, 0.175, 1);

  /// Перемещение между точками: ease-in-out.
  static const Curve move = Cubic(0.77, 0, 0.175, 1);

  /// Уход из-под нового содержимого: почти вся прозрачность — в начале.
  /// Кривая для обратного хода (`reverseCurve`, `switchOutCurve`).
  static final Curve leave = enter.flipped;

  /// Переезд к новой цели, который можно прервать: пружина без отскока.
  static final SpringDescription travel =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 320),
      );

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

/// Одноразовое появление: запускается, когда экран впервые видно.
///
/// Смена темы, языка или возврат на вкладку его не повторяют.
mixin _EntranceMixin<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  AnimationController get entrance;

  bool _entranceStarted = false;

  /// Показать сразу, без движения (уже появлялось раньше).
  bool get skipEntrance => false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.disabled(context)) {
      _entranceStarted = true;
      entrance.value = 1;
      return;
    }
    if (_entranceStarted || !TickerMode.valuesOf(context).enabled) return;
    _entranceStarted = true;
    if (skipEntrance) {
      entrance.value = 1;
    } else {
      entrance.forward();
    }
  }
}

/// Появление блока: прозрачность + сдвиг. Только `opacity` и `transform`.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.offsetPx = AppMotion.blockOffsetPx,
    this.duration = AppMotion.standard,
    this.onceId,
  });

  final Widget child;
  final double offsetPx;
  final Duration duration;

  /// Задан — появление одно на экран: строка списка с этим id не переигрывает
  /// его после прокрутки и обновления, а новая строка появляется с движением.
  final Object? onceId;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin, _EntranceMixin {
  @override
  late final AnimationController entrance = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  bool get skipEntrance {
    final id = widget.onceId;
    final storage = id == null ? null : PageStorage.maybeOf(context);
    if (storage == null) return false;
    final key = ('fade_slide_in', id);
    if (storage.readState(context, identifier: key) == true) return true;
    storage.writeState(context, true, identifier: key);
    return false;
  }

  @override
  void dispose() {
    entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.disabled(context)) return widget.child;

    return AnimatedBuilder(
      animation: entrance,
      child: widget.child,
      builder: (context, child) {
        final t = AppMotion.enter.transform(entrance.value);
        // Сдвиг снаружи: [Opacity] держит содержимое готовым слоем, и кадр
        // двигает слой, а не рисует содержимое заново.
        return Transform.translate(
          offset: Offset(0, widget.offsetPx * (1 - t)),
          child: Opacity(opacity: t, child: child),
        );
      },
    );
  }
}

/// Отклик на нажатие: карточка или кнопка «поджимается» под пальцем.
///
/// Только `transform`. [Listener] не участвует в арене жестов, поэтому тап и
/// прокрутка работают как раньше; сдвиг пальца дальше порога отпускает.
/// Короткий тап дожимается до конца: раньше он проходил незаметно. Первые
/// миллисекунды покоя — чтобы список не дрожал в начале прокрутки.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.scale = pressedScale,
    this.enabled = true,
  });

  final Widget child;
  final double scale;
  final bool enabled;

  static const double pressedScale = 0.97;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    reverseDuration: AppMotion.standard,
  )..addStatusListener(_onStatus);

  late final CurvedAnimation _press = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.3, 1, curve: AppMotion.enter),
    reverseCurve: AppMotion.leave,
  );

  Offset? _downAt;

  @override
  void dispose() {
    _press.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    // Палец убрали раньше, чем карточка дожалась.
    if (status == AnimationStatus.completed && _downAt == null) {
      _controller.reverse();
    }
  }

  void _down(PointerDownEvent event) {
    if (!widget.enabled || !PressClaim._claim(event.pointer)) return;
    _downAt = event.position;
    _controller.forward();
  }

  void _move(PointerMoveEvent event) {
    final start = _downAt;
    if (start != null && (event.position - start).distance > kTouchSlop) {
      _cancel();
    }
  }

  void _up() {
    if (_downAt == null) return;
    _downAt = null;
    if (_controller.isCompleted) _controller.reverse();
  }

  void _cancel() {
    if (_downAt == null) return;
    _downAt = null;
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.disabled(context)) return widget.child;

    return Listener(
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: (_) => _up(),
      onPointerCancel: (_) => _cancel(),
      child: ScaleTransition(
        scale: Tween<double>(begin: 1, end: widget.scale).animate(_press),
        child: widget.child,
      ),
    );
  }
}

/// Забирает нажатие себе: [PressableScale] снаружи на него не отзывается.
///
/// Без этого нажатие «Откликнуться» поджимало всю карточку заказа, будто
/// открывают её.
class PressClaim extends StatelessWidget {
  const PressClaim({super.key, this.child});

  final Widget? child;

  /// Событие идёт от внутреннего виджета к внешнему, номера касаний не
  /// повторяются — достаточно помнить последний.
  static int? _claimed;

  static bool _claim(int pointer) {
    if (_claimed == pointer) return false;
    _claimed = pointer;
    return true;
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (event) => _claim(event.pointer),
    child: child,
  );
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
    reverseDuration: AppMotion.duration(context, AppMotion.fast),
    switchInCurve: AppMotion.enter,
    switchOutCurve: AppMotion.leave,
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
    with SingleTickerProviderStateMixin, _EntranceMixin {
  @override
  late final AnimationController entrance = AnimationController(
    vsync: this,
    duration: AppMotion.revealTotal,
  );

  @override
  void dispose() {
    entrance.dispose();
    super.dispose();
  }

  Widget _reveal(int index, Widget child) {
    // Анимации отключены в системе — без анимационного слоя вообще.
    if (AppMotion.disabled(context)) return child;
    if (index >= AppMotion.maxStaggeredItems) return child;

    final total = AppMotion.revealTotal.inMilliseconds;
    final step = math.min(index, AppMotion.maxStaggerSteps);
    final startMs = step * AppMotion.staggerStep.inMilliseconds;
    final start = (startMs / total).clamp(0.0, 1.0);
    final end = ((startMs + AppMotion.revealItem.inMilliseconds) / total).clamp(
      0.0,
      1.0,
    );

    // drive() вместо CurvedAnimation в build: у результата нет dispose.
    final animation = entrance.drive(
      CurveTween(curve: Interval(start, end, curve: AppMotion.enter)),
    );

    return AnimatedBuilder(
      animation: animation,
      child: child,
      // Порядок — как в [FadeSlideIn]: карточка в пути не перерисовывается.
      builder: (context, child) => Transform.translate(
        offset: Offset(0, AppMotion.listOffsetPx * (1 - animation.value)),
        child: Opacity(opacity: animation.value, child: child),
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
