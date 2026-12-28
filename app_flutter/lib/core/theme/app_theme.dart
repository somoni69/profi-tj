import 'package:flutter/material.dart';

import '../motion/app_motion.dart';
import '../motion/page_transitions.dart';

/// Бренд Profi TJ: красный из логотипа только для главного действия, графит и
/// нейтральный серый для остального, amber для звёзд, green для «проверено».
class AppColors {
  static const primary = Color(0xFFC8161D);
  static const accent = Color(0xFFF59E0B);
  static const success = Color(0xFF16A34A);
  static const navy = Color(0xFF17191D);
  /// Чуть темнее прежнего #DC2626: на сером фоне экрана текст ошибки не
  /// добирал контраст 4.5.
  static const danger = Color(0xFFC81E1E);

  /// Рамка поля ввода: 3:1 к фону экрана и к заливке поля. Прежняя совпадала с
  /// линиями карточек и на солнце пропадала.
  static const fieldBorder = Color(0xFF7F838B);
  static const fieldBorderDark = Color(0xFF6B6F78);
}

/// Палитра та же. Хром рисует Liquid Glass поверх прозрачного каркаса,
/// поля, списки и карточки остаются сплошными — так текст читается.
class AppTheme {
  static const String fontFamily = 'Onest';

  static Color fieldBorder(Brightness brightness) =>
      brightness == Brightness.light
      ? AppColors.fieldBorder
      : AppColors.fieldBorderDark;

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static const double _radiusField = 14;
  static const double _radiusCard = 16;
  static const double _radiusSheet = 28;

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final scheme = _scheme(brightness);
    final text = _textTheme(isLight, scheme);

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        // Material 3-переход (fade forwards) с системным жестом «назад» на
        // Android 14+. iOS/macOS — штатный сдвиг. Оба знают, что каркас
        // экранов прозрачный.
        builders: {
          TargetPlatform.android: AppPageTransitionsBuilder(),
          TargetPlatform.iOS: AppCupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: AppCupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: ZoomPageTransitionsBuilder(),
          TargetPlatform.linux: ZoomPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      textTheme: text,
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusField),
          borderSide: BorderSide(color: fieldBorder(brightness)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusField),
          borderSide: BorderSide(color: fieldBorder(brightness)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusField),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        floatingLabelStyle: TextStyle(color: scheme.primary),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundBuilder: _claimPress,
          minimumSize: const Size.fromHeight(52),
          // Подпись серой кнопки тоже читают: почему она не нажимается и что
          // на ней написано. Штатные 38% давали контраст 2.2.
          disabledForegroundColor: scheme.onSurfaceVariant,
          elevation: 0,
          // Без белого ободка: он съедал край, и кнопка выглядела ниже и уже
          // контурной рядом, а в тёмной теме светилась.
          shape: const StadiumBorder(),
          textStyle: text.labelLarge!.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundBuilder: _claimPress,
          minimumSize: const Size.fromHeight(52),
          // Графит: красный остаётся одному главному действию экрана.
          foregroundColor: scheme.onSurface,
          disabledForegroundColor: scheme.onSurfaceVariant,
          side: BorderSide(color: scheme.outline),
          shape: const StadiumBorder(),
          textStyle: text.labelLarge!.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          backgroundBuilder: _claimPress,
          foregroundColor: scheme.primary,
          disabledForegroundColor: scheme.onSurfaceVariant,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: text.labelLarge!.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusCard),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
        labelStyle: text.bodyMedium?.copyWith(color: scheme.onSurface),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        elevation: 0,
        height: 72,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return text.labelMedium!.copyWith(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        modalBackgroundColor: Colors.transparent,
        elevation: 0,
        showDragHandle: false,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(_radiusSheet),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        highlightElevation: 0,
        shape: StadiumBorder(
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.70),
            width: 1.2,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        // На всю ширину стеклянной панели: короткий текст сжимал содержимое, и
        // поля у разных диалогов были разными.
        constraints: const BoxConstraints(minWidth: double.infinity),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusSheet),
        ),
        titleTextStyle: text.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onSurface),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        // Раскрытие отзывается сразу, а не разгоняется (штатно ease-in).
        // Мягче [AppMotion.enter]: высота меняется на сотни пикселей.
        expansionAnimationStyle: AnimationStyle(
          duration: AppMotion.standard,
          curve: Curves.easeOutCubic,
          reverseDuration: AppMotion.fast,
          reverseCurve: Curves.easeInCubic,
        ),
      ),
      listTileTheme: ListTileThemeData(
        // Штатные 16 слева и 24 справа: стрелки не вставали в линию с краем
        // карточек.
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        // Справа в строке стоит цена: штатные 11 серым её прятали.
        leadingAndTrailingTextStyle: text.titleSmall,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        iconColor: scheme.onSurfaceVariant,
        titleTextStyle: text.bodyLarge?.copyWith(color: scheme.onSurface),
        subtitleTextStyle: text.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primaryContainer,
        circularTrackColor: scheme.primaryContainer,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.surfaceContainerHighest,
        ),
        trackOutlineColor: WidgetStatePropertyAll(fieldBorder(brightness)),
      ),
    );
  }

  /// Кнопка внутри карточки отзывается сама, карточка под ней не сжимается.
  /// Подпись в две строки (крупный шрифт, таджикский) стоит по центру.
  static Widget _claimPress(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) => PressClaim(
    child: child == null
        ? null
        : DefaultTextStyle.merge(textAlign: TextAlign.center, child: child),
  );

  /// Тональная палитра M3: брендовые группы primary/secondary/tertiary
  /// плюс согласованные surfaceContainer-роли для аккуратной глубины.
  static ColorScheme _scheme(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final base = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    );
    if (isLight) {
      return base.copyWith(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFFCE3E4),
        onPrimaryContainer: const Color(0xFF8E0E13),
        secondary: AppColors.accent,
        onSecondary: const Color(0xFF1F2937),
        secondaryContainer: const Color(0xFFFEF3C7),
        onSecondaryContainer: const Color(0xFF92400E),
        tertiary: AppColors.success,
        onTertiary: Colors.white,
        tertiaryContainer: const Color(0xFFDCFCE7),
        onTertiaryContainer: const Color(0xFF166534),
        error: AppColors.danger,
        onError: Colors.white,
        errorContainer: const Color(0xFFFEE2E2),
        onErrorContainer: const Color(0xFF991B1B),
        surface: const Color(0xFFF3F4F5),
        onSurface: AppColors.navy,
        onSurfaceVariant: const Color(0xFF52565E),
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: const Color(0xFFECEEF0),
        surfaceContainer: const Color(0xFFE7E9EB),
        surfaceContainerHigh: const Color(0xFFE2E4E7),
        surfaceContainerHighest: const Color(0xFFDDE0E3),
        outline: const Color(0xFFC6C9CE),
        outlineVariant: const Color(0xFFE3E5E8),
        inverseSurface: AppColors.navy,
        onInverseSurface: const Color(0xFFF3F4F5),
        inversePrimary: const Color(0xFFFFB3AE),
      );
    }
    return base.copyWith(
      primary: const Color(0xFFFF8A84),
      onPrimary: const Color(0xFF3F0003),
      primaryContainer: const Color(0xFF7A1015),
      onPrimaryContainer: const Color(0xFFFFDAD7),
      secondary: const Color(0xFFFBBF24),
      onSecondary: const Color(0xFF1F2937),
      secondaryContainer: const Color(0xFF78350F),
      onSecondaryContainer: const Color(0xFFFDE68A),
      tertiary: const Color(0xFF4ADE80),
      onTertiary: const Color(0xFF052E16),
      tertiaryContainer: const Color(0xFF166534),
      onTertiaryContainer: const Color(0xFFDCFCE7),
      error: const Color(0xFFF87171),
      onError: const Color(0xFF450A0A),
      errorContainer: const Color(0xFF991B1B),
      onErrorContainer: const Color(0xFFFEE2E2),
      surface: const Color(0xFF111215),
      onSurface: const Color(0xFFE6E7E9),
      onSurfaceVariant: const Color(0xFFA1A5AD),
      surfaceContainerLowest: const Color(0xFF0C0D0F),
      surfaceContainerLow: const Color(0xFF17191D),
      surfaceContainer: const Color(0xFF1C1E23),
      surfaceContainerHigh: const Color(0xFF24262C),
      surfaceContainerHighest: const Color(0xFF2D3036),
      outline: const Color(0xFF3D4048),
      outlineVariant: const Color(0xFF2A2D33),
      inverseSurface: const Color(0xFFE6E7E9),
      onInverseSurface: const Color(0xFF111215),
      inversePrimary: AppColors.primary,
    );
  }

  /// Шкала под Onest: крупные заголовки плотнее (отрицательный трекинг),
  /// мелкий текст — без него, чтобы не слипался.
  static TextTheme _textTheme(bool isLight, ColorScheme scheme) {
    final typography = Typography.material2021();
    final base = (isLight ? typography.black : typography.white).apply(
      fontFamily: fontFamily,
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    TextStyle style(
      TextStyle? from,
      double size,
      FontWeight weight,
      double height, [
      double spacing = 0,
    ]) => from!.copyWith(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
    );

    return base.copyWith(
      headlineMedium: style(base.headlineMedium, 28, FontWeight.w700, 1.2, -0.6),
      headlineSmall: style(base.headlineSmall, 24, FontWeight.w700, 1.25, -0.4),
      titleLarge: style(base.titleLarge, 20, FontWeight.w700, 1.3, -0.3),
      titleMedium: style(base.titleMedium, 16, FontWeight.w600, 1.35, -0.1),
      titleSmall: style(base.titleSmall, 14, FontWeight.w600, 1.35),
      bodyLarge: style(base.bodyLarge, 16, FontWeight.w400, 1.45),
      bodyMedium: style(base.bodyMedium, 14, FontWeight.w400, 1.45),
      bodySmall: style(
        base.bodySmall,
        12.5,
        FontWeight.w400,
        1.4,
      ).copyWith(color: scheme.onSurfaceVariant),
      labelLarge: style(base.labelLarge, 14, FontWeight.w600, 1.3),
      labelMedium: style(base.labelMedium, 12, FontWeight.w500, 1.3),
      labelSmall: style(base.labelSmall, 11, FontWeight.w600, 1.3, 0.1),
    );
  }
}
