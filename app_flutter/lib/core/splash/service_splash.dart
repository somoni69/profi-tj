import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../motion/app_motion.dart';
import '../theme/app_theme.dart';

/// Заставка холодного старта поверх приложения.
///
/// Красный круг заливает экран из-под системного логотипа, из знака
/// разлетаются услуги, собираются обратно, и знак раскрывается в полный
/// логотип. Затем экран открывается кругом из центра.
///
/// Показ один за запуск, поэтому движение длиннее обычных токенов
/// [AppMotion]. Приложение грузится под заставкой, тап её пропускает,
/// при системном «уменьшении движения» её нет вовсе.
class ServiceSplash extends StatefulWidget {
  const ServiceSplash({super.key, required this.ready, required this.child});

  /// Сессия прочитана: под заставкой уже нужный экран, можно открывать.
  final bool ready;

  final Widget child;

  static const Duration introDuration = Duration(milliseconds: 2350);
  static const Duration exitDuration = Duration(milliseconds: 420);

  /// Экран закрыт только заставкой. Тикеры под ней выключены, как на спрятанной
  /// вкладке, но с экрана никто не уходил.
  static bool coversOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SplashCover>()?.covers ??
      false;

  @override
  State<ServiceSplash> createState() => _ServiceSplashState();
}

