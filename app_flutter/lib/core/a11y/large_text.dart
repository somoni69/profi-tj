import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Крупный системный шрифт без развала раскладки.
///
/// Прибавка у всех размеров одна — как у основного текста: при шрифте 2.0
/// текст 14 станет 28, а заголовок 20 — 34, а не 40. Так же устроено
/// масштабирование в Android 14; на старых телефонах заголовок занимал полэкрана
/// и слова рвались пополам. При обычном шрифте ничего не меняется.
class AppTextScale extends StatelessWidget {
  const AppTextScale({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: EvenTextScaler(MediaQuery.textScalerOf(context))),
    child: child,
  );
}

@immutable
class EvenTextScaler extends TextScaler {
  const EvenTextScaler(this.system);

  /// Что просит система: на Android 14 масштаб уже нелинейный.
  final TextScaler system;

  static const double body = 14;

  @override
  double scale(double fontSize) {
    final asked = system.scale(fontSize);
    if (fontSize <= body || asked <= fontSize) return asked;
    return math.min(asked, fontSize + system.scale(body) - body);
  }

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => system.textScaleFactor;

  @override
  bool operator ==(Object other) =>
      other is EvenTextScaler && other.system == system;

  @override
  int get hashCode => Object.hash(EvenTextScaler, system);
}

extension LargeText on BuildContext {
  /// Шрифт настолько крупный, что двум колонкам в ряд тесно.
  bool get largeText => MediaQuery.textScalerOf(this).scale(14) > 14 * 1.25;
}

/// Подпись поля одной строкой: Material обрезает её многоточием, и крупным
/// шрифтом от «Бюджет, сомони (необязательно)» оставалась половина. Здесь
/// подпись чуть ужимается. `null` при обычном шрифте — тогда нужен `labelText`.
Widget? fittedLabel(BuildContext context, String label) => context.largeText
    ? FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(label),
      )
    : null;

/// Текст, в котором слова не рвутся по буквам: если самое длинное слово шире
/// места, крупный шрифт чуть уступает — но не ниже обычного размера.
class WholeWordsText extends StatelessWidget {
  const WholeWordsText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.semanticsLabel,
    this.singleLine = false,
  });

  /// Уместить весь текст в одну строку, а не только слова (заголовок шапки).
  final bool singleLine;

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    if (scaler.scale(EvenTextScaler.body) <= EvenTextScaler.body) {
      return _text(null);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final effective = DefaultTextStyle.of(context).style.merge(style);
        final painter = TextPainter(
          text: TextSpan(text: data, style: effective),
          textDirection: Directionality.of(context),
          textScaler: scaler,
        )..layout();
        final longest = singleLine
            ? painter.width
            : painter.minIntrinsicWidth;
        painter.dispose();
        if (longest <= constraints.maxWidth) return _text(null);
        final size = effective.fontSize ?? EvenTextScaler.body;
        // Запас в полпроцента: иначе округление всё равно рвёт слово.
        final fit =
            scaler.scale(size) / size * constraints.maxWidth / longest * 0.995;
        return _text(TextScaler.linear(math.max(1, fit)));
      },
    );
  }

  Widget _text(TextScaler? scaler) => Text(
    data,
    style: style,
    textAlign: textAlign,
    semanticsLabel: semanticsLabel,
    textScaler: scaler,
    maxLines: singleLine ? 1 : null,
    overflow: singleLine ? TextOverflow.ellipsis : null,
  );
}
