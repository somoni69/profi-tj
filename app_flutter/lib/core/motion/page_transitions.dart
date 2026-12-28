import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../glass/liquid_glass_backdrop.dart';
import '../widgets/hidden_media_query.dart';
import 'app_motion.dart';

/// Открытие экрана на Android: сдвиг с затуханием, жест «назад» — системный.
///
/// Каркас экранов прозрачный, под ними общий фон приложения. Штатный переход
/// подкладывает свой плоский цвет, и фон мигал в начале и в конце; здесь
/// подкладки нет. При жесте «назад» экран, наоборот, едет поверх нижнего, и
/// фон ему нужен свой, иначе тексты двух экранов накладываются.
class AppPageTransitionsBuilder extends PredictiveBackPageTransitionsBuilder {
  const AppPageTransitionsBuilder() : super(fallbackColor: Colors.transparent);

  @override
  Duration get transitionDuration => AppMotion.page;

  @override
  Duration get reverseTransitionDuration => AppMotion.pageBack;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => super.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    _PageBacking(
      animation: animation,
      // Жест общий для навигатора; нижний экран стоит, его animation доиграна.
      covered: () => route.popGestureInProgress && !animation.isCompleted,
      child: HiddenMediaQuery(child: child),
    ),
  );
}

/// iOS: штатный сдвиг, но с собственным фоном у едущего экрана.
class AppCupertinoPageTransitionsBuilder
    extends CupertinoPageTransitionsBuilder {
  const AppCupertinoPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => super.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    _PageBacking(
      animation: animation,
      covered: () => !animation.isCompleted,
      child: HiddenMediaQuery(child: child),
    ),
  );
}

/// Фон под экраном, пока он движется поверх другого. В покое его нет: общий
/// фон уже нарисован, второй на весь экран — лишняя заливка.
class _PageBacking extends StatelessWidget {
  const _PageBacking({
    required this.animation,
    required this.covered,
    required this.child,
  });

  final Animation<double> animation;
  final ValueGetter<bool> covered;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) => Stack(
      fit: StackFit.expand,
      children: [
        // Место в списке постоянно: экран не должен пересоздаваться.
        if (covered())
          const LiquidGlassBackground(key: ValueKey('page-backing'))
        else
          const SizedBox.shrink(),
        child!,
      ],
    ),
  );
}
