import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:profi_tj/core/di/injection.dart';
import '../support/demo/demo_store.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:profi_tj/core/theme/app_theme.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/demo/demo_dependencies.dart';

/// Demo-DI без platform channels: mock SharedPreferences + InMemoryTokenStorage.
Future<void> setupDemoDependencies({Map<String, Object> initialPrefs = const {}}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final prefs = await SharedPreferences.getInstance();
  await configureDependencies(
    prefs: prefs,
    tokenStorage: InMemoryTokenStorage(),
    registerData: registerDemoRepositories,
  );
}

Future<void> tearDownDependencies() => getIt.reset();

/// Логин demo-пользователя (телефон любой +992, код 1111).
Future<void> loginDemo({String phone = '+992901234567'}) async {
  final session = getIt<DemoStore>().login(phone);
  await getIt<AuthCubit>().onLoggedIn(session);
}

/// Обёртка с локализацией для изолированных widget-тестов.
Widget wrapWithL10n(Widget child, {Locale locale = const Locale('ru')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppL10n.supportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
    home: child,
  );
}

/// Обёртка с GoRouter: проверка навигации (push) из экрана.
/// Вынесена сюда, чтобы тестовые файлы не тянули package:flutter/material.dart.
Widget wrapWithRouter(GoRouter router, {Locale locale = const Locale('ru')}) {
  return MaterialApp.router(
    routerConfig: router,
    locale: locale,
    supportedLocales: AppL10n.supportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
  );
}

/// Обёртка с темой и стеклянным фоном для компонентных glass-тестов.
/// Флаги доступности включают solid-fallback стекла.
Widget wrapWithGlass(
  Widget child, {
  Locale locale = const Locale('ru'),
  ThemeData? theme,
  bool accessibleNavigation = false,
  bool highContrast = false,
}) {
  return MaterialApp(
    theme: theme ?? AppTheme.light(),
    locale: locale,
    supportedLocales: AppL10n.supportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
    builder: (context, navigator) {
      final media = MediaQuery.of(context);
      return MediaQuery(
        data: media.copyWith(
          accessibleNavigation: accessibleNavigation,
          highContrast: highContrast,
        ),
        child: LiquidGlassBackdrop(child: navigator!),
      );
    },
    home: child,
  );
}