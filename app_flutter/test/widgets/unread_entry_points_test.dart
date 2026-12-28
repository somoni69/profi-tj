import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:profi_tj/app.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:profi_tj/core/push/push_message.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/core/widgets/unread_dot.dart';
import 'package:profi_tj/features/auth/domain/auth_repository.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/pages/chat_page.dart';
import 'package:profi_tj/features/notifications/domain/entities.dart';
import 'package:profi_tj/features/notifications/domain/notifications_repository.dart';
import 'package:profi_tj/features/notifications/presentation/cubit/unread_cubit.dart';
import 'package:profi_tj/features/notifications/presentation/open_target.dart';
import 'package:profi_tj/features/orders/presentation/pages/order_details_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_auth_repository.dart';
import '../support/demo/demo_chat_repository.dart';
import '../support/demo/demo_dependencies.dart';
import '../support/demo/demo_notifications_repository.dart';
import '../support/demo/demo_store.dart';

class _Push implements PushMessageSource {
  final foreground = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();
  PushMessage? initial;

  @override
  Stream<PushMessage> get onForeground => foreground.stream;
  @override
  Stream<PushMessage> get onOpened => opened.stream;
  @override
  Future<PushMessage?> initialMessage() async => initial;
}

/// Считает запросы списка чатов.
class _Chats extends DemoChatRepository {
  _Chats(super.store);

  int calls = 0;

  @override
  Future<Page<ChatThread>> threads({int page = 1}) {
    calls++;
    return super.threads(page: page);
  }
}

/// Профиль приходит, когда разрешит тест.
class _SlowAuth extends DemoAuthRepository {
  _SlowAuth(super.store);

  final gate = Completer<void>();

  @override
  Future<User> me() async {
    await gate.future;
    return super.me();
  }
}

final _notification = AppNotification(
  id: 'n1',
  type: 'bid_received',
  title: 'Новый отклик',
  body: '',
  data: const {'order_id': 'order-1'},
  createdAt: DateTime(2026, 12, 28),
);

