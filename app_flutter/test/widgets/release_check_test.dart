import 'package:flutter/material.dart' hide Page;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/app.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:profi_tj/core/theme/app_theme.dart';
import 'package:profi_tj/features/auth/domain/auth_repository.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/widgets/bid_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_auth_repository.dart';
import '../support/demo/demo_dependencies.dart';
import '../support/demo/demo_orders_repository.dart';
import '../support/demo/demo_store.dart';

/// Стыки экранов на настоящих маршрутах [ProfiApp]: запуск, смена роли, узкий
/// экран, крупный шрифт, клавиатура.
class _CountingOrders extends DemoOrdersRepository {
  _CountingOrders(super.store);

  final List<String> requests = [];

  @override
  Future<Page<Order>> feed({
    String? categoryId,
    String? cityId,
    String? districtId,
    int page = 1,
  }) {
    requests.add('feed');
    return super.feed(
      categoryId: categoryId,
      cityId: cityId,
      districtId: districtId,
      page: page,
    );
  }

  @override
  Future<Page<Order>> myOrders({int page = 1}) {
    requests.add('myOrders');
    return super.myOrders(page: page);
  }

  @override
  Future<Page<Bid>> myBids({int page = 1}) {
    requests.add('myBids');
    return super.myBids(page: page);
  }
}

/// Сессия подтверждается не сразу, как на медленной сети.
class _SlowAuth extends DemoAuthRepository {
  _SlowAuth(super.store);

  @override
  Future<User> me() async {
    await Future<void>.delayed(const Duration(seconds: 1));
    return super.me();
  }
}

const _onboarded = <String, Object>{'onboarding_done': true};

Future<_CountingOrders> _setup({
  Map<String, Object> prefs = _onboarded,
  UserRole? role,
}) async {
  await setupDemoDependencies(initialPrefs: prefs);
  final orders = _CountingOrders(getIt<DemoStore>());
  getIt
    ..unregister<OrdersRepository>()
    ..registerSingleton<OrdersRepository>(orders);
  if (role != null) {
    await loginDemo();
    if (role == UserRole.specialist) {
      await getIt<AuthCubit>().switchRole(role);
    }
  }
  return orders;
}

