import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/core/router/app_router.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/core/theme/app_theme.dart';
import 'package:profi_tj/core/utils/image_picker_service.dart';
import 'package:profi_tj/core/widgets/common_widgets.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_draft_cubit.dart';
import 'package:profi_tj/features/orders/presentation/pages/create_order_page.dart';
import 'package:profi_tj/features/orders/presentation/widgets/bid_card.dart';
import 'package:profi_tj/core/widgets/photo_viewer.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_orders_repository.dart';
import '../support/demo/demo_specialist_repository.dart';
import '../support/demo/demo_store.dart';

/// Демо-заказы с управляемыми сбоями.
class _Orders extends DemoOrdersRepository {
  _Orders(super.store);

  Failure? createFailure;
  Failure? reviewFailure;
  Failure? byIdFailure;
  Completer<void>? createGate;
  int createCalls = 0;
  int chooseCalls = 0;

  @override
  Future<Order> create({
    required String categoryId,
    required String cityId,
    String? districtId,
    required String title,
    required String description,
    double? budget,
    String? addressText,
    DateTime? desiredDate,
    required Urgency urgency,
    List<String> photoPaths = const [],
    String? idempotencyKey,
  }) async {
    createCalls++;
    await createGate?.future;
    if (createFailure case final failure?) throw failure;
    return super.create(
      categoryId: categoryId,
      cityId: cityId,
      districtId: districtId,
      title: title,
      description: description,
      budget: budget,
      addressText: addressText,
      desiredDate: desiredDate,
      urgency: urgency,
      photoPaths: photoPaths,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<Order> byId(String orderId) async {
    if (byIdFailure case final failure?) throw failure;
    return super.byId(orderId);
  }

  @override
  Future<Order> choose(String orderId, String bidId) {
    chooseCalls++;
    return super.choose(orderId, bidId);
  }

  @override
  Future<void> leaveReview(
    String orderId, {
    required int rating,
    String? comment,
  }) async {
    if (reviewFailure case final failure?) throw failure;
    return super.leaveReview(orderId, rating: rating, comment: comment);
  }

  @override
  Future<Order> complete(
    String orderId, {
    required int rating,
    String? comment,
  }) async {
    if (reviewFailure case final failure?) throw failure;
    return super.complete(orderId, rating: rating, comment: comment);
  }
}

/// Мастера: ответы по городам приходят, когда их отпустит тест.
class _Specialists extends DemoSpecialistRepository {
  _Specialists(super.store);

  final gates = <String?, Completer<void>>{};
  final failures = <String?, Failure>{};

  @override
  Future<Page<SpecialistCard>> list({
    String? categoryId,
    String? cityId,
    String? query,
    int page = 1,
  }) async {
    await gates[cityId]?.future;
    if (failures[cityId] case final failure?) throw failure;
    return super.list(categoryId: categoryId, cityId: cityId);
  }
}

class _Picker implements ImagePickerService {
  _Picker(this.reply);

  Future<String?> Function() reply;
  int calls = 0;

  @override
  Future<String?> pick(ImageSource source) {
    calls++;
    return reply();
  }
}

Future<GoRouter> _pumpPhone(
  WidgetTester tester, {
  double textScale = 1,
  Locale locale = const Locale('ru'),
  bool dark = false,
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
      theme: dark ? AppTheme.dark() : AppTheme.light(),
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
  unawaited(router.push(path));
  await tester.pumpAndSettle();
}

String _location(GoRouter router) =>
    router.routerDelegate.currentConfiguration.last.matchedLocation;

/// Системная кнопка (или жест) «назад» Android.
Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Key key, String contentKey) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    200,
    scrollable: find
        .descendant(
          of: find.byKey(ValueKey(contentKey)),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await _center(tester, find.byKey(key));
}

/// Середина экрана: у верхнего края элемент уходит под стеклянную шапку.
Future<void> _center(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _setup({
  OrderDraftState? draft,
  bool loggedIn = false,
}) async {
  await setupDemoDependencies(
    initialPrefs: {
      'onboarding_done': true,
      if (draft != null)
        OrderDraftCubit.draftKey: jsonEncode(draft.toDraftJson()),
    },
  );
  if (loggedIn) await loginDemo();
}

Future<_Orders> _controlOrders() async {
  final orders = _Orders(getIt<DemoStore>());
  await getIt.unregister<OrdersRepository>();
  getIt.registerSingleton<OrdersRepository>(orders);
  return orders;
}

Future<_Specialists> _controlSpecialists() async {
  final specialists = _Specialists(getIt<DemoStore>());
  await getIt.unregister<SpecialistRepository>();
  getIt.registerSingleton<SpecialistRepository>(specialists);
  return specialists;
}

const _readyDraft = OrderDraftState(
  step: 2,
  categoryId: 'sub-plumber',
  title: 'Течёт кран',
  description: 'Капает на кухне',
  cityId: 'city-dushanbe',
);


Finder _error(String field) => find.byKey(Key('field_error_$field'));

void main() {
  setUpAll(() async {
    final font = File('assets/fonts/Onest-Variable.ttf').readAsBytes();
    await (FontLoader(
      'Onest',
    )..addFont(font.then(ByteData.sublistView))).load();
  });
  tearDown(tearDownDependencies);

  group('Новый заказ: ошибка у поля при каждом нажатии', () {
    testWidgets('шаг 1: услуга не выбрана', (tester) async {
      await _setup();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');

      for (var press = 0; press < 2; press++) {
        await _tap(tester, const Key('next_step_button'));
        expect(_error('category'), findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget, reason: 'нажатие $press');
        // Снекбар ушёл — следующее нажатие обязано показать его снова.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
      }

      await tester.tap(find.byKey(const Key('draft_category_cat-cleaning')));
      await tester.pumpAndSettle();
      await _tap(
        tester,
        const Key('draft_subcategory_sub-apartment-cleaning'),
      );
      expect(_error('category'), findsNothing);
      // Подсказка прошлого шага не висит над следующим.
      await _tap(tester, const Key('next_step_button'));
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byKey(const Key('order_title_field')), findsOneWidget);
    });

    testWidgets('шаг 2: пустые заголовок и описание', (tester) async {
      await _setup(
        draft: const OrderDraftState(step: 1, categoryId: 'sub-plumber'),
      );
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');

      for (var press = 0; press < 2; press++) {
        FocusManager.instance.primaryFocus?.unfocus();
        await _tap(tester, const Key('next_step_button'));
        expect(find.text('Напишите, что нужно сделать'), findsOneWidget);
        expect(find.text('Напишите подробности'), findsOneWidget);
        // Курсор уже в первом поле с ошибкой.
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('order_title_field')))
              .focusNode!
              .hasFocus,
          isTrue,
          reason: 'нажатие $press',
        );
      }

      // Исправленное поле перестаёт краснеть, второе ждёт своей очереди.
      await tester.enterText(
        find.byKey(const Key('order_title_field')),
        'Течёт кран',
      );
      await tester.pumpAndSettle();
      expect(find.text('Напишите, что нужно сделать'), findsNothing);
      expect(find.text('Напишите подробности'), findsOneWidget);
    });

    testWidgets('шаг 3: без города публикация каждый раз называет причину', (
      tester,
    ) async {
      await _setup(
        draft: const OrderDraftState(
          step: 2,
          categoryId: 'sub-plumber',
          title: 'Течёт кран',
          description: 'Капает',
        ),
        loggedIn: true,
      );
      final orders = await _controlOrders();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');

      for (var press = 0; press < 2; press++) {
        await _tap(tester, const Key('publish_order_button'));
        expect(tester.widget<Text>(_error('city')).data, 'Выберите город');
        final snackBar = find.byType(SnackBar);
        expect(snackBar, findsOneWidget, reason: 'нажатие $press');
        // Снекбар не ложится на кнопку: повторное нажатие попадает в неё.
        expect(
          tester.getRect(snackBar).bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byKey(const Key('publish_order_button'))).top,
          ),
        );
      }
      expect(orders.createCalls, 0);

      await _tap(tester, const Key('draft_city_dropdown'));
      await tester.tap(find.text('Душанбе').last);
      await tester.pumpAndSettle();
      expect(_error('city'), findsNothing);
    });

    testWidgets('бюджет словами не теряется молча', (tester) async {
      await _setup(
        draft: _readyDraft.copyWith(budgetInput: 'сто'),
        loggedIn: true,
      );
      final orders = await _controlOrders();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');
      await _tap(tester, const Key('publish_order_button'));

      expect(orders.createCalls, 0);
      expect(
        find.text('Введите сумму цифрами, например 300'),
        findsOneWidget,
      );
    });

    testWidgets('прошедшую дату видно, можно сменить и убрать', (tester) async {
      await _setup(
        draft: _readyDraft.copyWith(desiredDate: DateTime(2020)),
        loggedIn: true,
      );
      final orders = await _controlOrders();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');
      await _tap(tester, const Key('publish_order_button'));
      expect(_error('date'), findsOneWidget);
      expect(orders.createCalls, 0);

      // Календарь с датой раньше первой допустимой падал бы на assert.
      await _tap(tester, const Key('order_date_button'));
      expect(find.byType(CalendarDatePicker), findsOneWidget);
      await _systemBack(tester);

      await _tap(tester, const Key('order_date_clear'));
      expect(_error('date'), findsNothing);
      expect(find.text('Выбрать дату'), findsOneWidget);
    });

    testWidgets('отказ сервера по полю возвращает на его шаг', (tester) async {
      await _setup(draft: _readyDraft, loggedIn: true);
      final orders = await _controlOrders();
      orders.createFailure = const ValidationFailure(
        errors: {
          'title': ['Слишком длинный заголовок'],
        },
      );
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');
      await _tap(tester, const Key('publish_order_button'));

      expect(find.byKey(const Key('order_title_field')), findsOneWidget);
      expect(find.text('Слишком длинный заголовок'), findsOneWidget);
      expect(find.text('Течёт кран'), findsOneWidget);
    });
  });

  group('Системное «назад» в новом заказе', () {
    testWidgets('ведёт по шагам, с первого — выходит, черновик цел', (
      tester,
    ) async {
      await _setup(draft: _readyDraft);
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');

      expect(find.byKey(const Key('order_address_field')), findsOneWidget);
      await _systemBack(tester);
      expect(find.byKey(const Key('order_title_field')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('order_title_field')),
        'Новый заголовок',
      );
      await _systemBack(tester);
      expect(
        find.byKey(const Key('draft_category_cat-cleaning')),
        findsOneWidget,
      );
      expect(_location(router), '/order/create');
      await _systemBack(tester);
      expect(_location(router), '/home/main');

      await _open(tester, router, '/order/create');
      await _tap(tester, const Key('next_step_button'));
      expect(find.text('Новый заголовок'), findsOneWidget);
    });

    testWidgets('canPop известен до жеста (predictive back)', (tester) async {
      await _setup(draft: _readyDraft);
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');
      bool canPop() => tester
          .widget<PopScope<Object?>>(
            find
                .descendant(
                  of: find.byType(CreateOrderPage),
                  matching: find.byWidgetPredicate((w) => w is PopScope),
                )
                .first,
          )
          .canPop;

      expect(canPop(), isFalse);
      await _systemBack(tester);
      expect(canPop(), isFalse);
      await _systemBack(tester);
      expect(canPop(), isTrue);
    });
  });

  group('Публикация', () {
    testWidgets('гость: черновик → вход → публикация → заказ в списке', (
      tester,
    ) async {
      await _setup(draft: _readyDraft);
      final orders = await _controlOrders();
      final router = await _pumpPhone(tester);

      await _open(tester, router, '/order/create');
      await _tap(tester, const Key('publish_order_button'));
      expect(orders.createCalls, 0);
      expect(_location(router), '/auth');

      await tester.enterText(
        find.byKey(const Key('phone_field')),
        '+992901234567',
      );
      await tester.tap(find.text('Получить код'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('code_field')), '1111');
      await tester.pumpAndSettle();

      // Вернулись к тому же черновику, и экран говорит, что осталось.
      expect(_location(router), '/order/create');
      expect(
        find.text('Вы вошли. Нажмите «Опубликовать заказ»'),
        findsOneWidget,
      );
      await _tap(tester, const Key('publish_order_button'));
      expect(orders.createCalls, 1);
      expect(find.byKey(const ValueKey('order-content')), findsOneWidget);
      expect(find.text('Течёт кран'), findsOneWidget);
    });

    testWidgets('гость: черновик ждёт входа и публикуется после него', (
      tester,
    ) async {
      await _setup(draft: _readyDraft);
      final orders = await _controlOrders();
      final router = await _pumpPhone(tester);

      await _open(tester, router, '/order/create');
      await _tap(tester, const Key('publish_order_button'));
      expect(orders.createCalls, 0);
      expect(_location(router), '/auth');

      // Экран входа здесь не участвует: сессия открывается, и человек
      // возвращается на черновик, с которого ушёл.
      await loginDemo();
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();

      // Вернулись к тому же черновику, и экран говорит, что осталось.
      expect(_location(router), '/order/create');
      expect(
        find.text('Вы вошли. Нажмите «Опубликовать заказ»'),
        findsOneWidget,
      );
      await _tap(tester, const Key('publish_order_button'));
      expect(orders.createCalls, 1);
      expect(find.byKey(const ValueKey('order-content')), findsOneWidget);
      expect(find.text('Течёт кран'), findsOneWidget);
    });

    testWidgets('новый заказ виден в «Моих заказах» без ручного обновления', (
      tester,
    ) async {
      await _setup(draft: _readyDraft, loggedIn: true);
      getIt<DemoStore>().orders = [];
      final router = await _pumpPhone(tester);
      await _tap(tester, const Key('nav_tab_1'));
      expect(find.text('У вас пока нет заказов'), findsOneWidget);

      // Одна плавающая кнопка убрана, «+» в панели и кнопка в пустом списке
      // ведут туда же.
      expect(find.byType(LiquidGlassFab), findsNothing);
      expect(find.bySemanticsLabel('Создать заказ'), findsWidgets);
      await _tap(tester, const Key('my_orders_empty_create'));
      expect(_location(router), '/order/create');
      await _tap(tester, const Key('publish_order_button'));
      expect(find.byKey(const ValueKey('order-content')), findsOneWidget);

      await _systemBack(tester);
      expect(_location(router), '/home/second');
      expect(find.text('Течёт кран'), findsOneWidget);
    });

    testWidgets('двойное нажатие и правки во время отправки — один заказ', (
      tester,
    ) async {
      await _setup(draft: _readyDraft, loggedIn: true);
      final orders = await _controlOrders();
      orders.createGate = Completer<void>();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');

      final publish = find.byKey(const Key('publish_order_button'));
      await tester.tap(publish);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Срочно'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<FilledButton>(publish).onPressed, isNull);
      await tester.tap(publish, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
      expect(orders.createCalls, 1);

      orders.createGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('order-content')), findsOneWidget);
    });

    testWidgets('обрыв сети: сообщение, введённое на месте, повтор проходит', (
      tester,
    ) async {
      await _setup(
        draft: _readyDraft.copyWith(address: 'Рудаки 10'),
        loggedIn: true,
      );
      final orders = await _controlOrders();
      orders.createFailure = const NetworkFailure();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');
      await _tap(tester, const Key('publish_order_button'));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Рудаки 10'), findsOneWidget);

      orders.createFailure = null;
      await _tap(tester, const Key('publish_order_button'));
      expect(orders.createCalls, 2);
      expect(find.byKey(const ValueKey('order-content')), findsOneWidget);
    });

    testWidgets('сбой галереи не молчит, двойной тап открывает её один раз', (
      tester,
    ) async {
      await _setup(draft: _readyDraft.copyWith(step: 1));
      final reply = Completer<String?>();
      final picker = _Picker(() => reply.future);
      await getIt.unregister<ImagePickerService>();
      getIt.registerSingleton<ImagePickerService>(picker);
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/create');

      final add = find.byKey(const Key('add_photo_button'));
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      await tester.tap(add);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(add, warnIfMissed: false);
      expect(picker.calls, 1);

      reply.completeError(const PhotoPickFailure());
      await tester.pumpAndSettle();
      expect(find.textContaining('Проверьте доступ к камере и галерее'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(add).onPressed, isNotNull);
    });
  });

  group('Фото на весь экран', () {
    Future<GoRouter> openOrderWithPhotos(WidgetTester tester) async {
      await _setup(loggedIn: true);
      final store = getIt<DemoStore>();
      final order = store.publishOrder(
        categoryId: 'sub-plumber',
        cityId: 'city-dushanbe',
        title: 'С фото',
        description: 'Два фото',
        urgency: Urgency.flexible,
        photoPaths: ['/tmp/a.jpg', '/tmp/b.jpg'],
      );
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/${order.id}');
      return router;
    }

    testWidgets('открывается на нужном, листается и закрывается «назад»', (
      tester,
    ) async {
      final router = await openOrderWithPhotos(tester);
      final place = _location(router);
      await _tap(tester, const Key('order_photo_1'));
      expect(tester.getSize(find.byType(PhotoViewer)), const Size(360, 740));
      expect(find.text('2 / 2'), findsOneWidget);

      await tester.fling(
        find.byKey(const Key('photo_viewer_pages')),
        const Offset(250, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('1 / 2'), findsOneWidget);

      await _systemBack(tester);
      expect(find.byType(PhotoViewer), findsNothing);
      expect(_location(router), place);
      expect(find.byKey(const ValueKey('order-content')), findsOneWidget);
    });

    testWidgets('двойной тап увеличивает, и листание не мешает двигать', (
      tester,
    ) async {
      await openOrderWithPhotos(tester);
      await _tap(tester, const Key('order_photo_0'));
      double scale() => tester
          .widget<InteractiveViewer>(find.byType(InteractiveViewer).first)
          .transformationController!
          .value
          .getMaxScaleOnAxis();
      Future<void> doubleTap() async {
        final center = tester.getCenter(find.byType(PhotoViewer));
        await tester.tapAt(center + const Offset(80, 120));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tapAt(center + const Offset(80, 120));
        await tester.pumpAndSettle();
      }

      await doubleTap();
      expect(scale(), greaterThan(2));
      await tester.drag(find.byType(PhotoViewer), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2'), findsOneWidget);

      await doubleTap();
      expect(scale(), 1);
      await _tap(tester, const Key('photo_viewer_close'));
      expect(find.byType(PhotoViewer), findsNothing);
    });

    testWidgets('работы мастера тоже открываются', (tester) async {
      await _setup();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/specialist/spec-firdavs');
      final photo = find.byKey(const Key('portfolio_photo_0'));
      await tester.scrollUntilVisible(
        photo,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await _center(tester, photo);
      await tester.tap(photo);
      // Сетевой картинки в тесте нет, крутится индикатор: без pumpAndSettle.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(PhotoViewer), findsOneWidget);
      expect(find.text('1 / 3'), findsOneWidget);
    });
  });

  group('Заказ: от отклика до отзыва', () {
    testWidgets('анкета, выбор с подтверждением, завершение, отзыв', (
      tester,
    ) async {
      await _setup(loggedIn: true);
      final orders = await _controlOrders();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/order-201');

      // Из отклика — в анкету мастера и обратно.
      await _reveal(
        tester,
        const Key('bid_profile_bid-301'),
        'order-content',
      );
      await _tap(tester, const Key('bid_profile_bid-301'));
      expect(_location(router), startsWith('/specialist/'));
      await _systemBack(tester);
      expect(_location(router), '/order/order-201');

      // Выбор необратим: сначала вопрос, отказ ничего не меняет.
      const choose = Key('choose_bid_bid-302');
      await _reveal(tester, choose, 'order-content');
      await _tap(tester, choose);
      expect(find.textContaining('Для вас это бесплатно.'), findsOneWidget);
      await tester.tap(find.text('Назад'));
      await tester.pumpAndSettle();
      expect(orders.chooseCalls, 0);
      await _tap(tester, choose);
      await _tap(tester, const Key('confirm_choose_bid'));
      expect(orders.chooseCalls, 1);

      // Выбранный мастер — первый в списке, с телефоном.
      await tester.drag(
        find.byKey(const ValueKey('order-content')),
        const Offset(0, 2000),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BidCardWidget>(find.byType(BidCardWidget).first)
            .bid
            .id,
        'bid-302',
      );
      expect(find.byKey(const Key('bid_phone_bid-302')), findsOneWidget);

      const complete = Key('complete_order_button');
      await _reveal(tester, complete, 'order-content');
      await _tap(tester, complete);
      expect(
        getIt<DemoStore>().orderById('order-201').status,
        OrderStatus.inProgress,
      );

      // Заказ без отзыва не завершить; сбой набранное не теряет.
      orders.reviewFailure = const NetworkFailure();
      await _tap(tester, const Key('review_star_4'));
      await tester.enterText(
        find.byKey(const Key('review_comment_field')),
        'Быстро и чисто',
      );
      await _tap(tester, const Key('review_submit_button'));
      expect(find.byType(SnackBar), findsOneWidget);

      orders.reviewFailure = null;
      await _reveal(tester, complete, 'order-content');
      await _tap(tester, complete);
      expect(find.text('Быстро и чисто'), findsOneWidget);
      await _tap(tester, const Key('review_submit_button'));
      expect(find.byKey(const Key('leave_review_button')), findsNothing);
      expect(
        getIt<DemoStore>().orderById('order-201').status,
        OrderStatus.completed,
      );
      expect(getIt<DemoStore>().orderById('order-201').hasReview, isTrue);
    });

    testWidgets('открытие контакта показывает телефон', (tester) async {
      await _setup(loggedIn: true);
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/order-201');
      const open = Key('open_contact_bid-301');
      await _reveal(tester, open, 'order-content');
      expect(
        find.text(
          'Вы и мастер увидите телефоны друг друга. Для вас это бесплатно',
        ),
        findsWidgets,
      );
      await _tap(tester, open);
      expect(find.byKey(const Key('bid_phone_bid-301')), findsOneWidget);
    });

    for (final scale in [1.0, 1.5]) {
      testWidgets('клиент и мастер видят телефон и кнопку звонка ($scale)', (
        tester,
      ) async {
        // С темой приложения кнопка в Row получала бесконечную ширину.
        await _setup(loggedIn: true);
        final store = getIt<DemoStore>();
        store.choose('order-201', 'bid-302');
        store.orders = [
          for (final o in store.orders)
            if (o.id == 'order-101')
              o.copyWith(clientPhone: '+992901112233')
            else
              o,
        ];
        final router = await _pumpPhone(tester, textScale: scale);
        for (final (order, phone, call) in [
          ('order-201', 'bid_phone_bid-302', 'call_bid_bid-302'),
          ('order-101', 'client_phone_text', 'call_client_button'),
        ]) {
          await _open(tester, router, '/order/$order');
          await _reveal(tester, Key(phone), 'order-content');
          final text = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byKey(Key(phone)),
              matching: find.byType(RichText),
            ),
          );
          expect(
            text.getMaxIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(text.size.width + 0.01),
            reason: 'номер целиком в одной строке',
          );
          final button = tester.getRect(find.byKey(Key(call)));
          expect(button.right, lessThanOrEqualTo(360));
          expect(button.width, greaterThan(80));
          await _systemBack(tester);
        }
      });
    }

    testWidgets('отмена заказа', (tester) async {
      await _setup(loggedIn: true);
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/order-201');
      const cancel = Key('cancel_order_button');
      await _reveal(tester, cancel, 'order-content');
      await _tap(tester, cancel);
      await _tap(tester, const Key('confirm_cancel_order'));
      expect(find.byKey(cancel), findsNothing);
      expect(find.byKey(const Key('choose_bid_bid-301')), findsNothing);
    });

    testWidgets('обновление жестом: новые отклики, сбой не прячет заказ', (
      tester,
    ) async {
      await _setup(loggedIn: true);
      final orders = await _controlOrders();
      final store = getIt<DemoStore>();
      final saved = store.bids;
      store.bids = [];
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/order/order-201');
      expect(find.byType(BidCardWidget), findsNothing);

      Future<void> pull() async {
        await tester.fling(
          find.byKey(const ValueKey('order-content')),
          const Offset(0, 400),
          1200,
        );
        await tester.pumpAndSettle();
      }

      store.bids = saved;
      await pull();
      expect(find.byType(BidCardWidget), findsWidgets);

      orders.byIdFailure = const NetworkFailure();
      await pull();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byType(BidCardWidget), findsWidgets);
      expect(find.byType(ErrorView), findsNothing);
    });
  });

  group('Каталог и мастера', () {
    testWidgets('клиент не видит цену отклика мастера', (tester) async {
      await _setup();
      final router = await _pumpPhone(tester);
      expect(find.textContaining('от 3'), findsNothing);
      expect(find.textContaining('сомони'), findsNothing);
      await _open(tester, router, '/order/create?categoryId=sub-plumber');
      expect(
        find.byKey(const Key('draft_subcategory_sub-plumber')),
        findsOneWidget,
      );
      expect(find.textContaining('сомони'), findsNothing);
    });

    testWidgets('поиск: регистр, пусто, очистка', (tester) async {
      await _setup();
      await _pumpPhone(tester);
      const field = Key('catalog_search_field');
      await tester.enterText(find.byKey(field), 'СаНтЕхНиК');
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsWidgets);

      await tester.enterText(find.byKey(field), 'космонавт');
      await tester.pumpAndSettle();
      expect(find.text('Такой услуги не нашли. Попробуйте другое слово'), findsOneWidget);

      await _tap(tester, const Key('catalog_search_clear'));
      expect(
        find.byKey(const Key('category_cat-plumbing-electric')),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(find.byKey(field)).controller!.text,
        isEmpty,
      );
    });

    testWidgets('быстрая смена города: поздний ответ не затирает новый', (
      tester,
    ) async {
      await _setup();
      final specialists = await _controlSpecialists();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/category/cat-tutors/specialists');
      expect(find.text('Абдулло Назриев'), findsOneWidget);

      Future<void> pick(String city) async {
        await tester.tap(find.byKey(const Key('city_filter')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(find.text(city).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      specialists.gates['city-dushanbe'] = Completer<void>();
      await pick('Душанбе');
      // Пока грузится, мастеров прежнего фильтра под новым городом нет.
      expect(find.text('Абдулло Назриев'), findsNothing);
      await pick('Худжанд');
      specialists.gates['city-dushanbe']!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Абдулло Назриев'), findsOneWidget);
      expect(find.text('Нигина Раҷабова'), findsNothing);
    });

    testWidgets('сбой фильтра виден и повторяется, пустой город не тупик', (
      tester,
    ) async {
      await _setup();
      final specialists = await _controlSpecialists();
      final router = await _pumpPhone(tester);
      await _open(tester, router, '/category/sub-driving/specialists');

      Future<void> pick(String city) async {
        await _tap(tester, const Key('city_filter'));
        await tester.tap(find.text(city).last);
        await tester.pumpAndSettle();
      }

      specialists.failures['city-dushanbe'] = const NetworkFailure();
      await pick('Душанбе');
      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.byKey(const Key('city_filter')), findsOneWidget);

      specialists.failures.clear();
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      expect(
        find.text('В этом городе пока нет мастеров по этой услуге'),
        findsOneWidget,
      );
      await _tap(tester, const Key('specialists_all_cities'));
      expect(find.text('Абдулло Назриев'), findsOneWidget);
    });
  });

  // Переполнение любой строки роняет тест само.
  for (final locale in ['ru', 'tg']) {
    for (final scale in [1.3, 1.5]) {
      for (final dark in [false, true]) {
        testWidgets(
          'путь клиента помещается: $locale, шрифт $scale, '
          '${dark ? 'тёмная' : 'светлая'} тема',
          (tester) async {
            await _setup(draft: _readyDraft, loggedIn: true);
            final router = await _pumpPhone(
              tester,
              textScale: scale,
              locale: Locale(locale),
              dark: dark,
            );
            for (final path in [
              '/category/cat-plumbing-electric/specialists',
              '/specialist/spec-firdavs',
              '/order/order-201',
              '/order/order-202',
            ]) {
              await _open(tester, router, path);
              // Вся страница, а не только первый экран.
              for (var i = 0; i < 6; i++) {
                await tester.dragFrom(
                  const Offset(20, 600),
                  const Offset(0, -450),
                );
                await tester.pump(const Duration(milliseconds: 300));
              }
              await _systemBack(tester);
            }
            await _tap(tester, const Key('nav_tab_1'));
            await _open(tester, router, '/order/create');
            await _systemBack(tester);
            await _systemBack(tester);
            await _tap(tester, const Key('next_step_button'));
            await _tap(tester, const Key('next_step_button'));
            expect(find.byKey(const Key('publish_order_button')), findsOne);
          },
        );
      }
    }
  }
}
