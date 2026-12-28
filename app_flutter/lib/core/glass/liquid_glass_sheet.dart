import 'package:flutter/material.dart';

import 'modal_tap_guard.dart';

/// Шторка снизу поверх панели вкладок: навигатор вкладки лежит под панелью, и
/// нижние кнопки оказывались закрыты.
///
/// Содержимое само рисует стекло. От `showModalBottomSheet` отличается только
/// защитой от лишнего нажатия, см. [ModalTapGuard].
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final localizations = MaterialLocalizations.of(context);
  return navigator.push(
    _GlassSheetRoute<T>(
      builder: builder,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      modalBarrierColor: Theme.of(context).bottomSheetTheme.modalBarrierColor,
      barrierLabel: localizations.scrimLabel,
      barrierOnTapHint: localizations.scrimOnTapHint(
        localizations.bottomSheetLabel,
      ),
    ),
  );
}

class _GlassSheetRoute<T> extends ModalBottomSheetRoute<T>
    with ModalTapGuard<T> {
  _GlassSheetRoute({
    required super.builder,
    required super.isScrollControlled,
    super.capturedThemes,
    super.useSafeArea,
    super.backgroundColor,
    super.modalBarrierColor,
    super.barrierLabel,
    super.barrierOnTapHint,
  });
}
