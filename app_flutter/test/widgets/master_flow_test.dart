import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/router/app_router.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/core/theme/app_theme.dart';
import 'package:profi_tj/core/utils/image_picker_service.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/purchases/domain/entities.dart';
import 'package:profi_tj/features/purchases/domain/purchases_repository.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';
import 'package:profi_tj/features/verification/domain/entities.dart';
import 'package:profi_tj/features/verification/domain/verification_repository.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_orders_repository.dart';
import '../support/demo/demo_purchases_repository.dart';
import '../support/demo/demo_specialist_repository.dart';
import '../support/demo/demo_store.dart';

/// Demo-сервер, у которого отклик отвечает по сценарию теста.
class _Orders extends DemoOrdersRepository {
  _Orders(super.store);

  final List<({String key, String message})> calls = [];
  Failure? failure;
  Completer<void>? gate;

  @override
  Future<Bid> createBid(
    String orderId, {
    double? proposedPrice,
    required String message,
    required String idempotencyKey,
  }) async {
    calls.add((key: idempotencyKey, message: message));
    await gate?.future;
    if (failure case final failure?) throw failure;
    return super.createBid(
      orderId,
      proposedPrice: proposedPrice,
      message: message,
      idempotencyKey: idempotencyKey,
    );
  }
}

class _Purchases extends DemoPurchasesRepository {
  _Purchases(super.store);

  Failure? failure;
  DateTime? companyUntil;

  @override
  Future<PurchaseOverview> overview() async {
    if (failure case final failure?) throw failure;
    final overview = await super.overview();
    return PurchaseOverview(
      responsesLeft: overview.responsesLeft,
      companyUntil: companyUntil,
      paymentDetails: overview.paymentDetails,
      purchases: overview.purchases,
    );
  }
}

class _Specialists extends DemoSpecialistRepository {
  _Specialists(super.store);

  Failure? serviceFailure;
  int saves = 0;

  @override
  Future<ServiceItem> addService({
    required String categoryId,
    required double priceFrom,
    required String priceUnit,
    String? comment,
  }) {
    if (serviceFailure case final failure?) throw failure;
    return super.addService(
      categoryId: categoryId,
      priceFrom: priceFrom,
      priceUnit: priceUnit,
      comment: comment,
    );
  }

  @override
  Future<SpecialistProfile> updateProfile({
    String? bio,
    int? experienceYears,
    String? cityId,
    int? serviceRadiusKm,
    bool? isAvailable,
    double? baseLatitude,
    double? baseLongitude,
  }) {
    saves++;
    return super.updateProfile(
      bio: bio,
      experienceYears: experienceYears,
      cityId: cityId,
      serviceRadiusKm: serviceRadiusKm,
      isAvailable: isAvailable,
      baseLatitude: baseLatitude,
      baseLongitude: baseLongitude,
    );
  }
}

class _Verification extends Fake implements VerificationRepository {
  Failure? failure = const NetworkFailure();
  SocialLinks links = const SocialLinks(instagram: 'usto', verified: true);

  @override
  Future<SocialLinks> socials() async {
    if (failure case final failure?) throw failure;
    return links;
  }

  @override
  Future<SocialLinks> saveSocials({
    required String? instagram,
    required String? telegram,
  }) async {
    if (failure case final failure?) throw failure;
    return links;
  }
}

class _DeniedGallery implements ImagePickerService {
  @override
  Future<String?> pick(ImageSource source) async =>
      throw const PhotoPickFailure(code: 'photo_access_denied');
}

void _replace<T extends Object>(T value) {
  getIt.unregister<T>();
  getIt.registerSingleton<T>(value);
}

