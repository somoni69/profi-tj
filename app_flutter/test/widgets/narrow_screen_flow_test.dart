import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/core/router/app_router.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/core/theme/app_theme.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_draft_cubit.dart';
import 'package:profi_tj/features/orders/presentation/widgets/bid_card.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_store.dart';

class _MockOrders extends Mock implements OrdersRepository {}

class _MockSpecialists extends Mock implements SpecialistRepository {}

/// Телефон 360×740 dp с «чёлкой», стекло как на Android (без blur).
/// Настоящие маршруты и шрифт приложения: иначе ширина текста не та.
Future<GoRouter> _pumpPhone(
  WidgetTester tester, {
  double textScale = 1,
  Locale locale = const Locale('ru'),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 740);
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
  tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 16);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final router = buildRouter(getIt<AuthCubit>(), getIt<SettingsCubit>());
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      routerConfig: router,
      builder: (_, child) => LiquidGlassQuality(
        reduced: true,
        child: LiquidGlassBackdrop(child: child!),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _open(WidgetTester tester, GoRouter router, String path) async {
  router.push(path);
  await tester.pumpAndSettle();
}

double _barBottom(WidgetTester tester) =>
    tester.getRect(find.byType(LiquidGlassAppBar).last).bottom;

void main() {
  setUpAll(() async {
    final font = File('assets/fonts/Onest-Variable.ttf').readAsBytes();
    await (FontLoader(
      'Onest',
    )..addFont(font.then(ByteData.sublistView))).load();
  });
  tearDown(tearDownDependencies);

  group('Каталог', () {
    testWidgets('значок ниши соответствует смыслу', (tester) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await _pumpPhone(tester);

      const icons = {
        'cat-plumbing-electric': Icons.plumbing,
        'cat-appliances': Icons.kitchen_outlined,
        'cat-cleaning': Icons.cleaning_services_outlined,
        'cat-handyman': Icons.handyman_outlined,
        'cat-tutors': Icons.school_outlined,
      };
      for (final MapEntry(key: id, value: icon) in icons.entries) {
        expect(
          find.descendant(
            of: find.byKey(Key('category_$id')),
            matching: find.byIcon(icon),
          ),
          findsOneWidget,
          reason: id,
        );
      }
    });

    for (final (locale, hint) in [
      ('ru', 'Какая услуга нужна?'),
      ('tg', 'Кадом хизмат лозим аст?'),
    ]) {
      testWidgets('подсказка поиска целиком на 360 dp ($locale)', (
        tester,
      ) async {
        await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
        await _pumpPhone(tester, textScale: 1.3, locale: Locale(locale));

        final paragraph = tester.renderObject<RenderParagraph>(find.text(hint));
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(
          paragraph.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(paragraph.size.width),
        );
      });
    }
  });

  group('Содержимое не прячется под шапкой', () {
    testWidgets('шаги нового заказа', (tester) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');

      expect(
        tester.getRect(find.byKey(const ValueKey('step_icon_0_done'))).top,
        greaterThanOrEqualTo(_barBottom(tester)),
      );
    });

    testWidgets('первое сообщение чата', (tester) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await loginDemo();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/chat/chat-1?title=Фирдавс');

      expect(
        tester.getRect(find.textContaining('Могу приехать сегодня')).top,
        greaterThanOrEqualTo(_barBottom(tester)),
      );
    });

    testWidgets('под фильтром мастеров нет второго отступа', (tester) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/category/sub-washing/specialists');

      final gap =
          tester.getRect(find.byType(Card).first).top -
          tester.getRect(find.byKey(const Key('city_filter'))).bottom;
      expect(gap, inInclusiveRange(0, 40));
    });
  });

  testWidgets('клавиатура не закрывает последнее сообщение чата', (
    tester,
  ) async {
    await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
    await loginDemo();
    getIt<DemoStore>().messages['chat-1'] = [
      for (var i = 0; i < 30; i++)
        ChatMessage(
          id: 'm$i',
          senderId: 'spec-firdavs',
          body: 'Сообщение $i',
          createdAt: DateTime(2026, 12, 1, 10, i),
        ),
    ];
    final router = await _pumpPhone(tester);
    await _open(tester, router, '/chat/chat-1');
    expect(find.text('Сообщение 29'), findsOneWidget);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    expect(
      tester.getRect(find.text('Сообщение 29')).bottom,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(const Key('chat_input_field'))).top,
      ),
    );
  });

  group('Заказ', () {
    testWidgets('«Написать» открывает чат того мастера, чей отклик', (
      tester,
    ) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await loginDemo();
      // У каждого отклика свой тред; свежий (первый) — с Фирдавсом.
      final store = getIt<DemoStore>();
      store.threads = [
        ...store.threads,
        const ChatThread(
          id: 'chat-safarali',
          orderId: 'order-201',
          orderTitle: 'Течёт кран на кухне',
          interlocutorId: 'spec-safarali',
          interlocutorName: 'Сафаралӣ Ходжаев',
        ),
      ];
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/order-201');

      final write = find.byKey(const Key('write_bid_bid-302'));
      await tester.scrollUntilVisible(
        write,
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('order-content')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(write);
      await tester.pumpAndSettle();
      await tester.tap(write);
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/chat/chat-safarali',
      );
    });

    testWidgets('заголовок «Отклики мастеров» стоит над откликами', (
      tester,
    ) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await loginDemo();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/order-201');

      expect(
        tester.getRect(find.text('Отклики мастеров')).bottom,
        lessThan(tester.getRect(find.byType(BidCardWidget).first).top),
      );
    });

    testWidgets('мастер видит город и район, даже если адреса нет', (
      tester,
    ) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await loginDemo();
      await getIt<AuthCubit>().switchRole(UserRole.specialist);
      final order = getIt<DemoStore>().orders.firstWhere(
        (o) => o.id == 'order-102',
      );
      expect(order.addressText, isNull);
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/order-102');

      expect(
        find.descendant(
          of: find.byKey(const Key('order_location')),
          matching: find.textContaining('Душанбе'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('карточка отклика помещается при крупном шрифте', (
      tester,
    ) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await loginDemo();
      final router = await _pumpPhone(tester, textScale: 1.5);
      // Переполнение строки роняет тест само.
      await _open(tester, router, '/order/order-201');
      expect(find.byType(BidCardWidget), findsWidgets);
    });
  });

  group('От мастера к заказу', () {
    testWidgets('из анкеты — в новый заказ с его категорией', (tester) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/specialist/spec-khurshed');

      final create = find.byKey(const Key('specialist_create_order_button'));
      await tester.scrollUntilVisible(
        create,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(create);
      await tester.pumpAndSettle();
      expect(find.text('Позвонить'), findsNothing);
      await tester.tap(create);
      await tester.pumpAndSettle();

      // Ниша раскрыта, услуга мастера уже выбрана.
      expect(
        find.descendant(
          of: find.byKey(const Key('draft_subcategory_sub-ac')),
          matching: find.byIcon(Icons.check_circle),
        ),
        findsOneWidget,
      );
    });

    testWidgets('пустая категория предлагает создать заказ', (tester) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      final specialists = _MockSpecialists();
      when(
        () => specialists.list(
          categoryId: any(named: 'categoryId'),
          cityId: any(named: 'cityId'),
          query: any(named: 'query'),
          page: any(named: 'page'),
        ),
      ).thenAnswer((_) async => const Page<SpecialistCard>(items: []));
      await getIt.unregister<SpecialistRepository>();
      getIt.registerSingleton<SpecialistRepository>(specialists);

      final router = await _pumpPhone(tester);
      await _open(tester, router, '/category/sub-ac/specialists');
      await tester.tap(find.byKey(const Key('specialists_empty_create_order')));
      await tester.pumpAndSettle();

      expect(find.text('Новый заказ'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('draft_subcategory_sub-ac')),
          matching: find.byIcon(Icons.check_circle),
        ),
        findsOneWidget,
      );
    });

    testWidgets('новая категория поверх черновика видна на первом шаге', (
      tester,
    ) async {
      await setupDemoDependencies(
        initialPrefs: {
          'onboarding_done': true,
          OrderDraftCubit.draftKey: jsonEncode(
            const OrderDraftState(
              step: 2,
              categoryId: 'sub-math',
              title: 'Репетитор',
              description: 'Математика',
            ).toDraftJson(),
          ),
        },
      );
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create?categoryId=sub-ac');

      expect(find.byKey(const Key('next_step_button')), findsOneWidget);
      expect(find.byKey(const Key('draft_subcategory_sub-ac')), findsOneWidget);
    });

    testWidgets('с корневой нишей дальше не пускает: услуга не выбрана', (
      tester,
    ) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create?categoryId=cat-cleaning');

      await tester.tap(find.byKey(const Key('next_step_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('order_title_field')), findsNothing);
      // Причина у самого поля, а не общее «заполните поля».
      expect(
        tester
            .widget<Text>(find.byKey(const Key('field_error_category')))
            .data,
        'Выберите услугу',
      );
    });
  });

  group('Отклик мастера', () {
    Future<GoRouter> openSheet(WidgetTester tester, Failure? failure) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await loginDemo();
      await getIt<AuthCubit>().switchRole(UserRole.specialist);
      if (failure != null) {
        final order = getIt<DemoStore>().orders.firstWhere(
          (o) => o.id == 'order-101',
        );
        final orders = _MockOrders();
        when(() => orders.byId(any())).thenAnswer((_) async => order);
        when(() => orders.bidsForOrder(any(), page: any(named: 'page')))
            .thenAnswer((_) async => const Page<Bid>(items: []));
        when(
          () => orders.createBid(
            any(),
            proposedPrice: any(named: 'proposedPrice'),
            message: any(named: 'message'),
            idempotencyKey: any(named: 'idempotencyKey'),
          ),
        ).thenAnswer((_) async => throw failure);
        when(
          () => orders.feed(
            categoryId: any(named: 'categoryId'),
            cityId: any(named: 'cityId'),
            districtId: any(named: 'districtId'),
            page: any(named: 'page'),
          ),
        ).thenAnswer((_) async => Page<Order>(items: [order]));
        await getIt.unregister<OrdersRepository>();
        getIt.registerSingleton<OrdersRepository>(orders);
      }
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/order-101');
      await tester.tap(find.byKey(const Key('feed_order_bid_button')));
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('пустой комментарий: причина у поля, форма над клавиатурой', (
      tester,
    ) async {
      await openSheet(tester, null);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      final submit = find.byKey(const Key('bid_submit_button'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Напишите сообщение клиенту'), findsOneWidget);
    });

    testWidgets('отказ сервера виден в самой шторке', (tester) async {
      await openSheet(
        tester,
        const ValidationFailure(
          errors: {
            'order': ['Вы уже откликались на этот заказ'],
          },
        ),
      );
      await tester.enterText(
        find.byKey(const Key('bid_message_field')),
        'Приеду сегодня',
      );
      await tester.tap(find.byKey(const Key('bid_submit_button')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('bid_error_text'))).data,
        'Вы уже откликались на этот заказ',
      );
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('«назад» с пакетов возвращает к отклику на заказ', (tester) async {
      final router = await openSheet(
        tester,
        const PaymentRequiredFailure(),
      );
      await tester.enterText(
        find.byKey(const Key('bid_message_field')),
        'Приеду сегодня',
      );
      await tester.tap(find.byKey(const Key('bid_submit_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bid_plans_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('buy_plan_usto')), findsOneWidget);

      expect(router.canPop(), isTrue);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Приеду сегодня'), findsOneWidget);
      expect(find.byKey(const ValueKey('order-content')), findsOneWidget);
    });
  });

  for (final locale in ['ru', 'tg']) {
    testWidgets('переключатель роли помещается при крупном шрифте ($locale)', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await loginDemo();
      final router = await _pumpPhone(
        tester,
        textScale: 1.5,
        locale: Locale(locale),
      );
      router.go('/home/profile');
      await tester.pumpAndSettle();

      final control = tester.getRect(find.byKey(const Key('role_switch')));
      final label = tester.getRect(
        find.text(locale == 'ru' ? 'Я специалист' : 'Ман мутахассис'),
      );
      expect(label.right, lessThanOrEqualTo(control.right));
      // TalkBack объявляет, какая роль выбрана.
      expect(
        tester.getSemantics(
          find.text(locale == 'ru' ? 'Я заказчик' : 'Ман фармоишгар'),
        ),
        isSemantics(isButton: true, isSelected: true),
      );
      semantics.dispose();
    });
  }
}
