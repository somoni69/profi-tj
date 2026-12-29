import 'dart:io';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:profi_tj/core/a11y/large_text.dart';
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
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';
import 'package:profi_tj/features/verification/domain/entities.dart';

import '../helpers/harness.dart';
import 'package:profi_tj/features/purchases/domain/purchases_repository.dart';
import '../support/demo/demo_purchases_repository.dart';
import '../support/demo/demo_chat_repository.dart';
import '../support/demo/demo_orders_repository.dart';
import '../support/demo/demo_store.dart';

typedef WalkMode = ({
  Size size,
  double scale,
  Brightness theme,
  String locale,
});

/// Кто открыл приложение.
enum Visitor {
  firstRun('первый запуск'),
  guest('гость'),
  newClient('новый клиент'),
  client('клиент'),
  newMaster('новый мастер'),
  master('мастер');

  const Visitor(this.label);

  final String label;
}

extension WalkModeL10n on WalkMode {
  AppL10n get l10n => lookupAppL10n(Locale(locale));
}

class _Orders extends DemoOrdersRepository {
  _Orders(super.store);
  Failure? bidFailure;

  @override
  Future<Bid> createBid(
    String orderId, {
    double? proposedPrice,
    required String message,
    required String idempotencyKey,
  }) async {
    if (bidFailure != null) throw bidFailure!;
    return super.createBid(
      orderId,
      proposedPrice: proposedPrice,
      message: message,
      idempotencyKey: idempotencyKey,
    );
  }
}

class _Chat extends DemoChatRepository {
  _Chat(super.store);

  @override
  Future<ChatMessage> send(
    String chatId,
    String body, {
    String? attachmentPath,
  }) => throw const NetworkFailure();
}

class _Picker implements ImagePickerService {
  @override
  Future<String?> pick(ImageSource source) async => '/tmp/no-such-photo.jpg';
}

/// Обход экранов: настоящие маршруты и тема, демо-данные вместо сервера.
class Walk {
  Walk(this.tester, this.mode, this.onScreen);

  final WidgetTester tester;
  final WalkMode mode;

  /// Вызывается на каждом кадре обхода: имя экрана с номером прокрутки.
  final Future<void> Function(String screen) onScreen;

  late GoRouter router;
  late DemoStore store;
  late _Orders _orders;

