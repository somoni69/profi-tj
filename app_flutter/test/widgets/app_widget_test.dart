import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:profi_tj/app.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/auth/presentation/pages/auth_page.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/presentation/pages/order_details_page.dart';
import 'package:profi_tj/features/orders/presentation/widgets/bid_sheet.dart';
import 'package:profi_tj/features/profile/presentation/pages/report_page.dart';
import 'package:profi_tj/features/specialist/presentation/pages/specialist_page.dart';
import 'package:profi_tj/features/specialist/presentation/pages/specialists_page.dart';

import '../helpers/harness.dart';

void main() {
  tearDown(tearDownDependencies);

  group('Guest-режим', () {
    testWidgets('каталог доступен без входа, виден бейдж «Демо-режим»', (
      tester,
    ) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await tester.pumpWidget(const ProfiApp());
      await tester.pumpAndSettle();

      // AppBar каталога — брендовое лого (brand-кит), не текст.
      expect(find.bySemanticsLabel('Profi TJ'), findsOneWidget);
      expect(find.text('Демо-режим'), findsWidgets);
      expect(find.text('Сантехника и электрика'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('create_order_button')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('create_order_button')), findsOneWidget);
      // Guest: нижняя навигация клиентская.
      // Expanding label: подпись видна только у активной вкладки.
      expect(find.text('Поиск'), findsOneWidget);
      expect(find.text('Мои заказы'), findsNothing);
      expect(find.text('Чаты'), findsNothing);
      expect(find.text('Профиль'), findsNothing);
    });

    testWidgets('вкладка «Мои заказы» для guest → экран «Нужен вход»', (
      tester,
    ) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await tester.pumpWidget(const ProfiApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('nav_tab_1')));
      await tester.pumpAndSettle();
      expect(find.text('Нужен вход'), findsOneWidget);
    });

    testWidgets('список мастеров рендерится без авторизации', (tester) async {
      await setupDemoDependencies();
      await tester.pumpWidget(
        wrapWithL10n(
          const SpecialistsPage(categoryId: 'cat-plumbing-electric'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Мастера'), findsOneWidget);
      expect(find.text('Фирдавс Раҳимов'), findsOneWidget);
      expect(find.text('Паспорт проверен'), findsWidgets);
    });
  });

  group('Ролевая навигация', () {
    testWidgets('переключение на специалиста меняет вкладки', (tester) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await tester.pumpWidget(const ProfiApp());
      await tester.pumpAndSettle();
      expect(find.text('Поиск'), findsOneWidget);

      await loginDemo();
      await getIt<AuthCubit>().switchRole(UserRole.specialist);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('bottom_nav')),
          matching: find.text('Лента заказов'),
        ),
        findsOneWidget,
      );
      expect(find.text('Мои отклики'), findsNothing);
      expect(find.text('Кошелёк'), findsNothing);
      expect(find.text('Поиск'), findsNothing);
      // Лента показывает демо-заказы.
      expect(find.text('Починить стиральную машину Samsung'), findsOneWidget);
    });

    testWidgets('из ленты открывается заказ (маршрут прокидывает чат)', (
      tester,
    ) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await tester.pumpWidget(const ProfiApp());
      await tester.pumpAndSettle();

      await loginDemo();
      await getIt<AuthCubit>().switchRole(UserRole.specialist);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.text('Починить стиральную машину Samsung').first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Починить стиральную машину Samsung').first);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('order-content')), findsOneWidget);
    });
  });

  group('Локализация', () {
    testWidgets('переключение ru → tg меняет строки интерфейса', (
      tester,
    ) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await tester.pumpWidget(const ProfiApp());
      await tester.pumpAndSettle();
      expect(find.text('Сантехника и электрика'), findsOneWidget);

      await getIt<SettingsCubit>().setLocale('tg');
      await tester.pumpAndSettle();
      // Категории и вкладка переключились на таджикский.
      expect(find.text('Сантехника ва барқ'), findsOneWidget);
      expect(find.text('Ҷустуҷӯ'), findsOneWidget);
      expect(find.text('Сантехника и электрика'), findsNothing);
    });
  });

  group('Auth-экран', () {
    testWidgets('demo-подсказка «код 1111» после отправки телефона', (
      tester,
    ) async {
      await setupDemoDependencies();
      await tester.pumpWidget(wrapWithL10n(const AuthPage()));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('phone_field')),
        '+992901234567',
      );
      await tester.tap(find.text('Получить код'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();

      expect(find.byKey(const Key('code_field')), findsOneWidget);
      expect(find.byKey(const Key('otp_demo_hint')), findsOneWidget);
      expect(find.text('Демо-режим: код 1111'), findsOneWidget);
    });

    testWidgets('неверный PIN → ошибка; «Изменить номер» → шаг телефона', (
      tester,
    ) async {
      await setupDemoDependencies();
      await tester.pumpWidget(wrapWithL10n(const AuthPage()));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('phone_field')),
        '+992901234567',
      );
      await tester.tap(find.text('Получить код'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();

      await tester.enterText(find.byKey(const Key('code_field')), '0000');
      await tester.pump();
      expect(find.text('Неверный код'), findsOneWidget);

      await tester.tap(find.byKey(const Key('change_number_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byKey(const Key('phone_field')), findsOneWidget);
    });

    testWidgets('PIN 1111 авто-отправка → вход и переход на главный', (
      tester,
    ) async {
      await setupDemoDependencies();
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const AuthPage()),
          GoRoute(
            path: '/home/main',
            builder: (_, _) =>
                const Scaffold(body: Center(child: Text('HOME'))),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ru'),
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('phone_field')),
        '+992901234567',
      );
      await tester.tap(find.text('Получить код'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();

      await tester.enterText(find.byKey(const Key('code_field')), '1111');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(getIt<AuthCubit>().state.isAuthenticated, isTrue);
      expect(find.text('HOME'), findsOneWidget);
    });
  });

  group('Жалоба на заказ', () {
    testWidgets('на экране заказа есть кнопка «Пожаловаться»', (tester) async {
      await setupDemoDependencies();
      await tester.pumpWidget(
        wrapWithL10n(const OrderDetailsPage(orderId: 'order-1')),
      );
      await tester.pump();
      expect(find.byKey(const Key('report_order_button')), findsOneWidget);
    });
  });

  group('Жалоба гостя', () {
    testWidgets('гость открывает жалобу на анкету без входа', (tester) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      final router = GoRouter(
        initialLocation: '/specialist/spec-firdavs',
        routes: [
          GoRoute(
            path: '/specialist/:id',
            builder: (_, state) =>
                SpecialistPage(specialistId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/report/:type/:id',
            builder: (_, state) => ReportPage(
              reportableType: state.pathParameters['type']!,
              reportableId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: '/auth',
            builder: (_, _) => const Scaffold(body: Center(child: Text('AUTH'))),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ru'),
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
        ),
      );
      await tester.pumpAndSettle();

      expect(getIt<AuthCubit>().state.isGuest, isTrue);
      await tester.tap(find.byKey(const Key('report_specialist_button')));
      await tester.pumpAndSettle();

      // POST /reports — public: гостя не выкидывает на экран входа.
      expect(find.text('AUTH'), findsNothing);
      expect(find.byType(ReportPage), findsOneWidget);
    });
  });

  group('Модалка отклика', () {
    testWidgets('показывает списание цены лида и правило «бонус первым»', (
      tester,
    ) async {
      await setupDemoDependencies();
      final order = Order(
        id: 'order-test',
        title: 'Течёт кран',
        description: 'Замена крана',
        categoryId: 'sub-plumber',
        categoryLeadPrice: 5,
        createdAt: DateTime(2026, 1, 1),
        clientId: 'client-1',
      );
      await tester.pumpWidget(
        wrapWithL10n(Scaffold(body: BidSheet(order: order))),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bid_cost_notice')), findsOneWidget);
      expect(
        find.text('Спишется 5.00 сомони за отклик'),
        findsOneWidget,
      );
      expect(
        find.text('Бонусный баланс списывается первым'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('bid_price_field')), findsOneWidget);
      expect(find.byKey(const Key('bid_message_field')), findsOneWidget);
    });
  });
}
