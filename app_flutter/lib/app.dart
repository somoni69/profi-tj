import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/a11y/large_text.dart';
import 'core/di/injection.dart';
import 'core/glass/liquid_glass.dart';
import 'core/l10n/l10n.dart';
import 'core/push/push_message.dart';
import 'core/router/app_router.dart';
import 'core/router/photo_recovery.dart';
import 'core/settings/settings_cubit.dart';
import 'core/splash/service_splash.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/notifications/presentation/cubit/unread_cubit.dart';
import 'features/notifications/presentation/push_navigator.dart';

class ProfiApp extends StatefulWidget {
  const ProfiApp({super.key});

  /// Память под уже показанные картинки. Штатные 100 МБ на телефоне с 2 ГБ
  /// заполняли восемь фото, открытых на весь экран (по 13 МБ). Миниатюра
  /// занимает 0,2 МБ: списку хватает с запасом.
  static const int imageCacheBytes = 48 << 20;

  @override
  State<ProfiApp> createState() => _ProfiAppState();
}

class _ProfiAppState extends State<ProfiApp> with WidgetsBindingObserver {
  late final AuthCubit _authCubit = getIt<AuthCubit>();
  late final SettingsCubit _settingsCubit = getIt<SettingsCubit>();
  late final GoRouter _router = buildRouter(_authCubit, _settingsCubit);
  final UnreadCubit _unread = getIt<UnreadCubit>();
  PushNavigator? _pushNavigator;

  /// Темы собираем один раз: новая не равна прежней (в ней функции), и любая
  /// запись настроек запускала переход темы — всё приложение перестраивалось
  /// на каждом из его кадров.
  late final ThemeData _light = AppTheme.light();
  late final ThemeData _dark = AppTheme.dark();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PaintingBinding.instance.imageCache.maximumSizeBytes =
        ProfiApp.imageCacheBytes;
    if (getIt.isRegistered<PushMessageSource>()) {
      _pushNavigator = PushNavigator(
        source: getIt<PushMessageSource>(),
        router: _router,
        auth: _authCubit,
        settings: _settingsCubit,
        unread: _unread,
      )..start();
    }
    unawaited(restoreLostPhoto(_router));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pushNavigator?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // Запустились без сети — профиль сверяем, когда человек вернулся.
    _authCubit.refreshIfStale();
    _unread.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>.value(value: _authCubit),
        BlocProvider<SettingsCubit>.value(value: _settingsCubit),
      ],
      child: BlocBuilder<SettingsCubit, SettingsState>(
        bloc: _settingsCubit,
        builder: (context, settings) {
          return MaterialApp.router(
            title: 'Profi TJ',
            debugShowCheckedModeBanner: false,
            theme: _light,
            // Тёмная собирается, когда её включили, а не при каждом запуске.
            darkTheme: settings.themeMode == ThemeMode.light ? null : _dark,
            themeMode: settings.themeMode,
            locale: settings.locale,
            supportedLocales: AppL10n.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            localeResolutionCallback: (locale, supported) {
              if (locale != null) {
                for (final s in supported) {
                  if (s.languageCode == locale.languageCode) return s;
                }
              }
              return const Locale('ru');
            },
            routerConfig: _router,
            builder: (context, child) => LiquidGlassQuality(
              reduced: Platform.isAndroid,
              child: BlocSelector<AuthCubit, AuthState, bool>(
                bloc: _authCubit,
                selector: (auth) => auth.status != AuthStatus.initializing,
                builder: (context, ready) => ServiceSplash(
                  ready: ready,
                  child: LiquidGlassBackdrop(
                    child: AppTextScale(
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
