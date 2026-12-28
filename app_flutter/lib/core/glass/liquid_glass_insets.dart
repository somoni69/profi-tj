import 'package:flutter/material.dart';

import 'liquid_glass_bottom_bar.dart';

/// Отступы контента под стеклянным хромом.
///
/// При `extendBodyBehindAppBar`/`extendBody` Scaffold возвращает в MediaQuery
/// тела высоту верхней/нижней панели, поэтому внутри тела достаточно читать
/// `MediaQuery.paddingOf`. Списки с явным `padding` авто-отступы не получают —
/// им нужен [content].
class LiquidGlassInsets {
  const LiquidGlassInsets._();

  /// Запас в конце экрана, где последней стоит кнопка: сообщение об ошибке
  /// ложится под неё, а не поверх, и повторить можно сразу.
  static const double notice = 88;

  static double top(BuildContext context) => MediaQuery.paddingOf(context).top;

  static double bottom(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom;

  /// Базовый отступ списка + высота стеклянных панелей над/под ним.
  static EdgeInsets content(
    BuildContext context, {
    EdgeInsets base = const EdgeInsets.all(16),
  }) {
    final padding = MediaQuery.paddingOf(context);
    return base.copyWith(
      top: base.top + padding.top,
      bottom: base.bottom + padding.bottom,
    );
  }

  /// Системный нижний inset устройства (жестовая полоса), в логических px.
  static double deviceBottom(BuildContext context) {
    final view = View.of(context);
    return view.viewPadding.bottom / view.devicePixelRatio;
  }

  /// Полная высота нижней капсулы с отступом. Слот FAB стрипает
  /// bottom-padding, поэтому FAB поднимается этим значением вручную.
  static double bottomBarExtent(BuildContext context) =>
      LiquidGlassSplitBottomBar.barHeight +
      LiquidGlassSplitBottomBar.barMargin +
      deviceBottom(context);
}