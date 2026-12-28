import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/router/app_router.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/auth/presentation/pages/auth_page.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_draft_cubit.dart';
import 'package:profi_tj/features/orders/presentation/pages/create_order_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_store.dart';

const _draft =
    '{"step":2,"category_id":"sub-plumber","title":"Течёт кран",'
    '"description":"Капает на кухне","city_id":"city-dushanbe",'
    '"address":"ул. Рудаки 10"}';

/// Настоящие маршруты приложения: ошибка возврата после входа жила в стыке
/// AuthCubit, GoRouter и Navigator, по отдельности они работали.
Future<GoRouter> _pumpApp(WidgetTester tester, {String? draft}) async {
  await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
  if (draft != null) {
    await getIt<SharedPreferences>().setString(OrderDraftCubit.draftKey, draft);
  }
  final router = buildRouter(getIt<AuthCubit>(), getIt<SettingsCubit>());
  addTearDown(router.dispose);
  await tester.pumpWidget(wrapWithRouter(router));
  await tester.pumpAndSettle();
  return router;
}

/// Пути экранов в стеке, снизу вверх.
List<String> _stack(GoRouter router) => [
  for (final match in router.routerDelegate.currentConfiguration.matches)
    _leaf(match).matchedLocation,
];

RouteMatchBase _leaf(RouteMatchBase match) =>
    match is ShellRouteMatch ? _leaf(match.matches.last) : match;

Future<void> _requestCode(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('phone_field')), '901234567');
  await tester.tap(find.text('Получить код'));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump();
}

Future<void> _enterCode(WidgetTester tester, [String code = '1111']) async {
  await tester.enterText(find.byKey(const Key('code_field')), code);
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester) async {
  await _requestCode(tester);
  await _enterCode(tester);
  expect(getIt<AuthCubit>().state.isAuthenticated, isTrue);
  expect(find.byType(AuthPage), findsNothing);
}

void main() {
  tearDown(tearDownDependencies);

  testWidgets('черновик: вход возвращает к нему, заказ создаётся один раз', (
    tester,
  ) async {
    final router = await _pumpApp(tester, draft: _draft);
    router.push('/order/create');
    await tester.pumpAndSettle();
    final before = getIt<DemoStore>().orders.length;

    await tester.tap(find.byKey(const Key('publish_order_button')));
    await tester.pumpAndSettle();
    expect(find.byType(AuthPage), findsOneWidget);
    // Снекбар «нужен вход» не должен перекрывать кнопки.
    await tester.pump(const Duration(seconds: 5));
    await _login(tester);

    expect(_stack(router), ['/home/main', '/order/create']);
    expect(find.byType(CreateOrderPage), findsOneWidget);
    expect(find.text('ул. Рудаки 10'), findsOneWidget);
    expect(getIt<DemoStore>().orders, hasLength(before));

    final publish = find.byKey(const Key('publish_order_button'));
    await tester.tap(publish);
    await tester.tap(publish, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(getIt<DemoStore>().orders, hasLength(before + 1));
    final created = getIt<DemoStore>().orders.firstWhere(
      (order) => order.title == 'Течёт кран',
    );
    expect(created.addressText, 'ул. Рудаки 10');
    // После публикации «назад» ведёт на главную, а не в пустую форму.
    expect(_stack(router), ['/home/main', '/order/${created.id}']);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_stack(router), ['/home/main']);
    expect(find.byType(AuthPage), findsNothing);
  });

  testWidgets('неверный код, потом верный: возврат тот же', (tester) async {
    final router = await _pumpApp(tester, draft: _draft);
    router.push('/order/create');
    await tester.pumpAndSettle();
    router.push('/auth?returnTo=%2Forder%2Fcreate');
    await tester.pumpAndSettle();
    await _requestCode(tester);

    await tester.enterText(find.byKey(const Key('code_field')), '0000');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Неверный код'), findsOneWidget);
    expect(_stack(router).last, '/auth');

    await _enterCode(tester);
    expect(_stack(router), ['/home/main', '/order/create']);
    expect(find.text('ул. Рудаки 10'), findsOneWidget);
  });

  testWidgets('анкета мастера: вход возвращает на неё, push завершается', (
    tester,
  ) async {
    final router = await _pumpApp(tester);
    router.push('/specialist/spec-firdavs');
    await tester.pumpAndSettle();
    var closed = false;
    router
        .push('/auth?returnTo=%2Fspecialist%2Fspec-firdavs')
        .then((_) => closed = true);
    await tester.pumpAndSettle();
    await _login(tester);

    expect(_stack(router), ['/home/main', '/specialist/spec-firdavs']);
    expect(closed, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_stack(router), ['/home/main']);
  });

  for (final link in [
    '/chat/chat-1?title=A',
    '/order/order-1',
    '/verification',
  ]) {
    testWidgets('закрытая ссылка $link: вход, экран, «назад» на главную', (
      tester,
    ) async {
      final router = await _pumpApp(tester);
      router.push(link);
      await tester.pumpAndSettle();
      expect(find.byType(AuthPage), findsOneWidget);
      await _login(tester);

      final path = Uri.parse(link).path;
      expect(_stack(router), ['/home/main', path]);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_stack(router), ['/home/main']);
    });

    testWidgets('$link как первый экран: «назад» всё равно на главную', (
      tester,
    ) async {
      final router = await _pumpApp(tester);
      router.go(link);
      await tester.pumpAndSettle();
      expect(_stack(router), ['/auth']);
      await _login(tester);

      expect(_stack(router), ['/home/main', Uri.parse(link).path]);
    });
  }

  for (final (tab, path) in [
    (1, '/home/second'),
    (2, '/home/third'),
    (3, '/home/profile'),
  ]) {
    testWidgets('вход с вкладки $path возвращает на неё', (tester) async {
      final router = await _pumpApp(tester);
      await tester.tap(find.byKey(Key('nav_tab_$tab')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();
      await _login(tester);

      expect(_stack(router), [path]);
      expect(find.text('Войти'), findsNothing);
    });
  }

  testWidgets('двойное нажатие «Войти»: второй экран входа не остаётся', (
    tester,
  ) async {
    final router = await _pumpApp(tester);
    router.push('/order/create');
    await tester.pumpAndSettle();
    router
      ..push('/auth?returnTo=%2Forder%2Fcreate')
      ..push('/auth?returnTo=%2Forder%2Fcreate');
    await tester.pumpAndSettle();
    expect(_stack(router), ['/home/main', '/order/create', '/auth', '/auth']);
    await _login(tester);

    expect(_stack(router), ['/home/main', '/order/create']);
  });

  testWidgets('смена роли и темы не пересоздаёт открытые экраны', (
    tester,
  ) async {
    final router = await _pumpApp(tester);
    await loginDemo();
    await tester.pumpAndSettle();
    var closed = false;
    router.push('/settings').then((_) => closed = true);
    await tester.pumpAndSettle();

    await getIt<AuthCubit>().switchRole(UserRole.specialist);
    await getIt<SettingsCubit>().setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(_stack(router), ['/home/main']);
  });
}
