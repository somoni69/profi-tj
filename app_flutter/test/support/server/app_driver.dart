import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/l10n/gen/app_localizations.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/router/app_router.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/core/theme/app_theme.dart';
import 'package:profi_tj/core/utils/image_picker_service.dart';
import 'package:profi_tj/core/widgets/common_widgets.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';

/// Тексты приложения. Проверки сверяются с ними, а не со строками: правка слов
/// не должна ломать тесты про сбои.
final AppL10n ru = lookupAppL10n(const Locale('ru'));

/// Телефон 360×740 с настоящими маршрутами приложения.
class AppDriver {
  AppDriver(this.tester, this.router, {this.quick = false});

  final WidgetTester tester;
  final GoRouter router;

  /// Ждать тремя кадрами, а не десятком. Для проверок без движения: матрице
  /// сбоев кадры обходились дороже всего остального.
  final bool quick;

  static Future<AppDriver> start(
    WidgetTester tester, {
    bool quick = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 16);
    addTearDown(tester.view.reset);

    final settings = getIt<SettingsCubit>();
    final router = buildRouter(getIt<AuthCubit>(), settings);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      StreamBuilder<SettingsState>(
        stream: settings.stream,
        initialData: settings.state,
        builder: (context, snapshot) => MaterialApp.router(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: snapshot.data!.themeMode,
          locale: snapshot.data!.locale,
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          routerConfig: router,
          builder: (_, child) => LiquidGlassQuality(
            reduced: true,
            child: LiquidGlassBackdrop(child: child!),
          ),
        ),
      ),
    );
    final app = AppDriver(tester, router, quick: quick);
    quick ? await app.settle() : await tester.pumpAndSettle();
    return app;
  }

  Future<void> open(String path) async {
    path.startsWith('/home/') ? router.go(path) : unawaited(router.push(path));
    await settle();
  }

  /// Подождать, не полагаясь на конец анимаций: индикатор может крутиться.
  Future<void> settle([Duration time = const Duration(seconds: 1)]) async {
    final step = quick ? time ~/ 3 : const Duration(milliseconds: 200);
    for (var passed = Duration.zero; passed < time; passed += step) {
      await tester.pump(step);
    }
  }

  /// То же, когда приложение читает файлы: им нужны настоящие часы.
  /// [until] заканчивает ожидание раньше.
  Future<void> settleIo({bool Function()? until}) async {
    for (var i = 0; i < 12; i++) {
      if (until?.call() ?? false) return;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(Object target) async {
    final finder = switch (target) {
      Finder() => target,
      String() => find.byKey(Key(target)),
      _ => throw ArgumentError(target),
    };
    // Уже на виду — не прокручиваем: иначе кнопка уехала бы под шапку.
    if (finder.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(finder.first);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(finder.first);
    await settle(const Duration(milliseconds: 600));
  }

  Future<void> scrollTo(String key, String scrollable) async {
    await tester.scrollUntilVisible(
      find.byKey(Key(key)),
      150,
      scrollable: find
          .descendant(
            of: find.byKey(ValueKey(scrollable)),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await settle(const Duration(milliseconds: 300));
  }

  Future<void> enter(String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Что-то ещё крутится: человек ждёт.
  bool get busy =>
      find.byType(LoadingView).evaluate().isNotEmpty ||
      find
          .byType(CircularProgressIndicator)
          .evaluate()
          // Картинка чата в тесте не загрузится никогда.
          .any(
            (spinner) =>
                spinner.findAncestorWidgetOfExactType<CachedNetworkImage>() ==
                null,
          ) ||
      find.byType(LinearProgressIndicator).evaluate().isNotEmpty;

  Set<String> get texts => {
    for (final element in find.byType(Text).evaluate())
      if (element.widget case Text(:final data?)) data,
  };

  String get location =>
      router.routerDelegate.currentConfiguration.last.matchedLocation;
}

/// Временная папка вместо платформенного канала.
Directory mockPathProvider() {
  final dir = Directory.systemTemp.createTempSync('profi_cache');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (_) async => dir.path);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  return dir;
}

/// Галерея, которая сразу отдаёт заранее созданный снимок.
class FakePicker implements ImagePickerService {
  FakePicker(this.path);

  final String path;

  @override
  Future<String?> pick(ImageSource source) async => path;

  static String install() {
    final dir = Directory.systemTemp.createTempSync('profi_photo');
    addTearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final file = File('${dir.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
    getIt
      ..unregister<ImagePickerService>()
      ..registerSingleton<ImagePickerService>(FakePicker(file.path));
    return file.path;
  }
}