  Future<void> start(Visitor visitor) async {
    // Промах мимо кнопки — ошибка обхода, а не повод смотреть чужой экран.
    WidgetController.hitTestWarningShouldBeFatal = true;
    addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
    final view = tester.view;
    const inset = FakeViewPadding(top: 24, bottom: 24);
    view
      ..devicePixelRatio = 1
      ..physicalSize = mode.size
      ..padding = inset
      ..viewPadding = inset;
    tester.platformDispatcher
      ..textScaleFactorTestValue = mode.scale
      // Без движения каждый экран готов сразу: обход идёт в разы быстрее.
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
    addTearDown(view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    addTearDown(tearDownDependencies);
    // Кэш картинок спрашивает временную папку: сети нет, снимки не грузятся.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => Directory.systemTemp.path,
    );

    await setupDemoDependencies(
      initialPrefs: {
        'onboarding_done': visitor != Visitor.firstRun,
        'settings_locale': mode.locale,
        'settings_theme': mode.theme == Brightness.dark ? 'dark' : 'light',
      },
    );
    store = getIt<DemoStore>();
    _orders = _Orders(store);
    getIt.allowReassignment = true;
    getIt
      ..registerSingleton<OrdersRepository>(_orders)
      ..registerSingleton<PurchasesRepository>(DemoPurchasesRepository(store))
      ..registerSingleton<ChatRepository>(_Chat(store))
      ..registerSingleton<ImagePickerService>(_Picker());
    final auth = getIt<AuthCubit>();
    final settings = getIt<SettingsCubit>();
    await auth.bootstrap();
    if (visitor.index > Visitor.guest.index) {
      final session = store.login('+992901234567');
      if (visitor == Visitor.newClient) {
        store
          ..threads = []
          ..orders = [];
      }
      if (visitor.index >= Visitor.newMaster.index) {
        store.switchRole(UserRole.specialist);
      }
      await auth.onLoggedIn(
        AuthSession(
          token: session.token,
          user: store.currentUser!,
          isNewUser: false,
        ),
      );
    }
    router = buildRouter(auth, settings);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: auth),
          BlocProvider.value(value: settings),
        ],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.state.themeMode,
          locale: Locale(mode.locale),
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          routerConfig: router,
          // Как на Android: панели без размытия, со сплошной заливкой.
          builder: (_, child) => LiquidGlassQuality(
            reduced: true,
            child: LiquidGlassBackdrop(child: AppTextScale(child: child!)),
          ),
        ),
      ),
    );
    await settle();
  }

  Future<void> finish() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  Future<void> settle([int ms = 500]) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(Duration(milliseconds: ms ~/ 4));
    }
  }

  Future<void> open(String path) async {
    router.go('/home/main');
    await settle();
    router.push(path);
    await settle();
  }

  Future<void> tab(int index) async {
    router.go(
      const ['/home/main', '/home/second', '/home/third', '/home/profile'][index],
    );
    await settle();
  }

  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await settle();
  }

  /// Снекбар уходит сам; в обходе ждать его незачем.
  Future<void> waitSnackBar() async {
    await tester.pump(const Duration(seconds: 5));
    await settle();
  }

  ScrollPosition? get _scroll {
    ScrollPosition? best;
    for (final element in find.byType(Scrollable).hitTestable().evaluate()) {
      final state = (element as StatefulElement).state as ScrollableState;
      if (state.position.axis != Axis.vertical) continue;
      if (state.position.maxScrollExtent <= 0) continue;
      if (best == null ||
          state.position.viewportDimension > best.viewportDimension) {
        best = state.position;
      }
    }
    return best;
  }

  /// Проверить экран целиком, прокручивая до конца.
  Future<void> look(String screen, {bool whole = true}) async {
    await onScreen(screen);
    if (!whole) return;
    for (var page = 1; page < 12; page++) {
      final position = _scroll;
      if (position == null ||
          position.pixels >= position.maxScrollExtent - 1) {
        return;
      }
      position.jumpTo(
        (position.pixels + position.viewportDimension * 0.6).clamp(
          0,
          position.maxScrollExtent,
        ),
      );
      await settle(80);
      await onScreen('$screen↓$page');
    }
  }

  Future<Finder> _bring(String key) async {
    final finder = find.byKey(Key(key));
    if (finder.evaluate().isEmpty) {
      final position = _scroll;
      position?.jumpTo(0);
      await settle(80);
      for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
        final now = _scroll;
        if (now == null) break;
        now.jumpTo((now.pixels + 200).clamp(0, now.maxScrollExtent));
        await settle(40);
      }
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pump();
    return finder;
  }

  Future<void> tap(String key) async {
    await tester.tap(await _bring(key));
    await settle();
  }

  Future<void> type(String key, String text) async {
    await tester.enterText(await _bring(key), text);
    await tester.pump();
  }

  void keyboard(bool on) {
    tester.view.viewInsets = on
        ? const FakeViewPadding(bottom: 280)
        : FakeViewPadding.zero;
  }

  // ── Маршруты обхода ──────────────────────────────────────────────────────

  Future<void> run(Visitor visitor) async {
    await start(visitor);
    await switch (visitor) {
      Visitor.firstRun => _firstRun(),
      Visitor.guest => _guest(),
      Visitor.newClient => _newClient(),
      Visitor.client => _client(),
      Visitor.master => _master(),
      Visitor.newMaster => _newMaster(),
    };
    await finish();
  }

  Future<void> _firstRun() => look('онбординг');

  Future<void> _guest() async {
    await look('каталог');
    await tap('category_cat-appliances');
    await look('каталог, раскрыта ниша', whole: false);
    _scroll?.jumpTo(0);
    await settle();
    await type('catalog_search_field', mode.locale == 'ru' ? 'уборка' : 'тоза');
    await settle();
    await look('поиск');
    await type('catalog_search_field', 'zzz');
    await settle();
    await look('поиск, пусто');

    await open('/category/sub-washing/specialists');
    await look('мастера');
    await tap('city_filter');
    await look('выбор города');
    await tap('glass_option_5');
    await look('мастера, пусто');
    // Каталог до первых одобренных мастеров.
    final specialists = store.specialists;
    store.specialists = [];
    await open('/category/sub-washing/specialists');
    await look('мастеров нет нигде');
    await tap('city_filter');
    await tap('glass_option_5');
    await look('мастеров нет нигде, город');
    store.specialists = specialists;

    await open('/specialist/spec-firdavs');
    await look('анкета мастера');
    await tap('portfolio_photo_0');
    await look('просмотр фото', whole: false);
    await back();
    await open('/report/user/spec-firdavs');
    await look('жалоба');
    await tap('report_reason_dropdown');
    await look('причина жалобы');
    await back();

    await tab(1);
    await look('мои заказы, гость');
    await tab(3);
    await look('профиль, гость');
    await open('/settings');
    await look('настройки, гость');

    await open('/order/create');
    await look('заказ, шаг 1');
    await tap('next_step_button');
    await look('заказ, шаг 1, ошибка', whole: false);
    await waitSnackBar();
    await tap('draft_category_cat-appliances');
    await tap('draft_subcategory_sub-washing');
    await look('заказ, услуга выбрана', whole: false);
    await tap('next_step_button');
    await look('заказ, шаг 2');
    await tap('next_step_button');
    await look('заказ, шаг 2, ошибка');
    await type('order_title_field', 'Починить стиральную машину');
    await type('order_description_field', 'Не сливает воду');
    FocusManager.instance.primaryFocus?.unfocus();
    await tap('add_photo_button');
    await look('заказ, шаг 2, фото');
    await tap('next_step_button');
    await look('заказ, шаг 3');
    await tap('publish_order_button');
    await look('заказ, шаг 3, ошибка', whole: false);
    await waitSnackBar();
    await tap('draft_city_dropdown');
    await tap('glass_option_0');
    await tap('order_date_button');
    await look('выбор даты');
    await tap('date_picker_confirm');
    await look('заказ, шаг 3, заполнен');
    await tap('publish_order_button');
    await look('вход из заказа');

    router.go('/home/main');
    await settle();
    await waitSnackBar();
    router.push('/auth');
    await settle();
    await look('вход, номер');
    await type('phone_field', '+992 90 12');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle();
    await look('вход, номер неверный');
    await type('phone_field', '+992901234567');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle();
    await look('вход, код');
    await type('code_field', '2222');
    await settle();
    await look('вход, код неверный');
  }

  Future<void> _client() async {
    await tab(1);
    await look('мои заказы');
    await open('/order/order-201');
    await look('заказ с откликами');
    await tap('cancel_order_button');
    await look('отменить?');
    await back();
    await tap('choose_bid_bid-301');
    await look('выбрать мастера?');
    await tap('confirm_choose_bid');
    await look('мастер выбран', whole: false);
    await waitSnackBar();
    await look('заказ в работе');
    await tap('complete_order_button');
    await look('завершить и оценить');
    await tap('review_submit_button');
    await waitSnackBar();
    await look('заказ завершён');
    await tab(2);
    await look('чаты');
    await open('/chat/chat-2?title=Сафаралӣ');
    await look('чат');
    await tap('chat_attach_button');
    await waitSnackBar();
    await look('чат, фото не ушло', whole: false);
    await tab(3);
    await look('профиль');
    await tap('edit_name_button');
    await type('edit_name_field', '1');
    await tap('edit_name_save');
    await look('имя, ошибка');
    await back();
    await open('/settings');
    await look('настройки');
    await tap('delete_account_button');
    await look('удалить аккаунт?');
    await back();
    await open('/order/no-such');
    await look('заказ не найден');
  }

  Future<void> _newClient() async {
    await tab(1);
    await look('мои заказы, пусто');
    await tab(2);
    await look('чаты, пусто');
    await open('/notifications');
    await look('уведомления');
    store.paymentsEnabled = false;
    await open('/chat-payment/spec-firdavs');
    await look('оплата чата недоступна');
  }

  Future<void> _master() async {
    await look('лента');
    await tap('feed_city_filter');
    await tap('glass_option_1');
    await look('лента, город', whole: false);
    await tap('feed_city_filter');
    await tap('glass_option_6');
    await look('лента, пусто');
    await tap('feed_reset_filters');
    await tap('respond_order_order-101');
    await look('отклик');
    await tap('bid_submit_button');
    await look('отклик, ошибка');
    await type('bid_message_field', 'Приеду сегодня');
    _orders.bidFailure = const PaymentRequiredFailure();
    await tap('bid_submit_button');
    await look('отклики закончились');
    await tap('bid_plans_button');
    await look('пакеты откликов');
    // «Назад» возвращает к тому же отклику.
    await back();
    _orders.bidFailure = null;
    await tap('bid_submit_button');
    await look('отклик отправлен', whole: false);
    await waitSnackBar();
    await open('/order/order-102');
    await look('заказ глазами мастера');
    await open('/order/order-101');
    await look('заказ с моим откликом');
    await tab(1);
    await look('мои отклики');
    await tab(2);
    await look('отклики мастера');
    await tab(3);
    await look('профиль мастера');
    await tap('specialist_chats_tile');
    await look('чаты мастера');
    await back();
    await open('/profile/edit');
    await look('анкета');
    await tap('add_service_button');
    await tap('service_add_confirm');
    await look('добавить услугу');
    await type('service_price_field', '100');
    await tap('service_add_confirm');
    await tap('add_portfolio_button');
    await look('анкета заполнена');
    _scroll?.jumpTo(0);
    await settle(80);
    await type('profile_experience_field', '99');
    await settle();
    await look('анкета, ошибка', whole: false);
    await back();
    await look('анкета не сохранена');
  }

  Future<void> _newMaster() async {
    // Так приложение встречает каждого нового мастера: анкета на проверке,
    // откликов нет, оплата ещё не включена.
    void approval(ApprovalStatus status, {String? reason}) =>
        store.mySpecialistProfile = store.ensureMyProfile().copyWith(
          approval: status,
          declineReason: reason,
        );
    approval(ApprovalStatus.pending);
    store
      ..responsesLeft = 0
      ..paymentsEnabled = false;
    await tab(1);
    await tab(0);
    await look('лента нового мастера');
    await tap('respond_order_order-101');
    await look('отклик, анкета на проверке');
    await back();
    await open('/order/order-102');
    await look('заказ, анкета на проверке');
    await tab(2);
    await look('пакеты, оплата недоступна');
    await open('/profile/edit');
    await look('анкета на проверке, пустая');
    await tab(0);
    await tap('feed_city_filter');
    await tap('glass_option_6');
    await look('лента пуста, анкета на проверке');
    await tap('feed_reset_filters');
    approval(ApprovalStatus.declined, reason: 'Нет фото работ');
    await tab(1);
    await tab(0);
    await look('лента, анкету не одобрили');
    approval(ApprovalStatus.approved);
    await tab(1);
    await tab(0);
    await tap('respond_order_order-101');
    await look('отклик, пакет купить нельзя');
    await open('/verification?first=1');
    await look('знак, первый шаг');
    await tap('socials_save_button');
    await look('знак, соцсети не указаны');
    await type('instagram_field', 'usto.karim');
    await type('telegram_field', 'usto_karim');
    await tap('socials_save_button');
    await look('знак получен');
    await waitSnackBar();
    store.socials = const SocialLinks(
      instagram: 'usto.karim',
      revokedReason: 'Профиль принадлежит другому человеку',
    );
    await open('/verification');
    await look('знак снят');
  }
}
