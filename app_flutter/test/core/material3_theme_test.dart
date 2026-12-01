import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/theme/app_theme.dart';
import 'package:profi_tj/core/widgets/common_widgets.dart';

void main() {
  test('палитра бренда сохранена, каркас прозрачный под Liquid Glass', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();

    expect(light.scaffoldBackgroundColor, Colors.transparent);
    expect(dark.scaffoldBackgroundColor, Colors.transparent);
    expect(light.bottomSheetTheme.showDragHandle, isFalse);
    // Диалоги и снекбары рисует стекло (LiquidGlassSurface), тема прозрачна.
    expect(light.dialogTheme.backgroundColor, Colors.transparent);
    expect(dark.dialogTheme.backgroundColor, Colors.transparent);
    expect(light.snackBarTheme.backgroundColor, Colors.transparent);
    expect(dark.snackBarTheme.backgroundColor, Colors.transparent);
    expect(
      light.filledButtonTheme.style?.shape?.resolve(const <WidgetState>{}),
      isA<StadiumBorder>(),
    );
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);

    expect(light.colorScheme.primary, AppColors.primary);
    expect(light.colorScheme.secondary, AppColors.accent);
    expect(light.colorScheme.tertiary, AppColors.success);
    expect(light.colorScheme.error, AppColors.danger);
    expect(light.colorScheme.onSurface, AppColors.navy);

    // Тёмная тема — тональная, не те же светлые константы бренда.
    expect(dark.colorScheme.primary, isNot(AppColors.primary));
    expect(dark.colorScheme.onPrimary, isNot(Colors.white));
    expect(dark.colorScheme.error, isNot(AppColors.danger));

    expect(light.appBarTheme, isA<AppBarThemeData>());
    expect(light.inputDecorationTheme, isA<InputDecorationThemeData>());
    expect(light.navigationBarTheme.indicatorShape, isA<StadiumBorder>());
    expect(light.snackBarTheme.behavior, SnackBarBehavior.floating);
    expect(
      light.pageTransitionsTheme.builders[TargetPlatform.android],
      isA<PredictiveBackPageTransitionsBuilder>(),
    );
    expect(
      light.pageTransitionsTheme.builders[TargetPlatform.iOS],
      isA<CupertinoPageTransitionsBuilder>(),
    );

    final chipShape = light.chipTheme.shape! as RoundedRectangleBorder;
    expect(chipShape.borderRadius, const BorderRadius.all(Radius.circular(8)));
  });

  testWidgets(
    'бейдж паспорта в тёмной теме берёт tertiary, не светлый зелёный',
    (tester) async {
      final dark = AppTheme.dark();
      await tester.pumpWidget(
        MaterialApp(
          theme: dark,
          locale: const Locale('ru'),
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: const Scaffold(body: PassportBadge()),
        ),
      );

      final text = tester.widget<Text>(find.text('Паспорт проверен'));
      expect(text.style?.color, dark.colorScheme.onTertiaryContainer);
      expect(text.style?.color, isNot(AppColors.success));
    },
  );
}
