import 'package:flutter/material.dart';

/// Уровень качества стекла. На слабых Android GPU ([reduced]) blur дешевле
/// или отключается там, где он непрерывно семплит скроллящийся контент.
class LiquidGlassQuality extends InheritedWidget {
  const LiquidGlassQuality({
    super.key,
    required this.reduced,
    required super.child,
  });

  final bool reduced;

  static bool reducedOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<LiquidGlassQuality>()
          ?.reduced ??
      false;

  @override
  bool updateShouldNotify(covariant LiquidGlassQuality oldWidget) =>
      reduced != oldWidget.reduced;
}

/// Оптические токены Liquid Glass. Цвета бренда берутся из текущей [ColorScheme],
/// а не из отдельной палитры: стекло только меняет материал поверхностей.
class LiquidGlassTokens {
  const LiquidGlassTokens._();

  static const double blurSm = 8;
  static const double blurMd = 16;
  static const double blurLg = 24;
  static const double blurXl = 36;

  /// Sigma с учётом уровня качества. На reduced значение служит только
  /// признаком стекла: `LiquidGlassSurface` там blur не рисует вовсе.
  static double sigma(BuildContext context, double full) {
    if (!LiquidGlassQuality.reducedOf(context)) return full;
    if (full >= blurXl) return blurSm;
    if (full >= blurLg) return blurSm;
    if (full >= blurMd) return blurSm;
    return full;
  }

  static const Color surfaceLight = Color(0xD9FFFFFF);
  static const Color surfaceTinted = Color(0xCCF3F4F5);
  static const Color surfaceDark = Color(0xD117191D);
  static const Color solidLight = Color(0xFFFFFFFF);
  static const Color solidDark = Color(0xFF17191D);

  static bool reduceTransparency(BuildContext context) {
    // Точечные подписки: MediaQuery.of перестраивал бы всё стекло на каждый
    // кадр выезда клавиатуры.
    return MediaQuery.accessibleNavigationOf(context) ||
        MediaQuery.highContrastOf(context);
  }

  static Color fill(ColorScheme scheme, {required bool solid}) {
    final light = scheme.brightness == Brightness.light;
    if (solid) return light ? solidLight : solidDark;
    return light ? surfaceLight : surfaceDark;
  }

  static Color tinted(ColorScheme scheme, {required bool solid}) {
    if (solid || scheme.brightness == Brightness.dark) {
      return fill(scheme, solid: solid);
    }
    return surfaceTinted;
  }

  static List<BoxShadow> depth(Color accent) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: accent.withValues(alpha: 0.06),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  /// Блик на скруглённой кромке: светлый край сверху слева. На тёмном стекле
  /// слабее: белая черта вокруг панели резала глаз.
  static LinearGradient specularBorder([
    Brightness brightness = Brightness.light,
  ]) {
    final strength = brightness == Brightness.light ? 1.0 : 0.3;
    return LinearGradient(
      begin: const Alignment(-0.7, -1),
      end: const Alignment(0.7, 1),
      colors: [
        Colors.white.withValues(alpha: 0.90 * strength),
        Colors.white.withValues(alpha: 0.20 * strength),
        Colors.white.withValues(alpha: 0.05 * strength),
        Colors.white.withValues(alpha: 0.40 * strength),
      ],
      stops: const [0.0, 0.35, 0.70, 1.0],
    );
  }
}