class _ServiceSplashState extends State<ServiceSplash>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _exit;

  /// Экран под заставкой не рисуется: его никто не видит, а дешёвому
  /// телефону он стоил второго полного экрана на каждом кадре. Рисуем его за
  /// [_paintLead] до открытия, когда на заставке уже ничего не движется:
  /// первый кадр открытия и без того тяжёлый.
  late final _Track _screenPainted;
  static const double _paintLead = 70;

  bool _started = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: ServiceSplash.introDuration,
    )..addStatusListener(_onIntroStatus);
    final shownFrom = ServiceSplash.introDuration.inMilliseconds - _paintLead;
    _screenPainted = _Track(_intro, (ms) => ms >= shownFrom ? 1 : 0);
    _exit = AnimationController(
      vsync: this,
      duration: ServiceSplash.exitDuration,
    )..addStatusListener(_onExitStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Один раз: смена темы или языка не должна запускать заставку снова.
    if (_started) return;
    _started = true;
    if (AppMotion.disabled(context)) {
      _done = true;
    } else {
      _intro.forward();
    }
  }

  @override
  void didUpdateWidget(ServiceSplash oldWidget) {
    super.didUpdateWidget(oldWidget);
    _openIfReady();
  }

  @override
  void dispose() {
    _screenPainted.dispose();
    _intro.dispose();
    _exit.dispose();
    super.dispose();
  }

  void _onIntroStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    // Сессия ещё читается — на заставке появляется ожидание.
    if (!widget.ready) setState(() {});
    _openIfReady();
  }

  void _onExitStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) setState(() => _done = true);
  }

  void _openIfReady() {
    if (_done || !widget.ready || !_intro.isCompleted) return;
    if (!_exit.isDismissed) return;
    _exit.forward();
    // Экран под заставкой оживает вместе с её открытием.
    setState(() {});
  }

  void _skip() {
    if (!_intro.isCompleted) _intro.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    final open = _done || !_exit.isDismissed;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Под непрозрачной заставкой ничего не двигаем: пульс скелетона отнимал
        // бы кадры у неё, а появление экрана прошло бы невидимым.
        _SplashCover(
          covers: !open,
          child: ValueListenableBuilder<double>(
            valueListenable: _screenPainted,
            child: TickerMode(enabled: open, child: widget.child),
            builder: (context, painted, child) =>
                _PaintGate(painted: open || painted == 1, child: child),
          ),
        ),
        if (!_done)
          BlockSemantics(
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.light,
              child: GestureDetector(
                key: const Key('service_splash'),
                behavior: HitTestBehavior.opaque,
                onTap: _skip,
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _exit,
                    // Собирается один раз: кадр двигает готовые части.
                    child: RepaintBoundary(
                      child: _SplashScene(
                        intro: _intro,
                        waiting: _intro.isCompleted && !widget.ready,
                      ),
                    ),
                    builder: (context, scene) => ClipPath(
                      clipBehavior: _exit.isDismissed
                          ? Clip.none
                          : Clip.antiAlias,
                      clipper: _HoleClipper(
                        Curves.easeInOutCubic.transform(_exit.value),
                      ),
                      child: scene,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SplashCover extends InheritedWidget {
  const _SplashCover({required this.covers, required super.child});

  final bool covers;

  @override
  bool updateShouldNotify(_SplashCover oldWidget) => covers != oldWidget.covers;
}

/// Пропускает рисование экрана, пока его целиком закрывает заставка.
class _PaintGate extends SingleChildRenderObjectWidget {
  const _PaintGate({required this.painted, super.child});

  final bool painted;

  @override
  _RenderPaintGate createRenderObject(BuildContext context) =>
      _RenderPaintGate(painted);

  @override
  void updateRenderObject(BuildContext context, _RenderPaintGate renderObject) {
    renderObject.painted = painted;
  }
}

class _RenderPaintGate extends RenderProxyBox {
  _RenderPaintGate(this._painted);

  bool _painted;
  set painted(bool value) {
    if (value == _painted) return;
    _painted = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_painted) super.paint(context, offset);
  }
}

/// Доля отрезка [from]..[to] (мс), пройденная к моменту [ms].
double _seg(double ms, double from, double to, [Curve curve = Curves.linear]) =>
    curve.transform(((ms - from) / (to - from)).clamp(0.0, 1.0));

double _msOf(Animation<double> intro) =>
    intro.value * ServiceSplash.introDuration.inMilliseconds;

/// Число из времени заставки, которое сообщает только о переменах: часть
/// сцены, стоящую на месте, кадр не трогает.
class _Track extends ValueNotifier<double> {
  _Track(this._intro, this._at) : super(_at(_msOf(_intro))) {
    _intro.addListener(_tick);
  }

  final Animation<double> _intro;
  final double Function(double ms) _at;

  void _tick() => value = _at(_msOf(_intro));

  @override
  void dispose() {
    _intro.removeListener(_tick);
    super.dispose();
  }
}

class _Service {
  const _Service(this.icon, this.label);

  final IconData icon;
  final String label;
}

/// Сцена заставки. Части собираются и рисуются один раз, [_SceneFlow] на
/// каждом кадре только расставляет их. Перерисовывается то, что меняется
/// внутри себя: фон, проявляющаяся подпись, раскрывающаяся плашка.
class _SplashScene extends StatefulWidget {
  const _SplashScene({required this.intro, required this.waiting});

  final Animation<double> intro;
  final bool waiting;

  @override
  State<_SplashScene> createState() => _SplashSceneState();
}

class _SplashSceneState extends State<_SplashScene> {
  late final _Track _backdrop = _Track(widget.intro, _BackdropPainter.moment);
  late final List<_Track> _labels = [
    for (var i = 0; i < _SceneFlow.services; i++)
      _Track(widget.intro, (ms) => _SceneFlow.labelOpacity(ms, i)),
  ];
  late final _Track _plate = _Track(widget.intro, _LogoPlate.openAt);
  late final _Track _word = _Track(widget.intro, _LogoPlate.wordAt);
  late final _Track _tagline = _Track(widget.intro, _SceneFlow.taglineAt);

  @override
  void dispose() {
    for (final track in [_backdrop, ..._labels, _plate, _word, _tagline]) {
      track.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final services = [
      _Service(Icons.plumbing, l10n.splashPlumbing),
      _Service(Icons.electrical_services, l10n.splashElectric),
      _Service(Icons.cleaning_services, l10n.splashCleaning),
      _Service(Icons.school, l10n.splashTutors),
      _Service(Icons.kitchen, l10n.splashAppliances),
      _Service(Icons.handyman, l10n.splashRepair),
    ];

    return Semantics(
      label: l10n.appName,
      child: ExcludeSemantics(
        child: Material(
          type: MaterialType.transparency,
          child: MediaQuery.withNoTextScaling(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = math
                    .min(
                      constraints.maxWidth / _SceneFlow.stage.width,
                      constraints.maxHeight / _SceneFlow.stage.height,
                    )
                    .clamp(0.1, 1.35);
                return Flow(
                  clipBehavior: Clip.none,
                  delegate: _SceneFlow(intro: widget.intro, scale: scale),
                  children: [
                    ColoredBox(
                      color: dark ? AppColors.navy : Colors.white,
                      // Тот же логотип и размер, что у системной заставки
                      // Android (600 px): переход к анимации без скачка.
                      child: Center(
                        child: Image.asset(
                          dark
                              ? 'assets/brand/profi_tj_logo_dark.png'
                              : 'assets/brand/profi_tj_logo_light.png',
                          width: 600 / MediaQuery.devicePixelRatioOf(context),
                        ),
                      ),
                    ),
                    CustomPaint(painter: _BackdropPainter(_backdrop, scale)),
                    for (final (i, service) in services.indexed)
                      _service(i, service),
                    ListenableBuilder(
                      listenable: Listenable.merge([_plate, _word]),
                      builder: (context, _) =>
                          _LogoPlate(open: _plate.value, word: _word.value),
                    ),
                    _taglineText(l10n.onboardingTitle),
                    if (widget.waiting)
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _service(int index, _Service service) {
    // Белые плитки через одну с графитовыми: оба цвета из логотипа.
    final white = index.isEven;
    return Column(
      children: [
        Container(
          width: _SceneFlow._tile,
          height: _SceneFlow._tile,
          decoration: BoxDecoration(
            color: white ? Colors.white : AppColors.navy,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40300003),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Icon(
            service.icon,
            size: 32,
            color: white ? AppColors.primary : Colors.white,
          ),
        ),
        const SizedBox(height: 6),
        ValueListenableBuilder<double>(
          valueListenable: _labels[index],
          builder: (context, opacity, _) => Text(
            service.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 12.5,
              height: 1.2,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: opacity),
            ),
          ),
        ),
      ],
    );
  }

  Widget _taglineText(String text) => SizedBox(
    width: 290,
    child: ValueListenableBuilder<double>(
      valueListenable: _tagline,
      builder: (context, opacity, _) => Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 18,
          height: 1.3,
          fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: opacity),
        ),
      ),
    ),
  );
}

/// Место каждой части сцены в текущий момент. Дети: подложка с логотипом,
/// фон, услуги, плашка, подпись, ожидание.
class _SceneFlow extends FlowDelegate {
  _SceneFlow({required this.intro, required this.scale})
    : super(repaint: intro);

  final Animation<double> intro;
  final double scale;

  /// Сцена нарисована в этих размерах и целиком масштабируется под экран:
  /// от узкого телефона до планшета и альбомной ориентации.
  static const Size stage = Size(340, 460);

  static const int services = 6;
  static const double _orbit = 136;
  static const double _tile = 60;
  static const Size _item = Size(104, 98);

  static double _start(int index) => 360.0 + index * 45;

  static double labelOpacity(double ms, int index) =>
      _seg(ms, _start(index) + 200, _start(index) + 380) *
      (1 - _seg(ms, 1380, 1460));

  static double taglineAt(double ms) => _seg(ms, 1840, 2080, AppMotion.enter);

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) {
    if (i < 2) return BoxConstraints.tight(constraints.biggest);
    if (i < 2 + services) return BoxConstraints.tight(_item);
    return BoxConstraints.loose(stage);
  }

  @override
  void paintChildren(FlowPaintingContext context) {
    final ms = _msOf(intro);

    /// [offset] — от центра сцены до центра части.
    void paint(int child, {Offset offset = Offset.zero, double size = 1}) {
      final childSize = context.getChildSize(child)!;
      context.paintChild(
        child,
        transform: Matrix4.identity()
          ..translateByDouble(
            context.size.width / 2,
            context.size.height / 2,
            0,
            1,
          )
          ..scaleByDouble(scale, scale, 1, 1)
          ..translateByDouble(offset.dx, offset.dy, 0, 1)
          ..scaleByDouble(size, size, 1, 1)
          ..translateByDouble(
            -childSize.width / 2,
            -childSize.height / 2,
            0,
            1,
          ),
      );
    }

    // Залитая красным подложка не видна.
    if (!_BackdropPainter.covers(ms, context.size)) context.paintChild(0);
    context.paintChild(1);

    for (var i = 0; i < services; i++) {
      final (:offset, :size) = _servicePlace(ms, i);
      if (size > 0.01) paint(2 + i, offset: offset, size: size);
    }

    const plate = 2 + services;
    final pop = _seg(ms, 180, 540, Curves.easeOutBack);
    if (pop > 0.01) {
      // Толчок, когда услуги влетают обратно в знак.
      final pulse = 0.07 * math.sin(math.pi * _seg(ms, 1560, 1780));
      paint(plate, size: pop + pulse);
    }

    final tagline = taglineAt(ms);
    if (tagline > 0) {
      paint(
        plate + 1,
        offset: Offset(0, 100 + AppMotion.blockOffsetPx * (1 - tagline)),
      );
    }
    if (context.childCount > plate + 2) {
      paint(plate + 2, offset: const Offset(0, 164));
    }
  }

  /// Услуга вылетает из-за знака по дуге, держится на орбите и втягивается
  /// обратно.
  static ({Offset offset, double size}) _servicePlace(double ms, int index) {
    final start = _start(index);
    final out = _seg(ms, start, start + 400, Curves.easeOutBack);
    final back = _seg(
      ms,
      1400.0 + index * 22,
      1660.0 + index * 22,
      Curves.easeInCubic,
    );
    final size = out * (1 - back);
    final settled = _seg(ms, start, start + 400, Curves.easeOutCubic);
    final angle =
        -math.pi / 2 +
        index * 2 * math.pi / services -
        (1 - settled) * 0.9 +
        back * 0.9;
    final radius = _orbit * size;
    return (
      offset: Offset(
        math.cos(angle) * radius,
        // Плитка, а не блок с подписью, стоит точно на орбите.
        math.sin(angle) * radius + (_item.height - _tile) / 2 * size,
      ),
      size: size,
    );
  }

  @override
  bool shouldRelayout(_SceneFlow oldDelegate) => false;

  @override
  bool shouldRepaint(_SceneFlow oldDelegate) =>
      oldDelegate.intro != intro || oldDelegate.scale != scale;
}

/// Белый круг со знаком, который раскрывается в плашку с полным логотипом.
class _LogoPlate extends StatelessWidget {
  const _LogoPlate({required this.open, required this.word});

  /// 0 — круг со знаком, 1 — плашка с логотипом.
  final double open;

  /// Видимость надписи рядом со знаком.
  final double word;

  static const Size _area = Size(268, 116);
  static const double _logoWidth = 212;

  /// Доля ширины логотипа под знаком «P»; дальше идёт надпись.
  static const double _markPart = 0.3;

  /// На столько знак левее центра логотипа.
  static const double _markShift = _logoWidth * (0.5 - 0.148);

  static double openAt(double ms) =>
      _seg(ms, 1640, 1960, Curves.easeInOutCubic);

  static double wordAt(double ms) => _seg(ms, 1760, 1940);

  @override
  Widget build(BuildContext context) {
    final logoScale = 1.18 - 0.18 * open;
    final plate = Size(112 + (_area.width - 112) * open, 112 - 8 * open);

    return SizedBox.fromSize(
      size: _area,
      child: CustomPaint(
        painter: _PlatePainter(plate),
        child: Center(
          child: Transform.translate(
            offset: Offset(_markShift * logoScale * (1 - open), 0),
            child: Transform.scale(
              scale: logoScale,
              child: SizedBox(
                width: _logoWidth,
                child: Stack(
                  children: [
                    _part(Alignment.centerLeft, _markPart, 1),
                    if (word > 0)
                      Align(
                        alignment: Alignment.centerRight,
                        heightFactor: 1,
                        child: _part(
                          Alignment.centerRight,
                          1 - _markPart,
                          word,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _part(Alignment alignment, double part, double opacity) => ClipRect(
    child: Align(
      alignment: alignment,
      widthFactor: part,
      heightFactor: 1,
      child: Image.asset(
        'assets/brand/profi_tj_logo_light.png',
        width: _logoWidth,
        filterQuality: FilterQuality.medium,
        opacity: AlwaysStoppedAnimation(opacity),
      ),
    ),
  );
}

class _PlatePainter extends CustomPainter {
  const _PlatePainter(this.plate);

  final Size plate;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: plate.width,
        height: plate.height,
      ),
      Radius.circular(plate.height / 2),
    );
    canvas.drawRRect(
      shape.shift(const Offset(0, 12)),
      Paint()
        ..color = const Color(0x4D300003)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawRRect(shape, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PlatePainter oldDelegate) => oldDelegate.plate != plate;
}

/// Красная заливка, волны и искры в момент разлёта услуг.
class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.time, this.scale) : super(repaint: time);

  /// Время заставки, застывшее там, где фон не меняется: см. [moment].
  final _Track time;
  final double scale;

  static const int _sparks = 18;

  /// Между всплесками и после второго фон стоит, и рисовать его незачем.
  static double moment(double ms) => switch (ms) {
    >= 1320 && < 1700 => 1320,
    >= 2260 => 2260,
    _ => ms,
  };

  static double _fullRadius(Size size) => size.longestSide * 0.75;

  static double _cover(double ms, Size size) =>
      _seg(ms, 0, 340, Curves.easeInOutCubic) * _fullRadius(size);

  /// Красный круг дошёл до углов экрана.
  static bool covers(double ms, Size size) =>
      _cover(ms, size) > size.center(Offset.zero).distance + 1;

  @override
  void paint(Canvas canvas, Size size) {
    final ms = time.value;
    final center = size.center(Offset.zero);

    final cover = _cover(ms, size);
    if (cover > 0) {
      final red = Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFEB2A31), AppColors.primary, Color(0xFF9E0C12)],
          stops: [0, 0.45, 1],
        ).createShader(
          Rect.fromCircle(center: center, radius: _fullRadius(size)),
        );
      covers(ms, size)
          ? canvas.drawRect(Offset.zero & size, red)
          : canvas.drawCircle(center, cover, red);
    }

    for (var i = 0; i < 3; i++) {
      final t = _seg(ms, 360.0 + i * 130, 1060.0 + i * 130, Curves.easeOut);
      if (t <= 0 || t >= 1) continue;
      canvas.drawCircle(
        center,
        (56 + 260 * t) * scale,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (1 + 9 * (1 - t)) * scale
          ..color = Colors.white.withValues(alpha: 0.32 * (1 - t)),
      );
    }

    // Второй всплеск — когда знак раскрывается в логотип.
    _burst(canvas, center, ms, from: 400, distance: 210, turn: 0.17);
    _burst(canvas, center, ms, from: 1700, distance: 190, turn: 0.35);
  }

  void _burst(
    Canvas canvas,
    Offset center,
    double ms, {
    required double from,
    required double distance,
    required double turn,
  }) {
    final t = _seg(ms, from, from + 560, Curves.easeOutCubic);
    if (t <= 0 || t >= 1) return;
    for (var i = 0; i < _sparks; i++) {
      final angle = turn + i * 2 * math.pi / _sparks;
      // Дальние и ближние искры через одну.
      final reach = distance * (i.isEven ? 1 : 0.76);
      canvas.drawCircle(
        center + Offset.fromDirection(angle, (60 + (reach - 60) * t) * scale),
        (i.isEven ? 4.5 : 3) * (1 - t) * scale,
        Paint()..color = i % 3 == 0 ? const Color(0xFFFFC9CB) : Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) =>
      oldDelegate.time != time || oldDelegate.scale != scale;
}

/// Круглый вырез из центра: через него открывается приложение.
class _HoleClipper extends CustomClipper<Path> {
  const _HoleClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addOval(
      Rect.fromCircle(
        center: size.center(Offset.zero),
        radius: size.longestSide * 0.75 * progress,
      ),
    );

  @override
  bool shouldReclip(_HoleClipper oldClipper) => oldClipper.progress != progress;
}