/// Мастер на телефоне 360×740 с настоящими вкладками и маршрутами.
Future<GoRouter> _pumpMaster(
  WidgetTester tester, {
  void Function(DemoStore store)? arrange,
  double textScale = 1,
  Locale locale = const Locale('ru'),
  ThemeData? theme,
}) async {
  await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
  await loginDemo();
  await getIt<AuthCubit>().switchRole(UserRole.specialist);
  arrange?.call(getIt<DemoStore>());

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
      theme: theme ?? AppTheme.light(),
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

const _orderId = 'order-101';
final _respond = find.byKey(const Key('respond_order_$_orderId'));
final _submit = find.byKey(const Key('bid_submit_button'));
final _message = find.byKey(const Key('bid_message_field'));

/// Только заказ, на который откликаемся: карточка сразу на экране.
void _singleOrder(DemoStore store) =>
    store.orders = store.orders.where((o) => o.id == _orderId).toList();

Future<void> _go(WidgetTester tester, GoRouter router, String path) async {
  router.go(path);
  await tester.pumpAndSettle();
}

Future<void> _push(WidgetTester tester, GoRouter router, String path) async {
  unawaited(router.push(path));
  await tester.pumpAndSettle();
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(_respond);
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    final font = File('assets/fonts/Onest-Variable.ttf').readAsBytes();
    await (FontLoader(
      'Onest',
    )..addFont(font.then(ByteData.sublistView))).load();
    // Промах мимо кнопки (её закрыла панель) — провал теста.
    WidgetController.hitTestWarningShouldBeFatal = true;
  });
  tearDown(tearDownDependencies);

  group('Платный отклик из ленты', () {
    testWidgets('кнопку отправки не закрывает панель, '
        'отклик и списание сразу видны на других вкладках', (tester) async {
      final router = await _pumpMaster(tester, arrange: _singleOrder);
      getIt<DemoStore>().bids = [];
      // Вкладки уже открывали: они живут и помнят старое.
      await _go(tester, router, '/home/second');
      expect(find.byKey(const Key('my_bids_open_feed')), findsOneWidget);
      await _go(tester, router, '/home/third');
      expect(find.text('Осталось откликов: 10'), findsOneWidget);
      await _go(tester, router, '/home/main');

      await _openSheet(tester);
      await tester.enterText(_message, 'Приеду сегодня');
      await tester.tap(_submit);
      await tester.pumpAndSettle();

      expect(find.text('Отклик отправлен!'), findsOneWidget);
      // Второй раз заплатить за этот заказ нечем: кнопки больше нет.
      expect(_respond, findsNothing);
      expect(
        find.byKey(const Key('responded_order_$_orderId')),
        findsOneWidget,
      );

      await _go(tester, router, '/home/second');
      expect(find.text('Клиент ещё не смотрел отклик'), findsOneWidget);
      await _go(tester, router, '/home/third');
      expect(find.text('Осталось откликов: 9'), findsOneWidget);
    });

    testWidgets('после обрыва связи текст и ключ идемпотентности целы', (
      tester,
    ) async {
      late final _Orders orders;
      await _pumpMaster(
        tester,
        arrange: (store) {
          _singleOrder(store);
          _replace<OrdersRepository>(orders = _Orders(store));
        },
      );
      orders.failure = const NetworkFailure();
      await _openSheet(tester);
      await tester.enterText(_message, 'Приеду сегодня');
      await tester.tap(_submit);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bid_error_text')), findsOneWidget);

      // Закрыл шторку и открыл снова.
      await tester.tapAt(const Offset(180, 60));
      await tester.pumpAndSettle();
      expect(_submit, findsNothing);
      await _openSheet(tester);
      expect(find.text('Приеду сегодня'), findsOneWidget);

      orders.failure = null;
      await tester.tap(_submit);
      await tester.pumpAndSettle();
      expect(orders.calls, hasLength(2));
      expect(orders.calls.last, orders.calls.first);
    });

    testWidgets('отклики кончились: с пакетов возвращаемся к тому же '
        'отклику', (tester) async {
      late final _Orders orders;
      final router = await _pumpMaster(
        tester,
        arrange: (store) {
          _singleOrder(store);
          _replace<OrdersRepository>(orders = _Orders(store));
        },
      );
      final store = getIt<DemoStore>()..responsesLeft = 0;
      await _openSheet(tester);
      expect(find.text('Осталось откликов: 0'), findsOneWidget);
      await tester.enterText(_message, 'Приеду сегодня');
      await tester.tap(_submit);
      await tester.pumpAndSettle();
      expect(find.text('Отклики закончились'), findsOneWidget);
      expect(find.textContaining('Текст отклика сохранится'), findsOneWidget);

      await tester.tap(find.byKey(const Key('bid_plans_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('buy_plan_usto')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('payment_instructions')), findsOneWidget);
      // Администратор подтвердил перевод.
      store.responsesLeft = 10;
      router.pop();
      await tester.pumpAndSettle();

      expect(find.text('Приеду сегодня'), findsOneWidget);
      // Остаток свежий, и окно «закончились» второй раз не выскакивает.
      expect(find.text('Осталось откликов: 10'), findsOneWidget);
      expect(find.text('Отклики закончились'), findsNothing);
      await tester.tap(_submit);
      await tester.pumpAndSettle();
      expect(orders.calls, hasLength(2));
      expect(orders.calls.last, orders.calls.first);
      expect(store.responsesLeft, 9);
      expect(find.text('Отклик отправлен!'), findsOneWidget);
    });

    testWidgets('шторку закрыли, пока отклик летел: итог всё равно сообщён', (
      tester,
    ) async {
      late final _Orders orders;
      await _pumpMaster(
        tester,
        arrange: (store) {
          _singleOrder(store);
          _replace<OrdersRepository>(orders = _Orders(store));
        },
      );
      orders.gate = Completer<void>();
      await _openSheet(tester);
      await tester.enterText(_message, 'Приеду сегодня');
      await tester.tap(_submit);
      await tester.pump();
      await tester.tapAt(const Offset(180, 60));
      await tester.pumpAndSettle();
      expect(_submit, findsNothing);

      orders.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Отклик отправлен!'), findsOneWidget);
      expect(_respond, findsNothing);
      expect(orders.calls, hasLength(1));
    });

    testWidgets('«уже откликались» закрывает форму и убирает кнопку', (
      tester,
    ) async {
      await _pumpMaster(
        tester,
        arrange: (store) {
          _singleOrder(store);
          _replace<OrdersRepository>(
            _Orders(store)
              ..failure = const ValidationFailure(
                errors: {
                  'bid': ['Вы уже откликнулись на этот заказ.'],
                },
              ),
          );
        },
      );
      await _openSheet(tester);
      await tester.enterText(_message, 'Приеду сегодня');
      await tester.tap(_submit);
      await tester.pumpAndSettle();

      expect(_submit, findsNothing);
      expect(_respond, findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('цена не числом: отклик без цены не уходит', (tester) async {
      late final _Orders orders;
      await _pumpMaster(
        tester,
        arrange: (store) {
          _singleOrder(store);
          _replace<OrdersRepository>(orders = _Orders(store));
        },
      );
      await _openSheet(tester);
      await tester.enterText(find.byKey(const Key('bid_price_field')), '1,2,3');
      await tester.enterText(_message, 'Приеду сегодня');
      await tester.tap(_submit);
      await tester.pumpAndSettle();

      expect(orders.calls, isEmpty);
      expect(
        find.text('Введите цену числом или оставьте поле пустым'),
        findsOneWidget,
      );
    });

    testWidgets('остаток откликов неизвестен — отправить вслепую нельзя', (
      tester,
    ) async {
      late final _Purchases purchases;
      await _pumpMaster(
        tester,
        arrange: (store) {
          _singleOrder(store);
          _replace<PurchasesRepository>(
            purchases = _Purchases(store)..failure = const NetworkFailure(),
          );
        },
      );
      await _openSheet(tester);
      await tester.enterText(_message, 'Приеду сегодня');
      await tester.pump();

      expect(find.byKey(const Key('bid_responses_unknown')), findsOneWidget);
      expect(tester.widget<FilledButton>(_submit).onPressed, isNull);

      purchases.failure = null;
      await tester.tap(find.byKey(const Key('bid_responses_retry')));
      await tester.pumpAndSettle();
      expect(find.text('Осталось откликов: 10'), findsOneWidget);
      expect(find.text('Приеду сегодня'), findsOneWidget);
      expect(tester.widget<FilledButton>(_submit).onPressed, isNotNull);
    });

    testWidgets('с тарифом компании не обещает списать отклик', (tester) async {
      await _pumpMaster(
        tester,
        arrange: (store) {
          _singleOrder(store..responsesLeft = 0);
          _replace<PurchasesRepository>(
            _Purchases(store)..companyUntil = DateTime(2027, 6),
          );
        },
      );
      await _openSheet(tester);
      expect(find.textContaining('не спишется'), findsOneWidget);
      expect(find.textContaining('Осталось откликов'), findsNothing);
      expect(find.byKey(const Key('bid_open_plans')), findsNothing);
      expect(tester.widget<FilledButton>(_submit).onPressed, isNotNull);
    });

    testWidgets('анкета не одобрена: причина видна в шторке, текст цел', (
      tester,
    ) async {
      await _pumpMaster(
        tester,
        arrange: (store) {
          _singleOrder(store);
          _replace<OrdersRepository>(
            _Orders(store)
              ..failure = const ForbiddenFailure(
                message: 'Откликаться можно после одобрения анкеты.',
              ),
          );
        },
      );
      await _openSheet(tester);
      await tester.enterText(_message, 'Приеду сегодня');
      await tester.tap(_submit);
      await tester.pumpAndSettle();
      expect(
        find.text('Откликаться можно после одобрения анкеты.'),
        findsOneWidget,
      );
      expect(find.text('Приеду сегодня'), findsOneWidget);
    });
  });

  group('Экран заказа', () {
    testWidgets('об отклике сообщил сервер — платной кнопки нет нигде', (
      tester,
    ) async {
      final router = await _pumpMaster(
        tester,
        arrange: (store) => store.orders = [
          store
              .orderById(_orderId)
              .copyWith(myBidStatus: BidStatus.viewedByClient),
        ],
      );
      expect(_respond, findsNothing);
      expect(
        find.byKey(const Key('responded_order_$_orderId')),
        findsOneWidget,
      );
      await _push(tester, router, '/order/$_orderId');
      expect(find.byKey(const Key('feed_order_bid_button')), findsNothing);
      expect(find.byKey(const Key('order_already_responded')), findsOneWidget);
    });

    testWidgets('отклик уже есть — вместо платной кнопки пояснение и чат', (
      tester,
    ) async {
      final router = await _pumpMaster(
        tester,
        arrange: (store) {
          _singleOrder(store);
          store.threads = const [
            ChatThread(
              id: 'chat-mine',
              orderId: _orderId,
              orderTitle: 'Заказ',
              interlocutorId: 'client-1',
              interlocutorName: 'Мадина',
            ),
          ];
        },
      );
      expect(_respond, findsOneWidget);
      await _push(tester, router, '/order/$_orderId');

      expect(find.byKey(const Key('feed_order_bid_button')), findsNothing);
      expect(find.byKey(const Key('order_already_responded')), findsOneWidget);
      expect(find.byKey(const Key('order_chat_button')), findsOneWidget);

      // Лента узнала об этом без своего запроса.
      router.pop();
      await tester.pumpAndSettle();
      expect(_respond, findsNothing);
    });

    testWidgets('цена отклика и остаток видны до отправки', (tester) async {
      final router = await _pumpMaster(tester, arrange: _singleOrder);
      await _push(tester, router, '/order/$_orderId');
      await tester.tap(find.byKey(const Key('feed_order_bid_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Спишется 1 отклик из пакета. Он не возвращается.'),
        findsOneWidget,
      );
      expect(find.text('Осталось откликов: 10'), findsOneWidget);
    });
  });

  group('Пустые экраны', () {
    testWidgets('лента без заказов ведёт к услугам и обновляется по '
        'возвращении', (tester) async {
      late final List<Order> orders;
      final router = await _pumpMaster(
        tester,
        arrange: (store) {
          _singleOrder(store);
          orders = store.orders;
          store.orders = [];
        },
      );
      await tester.tap(find.byKey(const Key('feed_check_services')));
      await tester.pumpAndSettle();
      expect(find.text('Анкета мастера'), findsOneWidget);

      getIt<DemoStore>().orders = orders;
      router.pop();
      await tester.pumpAndSettle();
      expect(_respond, findsOneWidget);
    });

    testWidgets('по фильтру пусто — фильтры сбрасываются одной кнопкой', (
      tester,
    ) async {
      await _pumpMaster(tester, arrange: _singleOrder);
      await tester.tap(find.byKey(const Key('feed_city_filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Худжанд'));
      await tester.pumpAndSettle();
      expect(find.text('По этим фильтрам заказов нет'), findsOneWidget);

      await tester.tap(find.byKey(const Key('feed_reset_filters')));
      await tester.pumpAndSettle();
      expect(_respond, findsOneWidget);
    });

    testWidgets('с крупным шрифтом кнопки не остаются под панелью вкладок', (
      tester,
    ) async {
      final router = await _pumpMaster(
        tester,
        textScale: 1.5,
        locale: const Locale('tg'),
        arrange: (store) => store
          ..orders = []
          ..bids = [],
      );
      for (final (path, key) in [
        ('/home/main', 'feed_refresh'),
        ('/home/second', 'my_bids_refresh'),
      ]) {
        await _go(tester, router, path);
        final button = find.byKey(Key(key));
        await Scrollable.of(tester.element(button)).position.moveTo(10000);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
    });
  });

  for (final locale in ['ru', 'tg']) {
    testWidgets('каждый статус отклика объяснён и помещается ($locale)', (
      tester,
    ) async {
      final router = await _pumpMaster(
        tester,
        textScale: 1.5,
        locale: Locale(locale),
        theme: AppTheme.dark(),
        arrange: (store) => store.bids = [
          for (final status in BidStatus.values)
            Bid(
              id: status.name,
              orderId: _orderId,
              orderTitle: 'Установить кондиционер',
              specialist: SpecialistCard(id: store.currentUser!.id, name: ''),
              proposedPrice: 350,
              message: 'Приеду',
              status: status,
              createdAt: DateTime(2026, 12, 20),
            ),
        ],
      );
      // Переполнение строки роняет тест само.
      await _go(tester, router, '/home/second');
      final hints = <String?>{};
      for (final status in BidStatus.values) {
        final hint = find.byKey(Key('my_bid_hint_${status.name}'));
        await _reveal(tester, hint);
        hints.add(tester.widget<Text>(hint).data);
      }
      expect(hints, hasLength(BidStatus.values.length));
      // Судьба потраченного отклика ясна и при отказе, и у старых возвратов.
      final l10n = lookupAppL10n(Locale(locale));
      String hint(BidStatus status) => tester
          .widget<Text>(find.byKey(Key('my_bid_hint_${status.name}')))
          .data!;
      expect(hints, contains(l10n.bidHintRefunded));
      await _reveal(tester, find.byKey(const Key('my_bid_hint_rejected')));
      expect(
        hint(BidStatus.rejected),
        contains(locale == 'ru' ? 'не возвращается' : 'барнамегардад'),
      );
    });
  }

  group('Знак «Проверено»', () {
    final save = find.byKey(const Key('socials_save_button'));
    String text(WidgetTester tester, String field) =>
        tester.widget<TextField>(find.byKey(Key(field))).controller!.text;

    Future<_Verification> open(WidgetTester tester, {Failure? failure}) async {
      final verification = _Verification()..failure = failure;
      final router = await _pumpMaster(
        tester,
        arrange: (_) => _replace<VerificationRepository>(verification),
      );
      await _push(tester, router, '/verification');
      return verification;
    }

    testWidgets('без связи не показывает «знака нет», повтор даёт состояние', (
      tester,
    ) async {
      final verification = await open(tester, failure: const NetworkFailure());
      expect(find.byKey(const Key('verification_status_card')), findsNothing);
      expect(save, findsNothing);

      verification.failure = null;
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      expect(find.text('Проверено'), findsOneWidget);
      expect(text(tester, 'instagram_field'), 'usto');
    });

    testWidgets('снятый знак виден без перезахода, набранное цело', (
      tester,
    ) async {
      final verification = await open(tester);
      await tester.enterText(
        find.byKey(const Key('telegram_field')),
        'usto_karim',
      );
      verification.links = const SocialLinks(
        instagram: 'usto',
        revokedReason: 'Чужой профиль',
      );
      await tester.drag(
        find.byKey(const Key('verification_status_card')),
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();

      expect(find.text('Причина: Чужой профиль'), findsOneWidget);
      expect(text(tester, 'telegram_field'), 'usto_karim');
    });

    testWidgets('после сохранения в полях имя из ссылки, отказ — под полем', (
      tester,
    ) async {
      final verification = await open(tester);
      final field = find.byKey(const Key('instagram_field'));
      await tester.enterText(field, 'https://instagram.com/usto');
      verification.failure = const ValidationFailure(
        errors: {
          'instagram': ['Проверьте имя в Instagram.'],
        },
      );
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(field).decoration!.errorText,
        'Проверьте имя в Instagram.',
      );
      expect(text(tester, 'instagram_field'), 'https://instagram.com/usto');

      verification.failure = null;
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(text(tester, 'instagram_field'), 'usto');
      expect(find.text('Ссылки сохранены'), findsOneWidget);
    });
  });

  group('Анкета', () {
    late _Specialists specialists;

    Future<GoRouter> open(WidgetTester tester, {double textScale = 1}) async {
      final router = await _pumpMaster(
        tester,
        textScale: textScale,
        arrange: (store) => _replace<SpecialistRepository>(
          specialists = _Specialists(store),
        ),
      );
      await _push(tester, router, '/profile/edit');
      return router;
    }

    testWidgets('решение по анкете и причина отказа видны', (tester) async {
      final router = await _pumpMaster(
        tester,
        arrange: (store) =>
            store.mySpecialistProfile = store.ensureMyProfile().copyWith(
              approval: ApprovalStatus.declined,
              declineReason: 'Нет фото работ',
            ),
      );
      await _push(tester, router, '/profile/edit');
      expect(find.text('Анкету не одобрили'), findsOneWidget);
      expect(find.text('Причина: Нет фото работ'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();

      final store = getIt<DemoStore>();
      store.mySpecialistProfile = store.mySpecialistProfile!.copyWith(
        approval: ApprovalStatus.pending,
      );
      await _push(tester, router, '/profile/edit');
      expect(find.text('Анкета на проверке'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();

      store.mySpecialistProfile = store.mySpecialistProfile!.copyWith(
        approval: ApprovalStatus.approved,
      );
      await _push(tester, router, '/profile/edit');
      expect(find.byKey(const Key('profile_approval_notice')), findsNothing);
    });

    testWidgets('запрет галереи объяснён', (tester) async {
      await open(tester);
      _replace<ImagePickerService>(_DeniedGallery());
      final add = find.byKey(const Key('add_portfolio_button'));
      await _reveal(tester, add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(find.textContaining('Нет доступа к фото'), findsOneWidget);
    });

    testWidgets('«назад» с несохранёнными правками переспрашивает', (
      tester,
    ) async {
      await open(tester);
      final bio = find.byKey(const Key('profile_bio_field'));
      await tester.enterText(bio, 'Чиню краны');
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Анкета не сохранена'), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile_dialog_dismiss')));
      await tester.pumpAndSettle();
      expect(find.text('Чиню краны'), findsOneWidget);

      // Сохранили — выходим без вопросов.
      await _reveal(tester, find.byKey(const Key('profile_save_button')));
      await tester.tap(find.byKey(const Key('profile_save_button')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Анкета не сохранена'), findsNothing);
      expect(bio, findsNothing);
    });

    testWidgets('радиус вне границ не сохраняется молча', (tester) async {
      await open(tester);
      final radius = find.byKey(const Key('profile_radius_field'));
      await _reveal(tester, radius);
      await tester.enterText(radius, '500');
      await tester.pump();
      expect(find.text('Число от 1 до 200'), findsOneWidget);

      await _reveal(tester, find.byKey(const Key('profile_save_button')));
      await tester.tap(find.byKey(const Key('profile_save_button')));
      await tester.pumpAndSettle();
      expect(specialists.saves, 0);
      expect(find.text('Анкета сохранена'), findsNothing);
    });

    testWidgets('сбой добавления услуги не теряет введённую цену', (
      tester,
    ) async {
      await open(tester, textScale: 1.5);
      final add = find.byKey(const Key('add_service_button'));
      await _reveal(tester, add);
      specialists.serviceFailure = const NetworkFailure();
      await tester.tap(add);
      await tester.pumpAndSettle();
      // Клавиатура: поля прокручиваются, а не лезут за край.
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('service_price_field')),
        '120',
      );
      await tester.tap(find.byKey(const Key('service_add_confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('service_error_text')), findsOneWidget);
      expect(find.text('120'), findsOneWidget);

      specialists.serviceFailure = null;
      await tester.tap(find.byKey(const Key('service_add_confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('service_price_field')), findsNothing);
      expect(getIt<DemoStore>().mySpecialistProfile!.card.services, [
        isA<ServiceItem>().having((s) => s.priceFrom, 'priceFrom', 120),
      ]);
    });

    testWidgets('услуга удаляется только после подтверждения', (tester) async {
      final router = await _pumpMaster(
        tester,
        arrange: (store) => store.mySpecialistProfile = SpecialistProfile(
          card: SpecialistCard(
            id: store.currentUser!.id,
            name: 'Усто',
            services: const [
              ServiceItem(id: 's1', categoryId: 'sub-ac', priceFrom: 100),
            ],
          ),
        ),
      );
      await _push(tester, router, '/profile/edit');
      final remove = find.byKey(const Key('remove_service_s1'));
      await _reveal(tester, remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile_dialog_dismiss')));
      await tester.pumpAndSettle();
      expect(remove, findsOneWidget);

      await tester.tap(remove);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile_dialog_confirm')));
      await tester.pumpAndSettle();
      expect(remove, findsNothing);
      expect(find.byKey(const Key('no_services_hint')), findsOneWidget);
    });
  });
}
