import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../motion/app_motion.dart';
import 'liquid_glass_surface.dart';
import 'liquid_glass_tokens.dart';
import 'modal_tap_guard.dart';

/// Диалог на стекле: мягкий скрим вместо чёрного барьера и размытая панель.
///
/// [builder] возвращает обычный `AlertDialog` с `insetPadding: EdgeInsets.zero`
/// и прозрачным фоном (тема) — стекло рисует единственную поверхность.
/// Панель ростом с содержимое и чуть подрастает при появлении.
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final light = Theme.of(context).brightness == Brightness.light;
  final navigator = Navigator.of(context, rootNavigator: true);
  return navigator.push(
    _GlassDialogRoute<T>(
      context: context,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      barrierDismissible: barrierDismissible,
      barrierColor: Colors.black.withValues(alpha: light ? 0.25 : 0.45),
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
      animationStyle: AnimationStyle(
        duration: AppMotion.duration(context, AppMotion.standard),
        reverseDuration: AppMotion.duration(context, AppMotion.fast),
      ),
      builder: (_) => _GlassDialog(builder: builder),
    ),
  );
}

class _GlassDialogRoute<T> extends DialogRoute<T> with ModalTapGuard<T> {
  _GlassDialogRoute({
    required super.context,
    required super.builder,
    super.themes,
    super.barrierDismissible,
    super.barrierColor,
    super.traversalEdgeBehavior,
    super.animationStyle,
  });
}

class _GlassDialog extends StatelessWidget {
  const _GlassDialog({required this.builder});

  final WidgetBuilder builder;

  /// Меньше этого кнопки окна налезают на его край: на телефоне, лежащем на
  /// боку, клавиатура оставляет окну узкую полосу, и его прокручивают.
  static const double _minHeight = 208;

  /// Главная кнопка занимает всю ширину окна, и «Отмена» над ней висела в
  /// правом углу. Во всю ширину обе стоят ровно друг под другом.
  static ThemeData _dialogTheme(ThemeData theme) => theme.copyWith(
    textButtonTheme: TextButtonThemeData(
      style: (theme.textButtonTheme.style ?? const ButtonStyle()).copyWith(
        minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
      ),
    ),
  );

  /// Поле подводит себя к клавиатуре по её последнему кадру, а панель сжимается
  /// чуть дольше: на невысоком экране от поля оставалась полоска.
  static void _revealFocusedField() => FocusManager
      .instance
      .primaryFocus
      ?.context
      ?.findRenderObject()
      ?.showOnScreen(duration: AppMotion.fast, curve: AppMotion.enter);

  @override
  Widget build(BuildContext context) {
    final panel = LiquidGlassSurface(
      sigma: LiquidGlassTokens.sigma(context, LiquidGlassTokens.blurXl),
      borderRadius: BorderRadius.circular(28),
      child: _FitHeight(
        // Клавиатуру учитывает отступ снаружи, иначе её высота осталась бы
        // пустотой внутри панели.
        child: MediaQuery.removeViewInsets(
          context: context,
          removeBottom: true,
          child: Theme(
            data: _dialogTheme(Theme.of(context)),
            child: Builder(builder: builder),
          ),
        ),
      ),
    );
    final animation = ModalRoute.of(context)?.animation;

    return AnimatedPadding(
      duration: AppMotion.duration(context, AppMotion.fast),
      curve: AppMotion.enter,
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      onEnd: _revealFocusedField,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          primary: false,
          // Иначе нажатие мимо окна доставалось бы прокрутке, а не фону.
          hitTestBehavior: HitTestBehavior.deferToChild,
          child: SizedBox(
            height: math.max(box.maxHeight, _minHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: animation == null || AppMotion.disabled(context)
                    ? panel
                    : ScaleTransition(
                        scale: animation.drive(
                          Tween<double>(
                            begin: 0.94,
                            end: 1,
                          ).chain(CurveTween(curve: AppMotion.enter)),
                        ),
                        child: panel,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Высота по содержимому. AlertDialog в ограниченной высоте занимает её всю, и
/// стекло растягивалось на весь экран; без ограничения он сжимается.
/// Не помещается — получает обычное ограничение и ведёт себя штатно.
class _FitHeight extends SingleChildRenderObjectWidget {
  const _FitHeight({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFitHeight();
}

class _RenderFitHeight extends RenderProxyBox {
  @override
  void performLayout() {
    final box = child!;
    box.layout(
      constraints.copyWith(minHeight: 0, maxHeight: double.infinity),
      parentUsesSize: true,
    );
    if (box.size.height > constraints.maxHeight) {
      box.layout(constraints.loosen(), parentUsesSize: true);
    }
    size = constraints.constrain(box.size);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final free = child!.getDryLayout(
      constraints.copyWith(minHeight: 0, maxHeight: double.infinity),
    );
    return constraints.constrain(free);
  }
}
