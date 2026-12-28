import 'dart:math' as math;

import 'package:flutter/material.dart';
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

  bool _started = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: ServiceSplash.introDuration,
    )..addStatusListener(_onIntroStatus);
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
    _intro.dispose();
    _exit.dispose();
    super.dispose();
  }

  void _onIntroStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _openIfReady();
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
          child: TickerMode(enabled: open, child: widget.child),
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
                    animation: Listenable.merge([_intro, _exit]),
                    builder: (context, _) => ClipPath(
                      clipBehavior: _exit.isDismissed
                          ? Clip.none
                          : Clip.antiAlias,
                      clipper: _HoleClipper(
                        Curves.easeInOutCubic.transform(_exit.value),
                      ),
                      child: _SplashScene(
                        ms:
                            _intro.value *
                            ServiceSplash.introDuration.inMilliseconds,
                        waiting: _intro.isCompleted && !widget.ready,
                      ),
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

/// Доля отрезка [from]..[to] (мс), пройденная к моменту [ms].
double _seg(double ms, double from, double to, [Curve curve = Curves.linear]) =>
    curve.transform(((ms - from) / (to - from)).clamp(0.0, 1.0));

class _Service {
  const _Service(this.icon, this.label);

  final IconData icon;
  final String label;
}

/// Один кадр заставки в момент [ms].
class _SplashScene extends StatelessWidget {
  const _SplashScene({required this.ms, required this.waiting});

  final double ms;
  final bool waiting;

  /// Сцена нарисована в этих размерах и целиком масштабируется под экран:
  /// от узкого телефона до планшета и альбомной ориентации.
  static const Size _stage = Size(340, 460);

  static const double _orbit = 136;
  static const double _tile = 60;
  static const double _itemWidth = 104;
  static const double _itemHeight = 98;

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
                      constraints.maxWidth / _stage.width,
                      constraints.maxHeight / _stage.height,
                    )
                    .clamp(0.1, 1.35);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: dark ? AppColors.navy : Colors.white),
                    // Тот же логотип и размер, что у системной заставки
                    // Android (600 px): переход к анимации без скачка.
                    Center(
                      child: Image.asset(
                        dark
                            ? 'assets/brand/profi_tj_logo_dark.png'
                            : 'assets/brand/profi_tj_logo_light.png',
                        width: 600 / MediaQuery.devicePixelRatioOf(context),
                      ),
                    ),
                    CustomPaint(painter: _BackdropPainter(ms, scale)),
                    Center(
                      child: Transform.scale(
                        scale: scale,
                        child: OverflowBox(
                          minWidth: _stage.width,
                          maxWidth: _stage.width,
                          minHeight: _stage.height,
                          maxHeight: _stage.height,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              for (var i = 0; i < services.length; i++)
                                _service(i, services.length, services[i]),
                              _LogoPlate(ms: ms),
                              _tagline(l10n.onboardingTitle),
                              if (waiting)
                                Transform.translate(
                                  offset: const Offset(0, 164),
                                  child: const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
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

  /// Услуга вылетает из-за знака по дуге, держится на орбите и втягивается
  /// обратно.
  Widget _service(int index, int count, _Service service) {
    final start = 360.0 + index * 45;
    final out = _seg(ms, start, start + 400, Curves.easeOutBack);
    final back = _seg(
      ms,
      1400.0 + index * 22,
      1660.0 + index * 22,
      Curves.easeInCubic,
    );
    final scale = out * (1 - back);
    if (scale <= 0.01) return const SizedBox.shrink();

    final settled = _seg(ms, start, start + 400, Curves.easeOutCubic);
    final angle =
        -math.pi / 2 +
        index * 2 * math.pi / count -
        (1 - settled) * 0.9 +
        back * 0.9;
    final radius = _orbit * scale;
    final labelOpacity =
        _seg(ms, start + 200, start + 380) * (1 - _seg(ms, 1380, 1460));
    // Белые плитки через одну с графитовыми: оба цвета из логотипа.
    final white = index.isEven;

    return Transform.translate(
      offset: Offset(
        math.cos(angle) * radius,
        // Плитка, а не блок с подписью, стоит точно на орбите.
        math.sin(angle) * radius + (_itemHeight - _tile) / 2 * scale,
      ),
      child: Transform.scale(
        scale: scale,
        child: SizedBox(
          width: _itemWidth,
          height: _itemHeight,
          child: Column(
            children: [
              Container(
                width: _tile,
                height: _tile,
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
              Text(
                service.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 12.5,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: labelOpacity),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tagline(String text) {
    final t = _seg(ms, 1840, 2080, AppMotion.enter);
    return Transform.translate(
      offset: Offset(0, 100 + AppMotion.blockOffsetPx * (1 - t)),
      child: SizedBox(
        width: 290,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 18,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: t),
          ),
        ),
      ),
    );
  }
}

/// Белый круг со знаком, который раскрывается в плашку с полным логотипом.
class _LogoPlate extends StatelessWidget {
  const _LogoPlate({required this.ms});

  final double ms;

  static const Size _area = Size(268, 116);
  static const double _logoWidth = 212;

  /// Доля ширины логотипа под знаком «P»; дальше идёт надпись.
  static const double _markPart = 0.3;

  /// На столько знак левее центра логотипа.
  static const double _markShift = _logoWidth * (0.5 - 0.148);

  @override
  Widget build(BuildContext context) {
    final pop = _seg(ms, 180, 540, Curves.easeOutBack);
    if (pop <= 0.01) return const SizedBox.shrink();

    final open = _seg(ms, 1640, 1960, Curves.easeInOutCubic);
    // Толчок, когда услуги влетают обратно в знак.
    final pulse = 0.07 * math.sin(math.pi * _seg(ms, 1560, 1780));
    final logoScale = 1.18 - 0.18 * open;
    final plate = Size(112 + (_area.width - 112) * open, 112 - 8 * open);

    return Transform.scale(
      scale: pop + pulse,
      child: SizedBox.fromSize(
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
                      Align(
                        alignment: Alignment.centerRight,
                        heightFactor: 1,
                        child: _part(
                          Alignment.centerRight,
                          1 - _markPart,
                          _seg(ms, 1760, 1940),
                        ),
                      ),
                    ],
                  ),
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
  const _BackdropPainter(this.ms, this.scale);

  final double ms;
  final double scale;

  static const int _sparks = 18;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final full = size.longestSide * 0.75;

    final cover = _seg(ms, 0, 340, Curves.easeInOutCubic) * full;
    if (cover > 0) {
      canvas.drawCircle(
        center,
        cover,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFFEB2A31), AppColors.primary, Color(0xFF9E0C12)],
            stops: [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: center, radius: full)),
      );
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
    _burst(canvas, center, from: 400, distance: 210, turn: 0.17);
    _burst(canvas, center, from: 1700, distance: 190, turn: 0.35);
  }

  void _burst(
    Canvas canvas,
    Offset center, {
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
      oldDelegate.ms != ms || oldDelegate.scale != scale;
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