void _screen(
  WidgetTester tester,
  Size size, {
  double textScale = 1,
  bool still = true,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  if (still) {
    // Без заставки: эти проверки не про неё.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  }
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  addTearDown(tearDownDependencies);
}

/// Экран на Android: стекло без blur, как в [ProfiApp].
Widget _reduced(Widget child) => LiquidGlassQuality(reduced: true, child: child);

void main() {
  group('лишние запросы', () {
    testWidgets('холодный старт мастера: лента запрашивается один раз', (
      tester,
    ) async {
      _screen(tester, const Size(360, 740), still: false);
      final orders = await _setup(role: UserRole.specialist);

      await tester.pumpWidget(const ProfiApp());
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('service_splash')), findsOneWidget);
      expect(orders.requests, ['feed']);

      // Заставка открылась — экран не «вернулся», он только что загружен.
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('service_splash')), findsNothing);
      expect(orders.requests, ['feed']);

      // Настоящее возвращение на вкладку ленту обновляет.
      await tester.tap(find.byKey(const Key('nav_tab_3')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav_tab_0')));
      await tester.pumpAndSettle();
      expect(orders.requests, ['feed', 'feed']);
    });

    testWidgets('после смены роли экраны прежней роли на сервер не ходят', (
      tester,
    ) async {
      _screen(tester, const Size(360, 740), still: false);
      final orders = await _setup(role: UserRole.client);

      await tester.pumpWidget(const ProfiApp());
      await tester.pumpAndSettle();
      for (final tab in [1, 3]) {
        await tester.tap(find.byKey(Key('nav_tab_$tab')));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Я специалист'));
      await tester.pumpAndSettle();
      // Первое включение роли предлагает указать соцсети.
      final skip = find.byKey(const Key('verification_skip_button'));
      await tester.ensureVisible(skip);
      await tester.pumpAndSettle();
      await tester.tap(skip);
      await tester.pumpAndSettle();
      orders.requests.clear();

      await tester.tap(find.byKey(const Key('nav_tab_1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      // Экран клиента не просвечивает под «Моими откликами».
      expect(find.text('Мои заказы', skipOffstage: false), findsNothing);
      await tester.pumpAndSettle();
      expect(orders.requests, ['myBids']);
    });
  });

  group('первый экран', () {
    for (final (size, scale) in const [
      (Size(360, 740), 1.5),
      (Size(320, 640), 1.3),
    ]) {
      testWidgets('онбординг прокручивается: $size, шрифт $scale, тоҷикӣ', (
        tester,
      ) async {
        _screen(tester, size, textScale: scale);
        await _setup(prefs: const {'settings_locale': 'tg'});

        await tester.pumpWidget(const ProfiApp());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final guest = find.text('Бе вуруд идома додан');
        await tester.ensureVisible(guest);
        await tester.pumpAndSettle();
        await tester.tap(guest);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('bottom_nav')), findsOneWidget);
      });
    }

    testWidgets('онбординг помещается — кнопки у нижнего края, как раньше', (
      tester,
    ) async {
      _screen(tester, const Size(360, 740));
      await _setup(prefs: const {});

      await tester.pumpWidget(const ProfiApp());
      await tester.pumpAndSettle();
      final button = find.widgetWithText(OutlinedButton, 'Продолжить без входа');
      expect(tester.getRect(button).bottom, 740 - 24);
    });

    testWidgets('кто прошёл онбординг, его кнопок при входе не видит', (
      tester,
    ) async {
      _screen(tester, const Size(360, 740));
      SharedPreferences.setMockInitialValues(_onboarded);
      final tokens = InMemoryTokenStorage();
      await tokens.writeToken('token');
      // Ответа о сессии ещё нет: до него экран — заставка роутера.
      await configureDependencies(
        tokenStorage: tokens,
        registerData: (getIt) {
          registerDemoRepositories(getIt);
          final store = getIt<DemoStore>()..login('+992901234567');
          getIt
            ..unregister<AuthRepository>()
            ..registerSingleton<AuthRepository>(_SlowAuth(store));
        },
      );

      await tester.pumpWidget(const ProfiApp());
      await tester.pump(const Duration(milliseconds: 500));
      expect(getIt<AuthCubit>().state.status, AuthStatus.initializing);

      await tester.pump(const Duration(milliseconds: 600));
      for (var i = 0; i < 10; i++) {
        expect(find.text('Продолжить без входа'), findsNothing);
        await tester.pump(const Duration(milliseconds: 2));
      }
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bottom_nav')), findsOneWidget);
    });
  });

  group('обрезанный и наложенный текст', () {
    testWidgets('длинное имя в шапке чата — одной строкой с многоточием', (
      tester,
    ) async {
      _screen(tester, const Size(360, 740), textScale: 1.5);
      await tester.pumpWidget(
        wrapWithGlass(
          _reduced(
            const Scaffold(
              appBar: LiquidGlassAppBar(
                title: Text('Абдурахмонджон Сайфуддинов'),
              ),
            ),
          ),
        ),
      );
      final title = tester.renderObject<RenderParagraph>(
        find.text('Абдурахмонджон Сайфуддинов'),
      );
      expect(title.didExceedMaxLines, isTrue);
      expect(title.size.height, lessThan(kToolbarHeight));
    });

    for (final width in [320.0, 360.0]) {
      testWidgets('статус и дата отклика на экране $width dp', (tester) async {
        _screen(tester, Size(width, 1200), textScale: 1.3);
        await tester.pumpWidget(
          wrapWithGlass(
            Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: BidCardWidget(
                  bid: Bid(
                    id: 'b',
                    orderId: 'o',
                    message: 'Приеду сегодня',
                    status: BidStatus.contactsExchanged,
                    paidAmount: 5,
                    createdAt: DateTime(2026, 12, 28),
                  ),
                ),
              ),
            ),
            locale: const Locale('tg'),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final date = tester.getRect(find.text('28.12.2026'));
        expect(date.right, lessThanOrEqualTo(width - 16));
      });
    }

    testWidgets('подпись фильтра ленты не упирается в шапку', (tester) async {
      _screen(tester, const Size(360, 740));
      await _setup(role: UserRole.specialist);
      await tester.pumpWidget(const ProfiApp());
      await tester.pumpAndSettle();

      final header = tester.getRect(find.byType(LiquidGlassAppBar).first);
      final category = tester.getRect(
        find.descendant(
          of: find.byKey(const Key('feed_category_filter')),
          matching: find.text('Услуга'),
        ),
      );
      expect(category.top - header.bottom, greaterThanOrEqualTo(6));
      final city = tester.getRect(
        find.descendant(
          of: find.byKey(const Key('feed_city_filter')),
          matching: find.text('Город'),
        ),
      );
      final first = tester.getRect(
        find.byKey(const Key('feed_category_filter')),
      );
      expect(city.top, greaterThan(first.bottom));
    });

    testWidgets('подпись кнопки в две строки стоит по центру', (tester) async {
      _screen(tester, const Size(360, 740));
      await tester.pumpWidget(
        wrapWithGlass(
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 180,
                child: FilledButton(
                  onPressed: () {},
                  child: const Text('Бекор кардани филтрҳо'),
                ),
              ),
            ),
          ),
        ),
      );
      final label = tester.renderObject<RenderParagraph>(
        find.text('Бекор кардани филтрҳо'),
      );
      expect(label.textAlign, TextAlign.center);
    });

    testWidgets('у короткого и длинного диалога одинаковые поля', (
      tester,
    ) async {
      _screen(tester, const Size(360, 740));
      late BuildContext host;
      await tester.pumpWidget(
        wrapWithGlass(
          Builder(
            builder: (context) {
              host = context;
              return const Scaffold();
            },
          ),
        ),
      );
      final left = <double>[];
      for (final text in ['Да?', 'Длинное пояснение на несколько строк ' * 4]) {
        showGlassDialog<void>(
          context: host,
          builder: (_) => AlertDialog(
            insetPadding: EdgeInsets.zero,
            title: const Text('Заголовок'),
            content: Text(text),
          ),
        );
        await tester.pumpAndSettle();
        left.add(tester.getRect(find.text('Заголовок')).left);
        Navigator.of(host).pop();
        await tester.pumpAndSettle();
      }
      expect(left.first, left.last);
    });
  });

  testWidgets('диалог отзыва помещается на экране 320 dp', (tester) async {
    _screen(tester, const Size(320, 640));
    await _setup(role: UserRole.client);
    final store = getIt<DemoStore>()
      ..choose('order-201', 'bid-301')
      ..complete('order-201');
    await tester.pumpWidget(const ProfiApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav_tab_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('my_order_order-201')));
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('leave_review_button'));
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('review_star_5')));
    await tester.tap(find.byKey(const Key('review_star_2')));
    await tester.ensureVisible(find.byKey(const Key('review_submit_button')));
    await tester.tap(find.byKey(const Key('review_submit_button')));
    await tester.pumpAndSettle();
    expect(store.specialists.first.reviews.first.rating, 2);
  });

  testWidgets('поле диалога не остаётся полоской, когда выехала клавиатура', (
    tester,
  ) async {
    _screen(tester, const Size(320, 640), still: false);
    late BuildContext host;
    await tester.pumpWidget(
      wrapWithGlass(
        Builder(
          builder: (context) {
            host = context;
            return const Scaffold();
          },
        ),
      ),
    );
    showGlassDialog<void>(
      context: host,
      builder: (_) => AlertDialog(
        insetPadding: EdgeInsets.zero,
        scrollable: true,
        title: const Text('Отзыв'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [SizedBox(height: 90), TextField(key: Key('field'))],
        ),
        actions: [
          TextButton(onPressed: () {}, child: const Text('Отмена')),
          FilledButton(
            key: const Key('send'),
            onPressed: () {},
            child: const Text('Отправить'),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byKey(const Key('field')));
    // Клавиатура выезжает кадрами, как на устройстве.
    for (var step = 1; step <= 5; step++) {
      tester.view.viewInsets = FakeViewPadding(bottom: 56.0 * step);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();

    final field = tester.getRect(find.byKey(const Key('field')));
    expect(
      field.bottom,
      lessThanOrEqualTo(tester.getRect(find.text('Отмена')).top),
    );
  });

  testWidgets('вход с клавиатурой: кнопка под полем не спрятана', (
    tester,
  ) async {
    _screen(tester, const Size(360, 740));
    await _setup();
    await tester.pumpWidget(const ProfiApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav_tab_3')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    void expectAboveKeyboard(String label) => expect(
      tester.getRect(find.widgetWithText(FilledButton, label)).bottom,
      lessThanOrEqualTo(740 - 280),
    );

    await tester.showKeyboard(find.byKey(const Key('phone_field')));
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    expectAboveKeyboard('Получить код');

    await tester.enterText(
      find.byKey(const Key('phone_field')),
      '+992901234567',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('code_field')), '2222');
    await tester.pumpAndSettle();
    expect(find.text('Неверный код'), findsOneWidget);
    expectAboveKeyboard('Войти');
  });

  testWidgets('поле чата — одна сплошная капсула, без прямоугольника внутри', (
    tester,
  ) async {
    _screen(tester, const Size(360, 740));
    await _setup(role: UserRole.client);
    await tester.pumpWidget(const ProfiApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav_tab_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat_thread_chat-1')));
    await tester.pumpAndSettle();

    final field = find.byKey(const Key('chat_input_field'));
    expect(tester.widget<TextField>(field).decoration!.filled, isFalse);
    final glass = tester.widget<LiquidGlassSurface>(
      find.ancestor(of: field, matching: find.byType(LiquidGlassSurface)),
    );
    expect(
      glass.tint,
      LiquidGlassTokens.fill(AppTheme.light().colorScheme, solid: true),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('сквозь кромку сплошной шторки экран не просвечивает', (
    tester,
  ) async {
    _screen(tester, const Size(360, 740));
    await tester.pumpWidget(
      wrapWithGlass(
        _reduced(
          const LiquidGlassSurface(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            child: SizedBox.expand(),
          ),
        ),
      ),
    );
    final backing = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(LiquidGlassSurface),
            matching: find.byType(DecoratedBox),
          ),
        )
        .first;
    expect((backing.decoration as BoxDecoration).color?.a, 1);
  });
}