void main() {
  late _Push push;
  late _SlowAuth slowAuth;

  setUp(() => push = _Push());
  tearDown(tearDownDependencies);

  Future<_Chats> configure({
    bool token = false,
    bool onboarded = true,
    int unreadInChat = 0,
  }) async {
    SharedPreferences.setMockInitialValues({'onboarding_done': onboarded});
    final tokens = InMemoryTokenStorage();
    late final _Chats chats;
    if (token) await tokens.writeToken('token');
    await configureDependencies(
      tokenStorage: tokens,
      registerData: (getIt) {
        registerDemoRepositories(getIt);
        final store = getIt<DemoStore>();
        store.threads = [
          for (final (i, thread) in store.threads.indexed)
            thread.copyWith(unreadCount: i == 0 ? unreadInChat : 0),
        ];
        chats = _Chats(store);
        getIt
          ..unregister<ChatRepository>()
          ..registerSingleton<ChatRepository>(chats);
        slowAuth = _SlowAuth(store);
        if (token) {
          store.login('+992901234567');
          getIt
            ..unregister<AuthRepository>()
            ..registerSingleton<AuthRepository>(slowAuth);
        }
        (getIt<NotificationsRepository>() as DemoNotificationsRepository)
            .items = [
          _notification,
        ];
        getIt.registerSingleton<PushMessageSource>(push);
      },
    );
    return chats;
  }

  Future<GoRouter> pumpApp(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProfiApp());
    await tester.pumpAndSettle();
    return tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
        as GoRouter;
  }

  List<String> stack(GoRouter router) => [
    for (final match in router.routerDelegate.currentConfiguration.matches)
      match is ShellRouteMatch
          ? match.matches.last.matchedLocation
          : match.matchedLocation,
  ];

  Finder dotIn(Finder parent) =>
      find.descendant(of: parent, matching: find.byType(UnreadDot));
  final bar = find.byKey(const Key('bottom_nav'));
  final bell = find.byKey(const Key('notifications_bell'));

  group('Входы и метки', () {
    testWidgets('гость: ни колокольчика, ни запросов', (tester) async {
      await configure();
      await pumpApp(tester);
      expect(bell, findsNothing);
      await tester.tap(find.byKey(const Key('nav_tab_3')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notifications_tile')), findsNothing);
      final feed =
          getIt<NotificationsRepository>() as DemoNotificationsRepository;
      expect(feed.calls, isEmpty);
    });

    testWidgets('клиент: число на колокольчике и в профиле, точка на «Чатах»', (
      tester,
    ) async {
      await configure(unreadInChat: 2);
      await loginDemo();
      final router = await pumpApp(tester);
      final semantics = tester.ensureSemantics();

      expect(find.byTooltip('Уведомления, 1 непрочитанное'), findsOneWidget);
      expect(find.descendant(of: bell, matching: find.text('1')), findsOne);
      expect(dotIn(bar), findsOneWidget);
      expect(
        tester.getSemantics(find.byKey(const Key('nav_tab_2'))).label,
        'Чаты, есть новые сообщения',
      );
      expect(
        tester.getSemantics(find.byKey(const Key('nav_tab_1'))).label,
        'Мои заказы',
      );

      // Прочитали переписку — точка погасла без запроса.
      final chatId = getIt<DemoStore>().threads.first.id;
      router.push('/chat/$chatId');
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(dotIn(bar), findsNothing);

      await tester.tap(find.byKey(const Key('nav_tab_3')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('notifications_tile')));
      await tester.pumpAndSettle();
      expect(currentLocation(router), '/notifications');
      semantics.dispose();
    });

    testWidgets('роль переносит точку между «Чатами» и «Профилем»', (
      tester,
    ) async {
      await configure(unreadInChat: 1);
      await loginDemo();
      await pumpApp(tester);
      final semantics = tester.ensureSemantics();
      String label(int tab) =>
          tester.getSemantics(find.byKey(Key('nav_tab_$tab'))).label;
      final auth = getIt<AuthCubit>();

      expect(label(2), 'Чаты, есть новые сообщения');
      expect(label(3), 'Профиль');

      await auth.switchRole(UserRole.specialist);
      await tester.pumpAndSettle();
      expect(bell, findsOneWidget);
      expect(dotIn(bar), findsOneWidget);
      expect(label(2), 'Кошелёк');
      expect(label(3), 'Профиль, есть новые сообщения');

      await tester.tap(find.byKey(const Key('nav_tab_3')));
      await tester.pumpAndSettle();
      final tile = find.byKey(const Key('specialist_chats_tile'));
      expect(dotIn(tile), findsOneWidget);

      // Прочитали — точек нет ни там, ни там.
      getIt<UnreadCubit>().chatRead(getIt<DemoStore>().threads.first.id);
      await tester.pumpAndSettle();
      expect(find.byType(UnreadDot), findsNothing);

      getIt<UnreadCubit>().chatMessageArrived('chat-new');
      await tester.pumpAndSettle();
      expect(label(3), 'Профиль, есть новые сообщения');
      await auth.switchRole(UserRole.client);
      await tester.pumpAndSettle();
      expect(label(2), 'Чаты, есть новые сообщения');
      expect(label(3), 'Профиль');

      await auth.switchRole(UserRole.specialist);
      await auth.logout();
      await tester.pumpAndSettle();
      expect(dotIn(bar), findsNothing);
      expect(label(3), 'Профиль');
      semantics.dispose();
    });

    testWidgets('экран чатов мастера: возврат в приложение — один запрос', (
      tester,
    ) async {
      final chats = await configure(unreadInChat: 1);
      await loginDemo();
      await getIt<AuthCubit>().switchRole(UserRole.specialist);
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('nav_tab_3')));
      await tester.pumpAndSettle();
      expect(chats.calls, 1);
      await tester.tap(find.byKey(const Key('specialist_chats_tile')));
      await tester.pumpAndSettle();
      expect(chats.calls, 2);
      expect(getIt<UnreadCubit>().chatListVisible, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(chats.calls, 3);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(getIt<UnreadCubit>().chatListVisible, isFalse);
    });

    testWidgets('вход со вкладки «Чаты»: список один раз, точка есть', (
      tester,
    ) async {
      final chats = await configure(unreadInChat: 1);
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('nav_tab_2')));
      await tester.pumpAndSettle();
      expect(chats.calls, 0);
      await loginDemo();
      await tester.pumpAndSettle();
      expect(chats.calls, 1);
      expect(dotIn(bar), findsOneWidget);
    });

    testWidgets('мастер без проверки паспорта тоже видит колокольчик', (
      tester,
    ) async {
      await configure();
      final store = getIt<DemoStore>();
      final user = store
          .login('+992901234567')
          .user
          .copyWith(activeRole: UserRole.specialist);
      await getIt<AuthCubit>().onLoggedIn(
        AuthSession(token: 't', user: user, isNewUser: false),
      );
      await pumpApp(tester);
      expect(
        find.byKey(const Key('specialist_activation_cta')),
        findsOneWidget,
      );
      expect(bell, findsOneWidget);
    });

    testWidgets('точка едет вместе с иконкой, без неё панель прежняя', (
      tester,
    ) async {
      var selected = 0;
      String? label;
      late StateSetter update;
      await tester.pumpWidget(
        wrapWithGlass(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return Scaffold(
                bottomNavigationBar: LiquidGlassSplitBottomBar(
                  selectedIndex: selected,
                  onTabSelected: (_) {},
                  items: [
                    const LiquidTabItem(icon: Icons.search, title: 'Поиск'),
                    LiquidTabItem(
                      icon: Icons.chat_bubble_outline,
                      title: 'Чаты',
                      unreadLabel: label,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
      Flow flow() => tester.widget<Flow>(find.byType(Flow));
      final before = flow().children.length;
      expect(find.byType(UnreadDot), findsNothing);

      update(() => label = 'новые');
      await tester.pump();
      expect(flow().children, hasLength(before + 1));
      // Иконок две, обычная и активная; место есть у той, что нарисована.
      final icons = find.byIcon(Icons.chat_bubble_outline);
      double gap() =>
          tester.getTopLeft(find.byType(UnreadDot)).dx -
          math.max(
            tester.getTopLeft(icons.first).dx,
            tester.getTopLeft(icons.last).dx,
          );
      final rest = gap();

      update(() => selected = 1);
      await tester.pump();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        expect(gap(), moreOrLessEquals(rest, epsilon: 0.01));
      }
      await tester.pumpAndSettle();
      expect(gap(), moreOrLessEquals(rest, epsilon: 0.01));

      update(() => label = null);
      await tester.pumpAndSettle();
      expect(find.byType(UnreadDot), findsNothing);
      expect(flow().children, hasLength(before));
    });
  });

  group('Push', () {
    PushMessage message(String type, Map<String, String> data) =>
        PushMessage({'type': type, ...data});

    testWidgets('холодный старт: ждёт сессию, «назад» ведёт на главную', (
      tester,
    ) async {
      final orderId = DemoStore().orders.first.id;
      push.initial = message('bid_received', {'order_id': orderId});
      await configure(token: true);
      await tester.pumpWidget(const ProfiApp());
      await tester.pump(const Duration(seconds: 3));
      expect(getIt<AuthCubit>().state.status, AuthStatus.initializing);
      expect(find.byType(OrderDetailsPage), findsNothing);

      slowAuth.gate.complete();
      final router = await pumpApp(tester);
      expect(stack(router), ['/home/main', '/order/$orderId']);
      expect(find.byType(OrderDetailsPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(stack(router), ['/home/main']);
    });

    testWidgets('холодный старт: ждёт онбординг', (tester) async {
      push.initial = message('chat_message', {'chat_id': 'chat-1'});
      await configure(token: true, onboarded: false);
      slowAuth.gate.complete();
      final router = await pumpApp(tester);
      expect(stack(router), ['/splash']);

      await getIt<SettingsCubit>().completeOnboarding();
      await tester.pumpAndSettle();
      expect(stack(router), ['/home/main', '/chat/chat-1']);
    });

    testWidgets('гостю push ничего не открывает — и после входа тоже', (
      tester,
    ) async {
      push.initial = message('bid_received', {'order_id': 'order-1'});
      await configure();
      final router = await pumpApp(tester);
      expect(stack(router), ['/home/main']);
      await loginDemo();
      await tester.pumpAndSettle();
      expect(stack(router), ['/home/main']);
    });

    testWidgets('чат из push: имя собеседника, второй экран не открывается', (
      tester,
    ) async {
      await configure();
      await loginDemo();
      final router = await pumpApp(tester);
      final thread = getIt<DemoStore>().threads.first;
      final data = {'chat_id': thread.id, 'order_id': thread.orderId};
      push.opened.add(message('chat_message', data));
      await tester.pumpAndSettle();
      expect(find.byType(ChatPage), findsOneWidget);
      expect(find.text(thread.interlocutorName), findsOneWidget);

      push.opened.add(message('chat_message', data));
      await tester.pumpAndSettle();
      expect(stack(router), ['/home/main', '/chat/${thread.id}']);
    });

    testWidgets('чужая роль: push мастеру не открывает экран клиента', (
      tester,
    ) async {
      await configure();
      await loginDemo();
      final router = await pumpApp(tester);
      push.opened.add(message('bid_refunded', {'order_id': 'order-1'}));
      await tester.pumpAndSettle();
      expect(find.text('Уведомление для мастера'), findsOneWidget);
      expect(stack(router), ['/home/main']);
      await tester.tap(find.byKey(const Key('notification_switch_role')));
      await tester.pumpAndSettle();
      expect(stack(router), ['/home/third']);
    });

    testWidgets('незнакомый тип: приложение просто открыто', (tester) async {
      await configure();
      await loginDemo();
      final router = await pumpApp(tester);
      push.opened.add(message('promo', {'order_id': 'order-1'}));
      push.opened.add(PushMessage(const {}));
      await tester.pumpAndSettle();
      expect(stack(router), ['/home/main']);
    });

    testWidgets('открытое приложение: счётчики обновились, экран тот же', (
      tester,
    ) async {
      await configure();
      await loginDemo();
      final router = await pumpApp(tester);
      final unread = getIt<UnreadCubit>();
      final feed =
          getIt<NotificationsRepository>() as DemoNotificationsRepository;
      final chatId = getIt<DemoStore>().threads.first.id;
      expect(dotIn(bar), findsNothing);

      feed.items = [];
      feed.calls.clear();
      push.foreground.add(message('bid_received', {'order_id': 'order-1'}));
      push.foreground.add(message('order_published', {'order_id': 'order-1'}));
      push.foreground.add(message('chat_message', {'chat_id': chatId}));
      await tester.pumpAndSettle();
      expect(feed.calls, ['count']);
      expect(unread.state.notifications, 0);
      expect(dotIn(bar), findsOneWidget);
      expect(stack(router), ['/home/main']);

      // Сообщение в чат, который уже на экране, непрочитанным не считается.
      router.push('/chat/$chatId');
      await tester.pumpAndSettle();
      push.foreground.add(message('chat_message', {'chat_id': chatId}));
      await tester.pumpAndSettle();
      expect(unread.state.hasUnreadChats, isFalse);
    });
  });
}
