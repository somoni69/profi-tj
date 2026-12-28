import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/entities.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/catalog/presentation/pages/categories_page.dart';
import '../../features/chat/domain/chat_repository.dart';
import '../../features/chat/presentation/pages/chat_page.dart';
import '../../features/chat/presentation/pages/chats_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/notifications/presentation/widgets/unread_selector.dart';
import '../../features/orders/presentation/pages/create_order_page.dart';
import '../../features/orders/presentation/pages/feed_page.dart';
import '../../features/orders/presentation/pages/my_bids_page.dart';
import '../../features/orders/presentation/pages/my_orders_page.dart';
import '../../features/orders/presentation/pages/order_details_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/profile/presentation/pages/report_page.dart';
import '../../features/profile/presentation/pages/settings_page.dart';
import '../../features/specialist/presentation/pages/profile_edit_page.dart';
import '../../features/specialist/presentation/pages/specialist_page.dart';
import '../../features/specialist/presentation/pages/specialists_page.dart';
import '../../features/verification/presentation/pages/specialist_activation_page.dart';
import '../../features/verification/presentation/pages/verification_page.dart';
import '../../features/wallet/presentation/pages/topup_page.dart';
import '../../features/wallet/presentation/pages/wallet_page.dart';
import '../di/injection.dart';
import '../glass/liquid_glass.dart';
import '../l10n/l10n.dart';
import '../motion/app_motion.dart';
import '../motion/tab_switcher.dart';
import '../settings/settings_cubit.dart';
import 'session_gate.dart';

/// Пересчёт redirect при изменении auth/settings.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(List<Stream<dynamic>> streams) {
    for (final stream in streams) {
      _subscriptions.add(
        stream.asBroadcastStream().listen((_) => notifyListeners()),
      );
    }
  }

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}

/// Только то, от чего зависит redirect: конец загрузки, онбординг, выход.
///
/// Каждое обновление пересоздаёт записи открытых экранов, и future их `push`
/// уже не завершается, поэтому имя, роль, язык и тема роутер не трогают. Вход
/// тоже: с экрана входа уводит [leaveTo], остальные экраны гостю и так открыты.
List<Stream<dynamic>> _redirectChanges(AuthCubit auth, SettingsCubit settings) {
  var status = auth.state.status;
  var onboarding = settings.state.onboardingDone;
  return [
    auth.stream.where((state) {
      final before = status;
      status = state.status;
      final login =
          before == AuthStatus.guest && status == AuthStatus.authenticated;
      return status != before && !login;
    }),
    settings.stream.where((state) {
      final before = onboarding;
      onboarding = state.onboardingDone;
      return onboarding != before;
    }),
  ];
}

bool _isProtected(String path) {
  if (path == '/order/create') return false; // guest заполняет черновик
  if (path.startsWith('/report/')) return false; // POST /reports public
  return path.startsWith('/order/') ||
      path.startsWith('/chat/') ||
      path == '/verification' ||
      path == '/wallet/topup' ||
      path == '/notifications' ||
      path == '/profile/edit';
}

/// Экран из [_isProtected]: сессия может закончиться, пока он открыт.
Widget _private(GoRouterState state, Widget page) =>
    SessionGate(location: state.uri.toString(), child: page);

GoRouter buildRouter(AuthCubit authCubit, SettingsCubit settingsCubit) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: GoRouterRefreshStream(
      _redirectChanges(authCubit, settingsCubit),
    ),
    redirect: (context, state) {
      final settings = settingsCubit.state;
      final auth = authCubit.state;
      final path = state.uri.path;

      // Пока bootstrap не завершён — держим splash: первый кадр не ждёт
      // чтение токена/профиль, а splash показывает загрузку, а не онбординг.
      if (auth.status == AuthStatus.initializing) {
        return path == '/splash' ? null : '/splash';
      }
      if (!settings.onboardingDone) {
        return path == '/splash' ? null : '/splash';
      }
      if (path == '/splash') return '/home/main';

      if (path == '/auth') {
        if (auth.isAuthenticated) {
          return state.uri.queryParameters['returnTo'] ?? '/home/main';
        }
        return null;
      }
      if (_isProtected(path) && !auth.isAuthenticated) {
        return '/auth?returnTo=${Uri.encodeComponent(state.uri.toString())}';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
      GoRoute(
        path: '/auth',
        builder: (_, state) =>
            AuthPage(returnTo: state.uri.queryParameters['returnTo']),
      ),
      StatefulShellRoute(
        navigatorContainerBuilder: (_, navigationShell, children) =>
            TabSwitcher(
              index: navigationShell.currentIndex,
              children: children,
            ),
        builder: (_, _, navigationShell) =>
            HomeShell(navigationShell: navigationShell, authCubit: authCubit),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/main',
                builder: (_, _) => BlocBuilder<AuthCubit, AuthState>(
                  bloc: authCubit,
                  builder: (context, auth) => _RoleContentSwitcher(
                    child: auth.role == UserRole.specialist
                        // Лента заказов — только активированному мастеру:
                        // до проверки паспорта вместо неё экран верификации.
                        ? auth.canBrowseOrderFeed
                            ? const FeedPage(key: ValueKey('feed'))
                            : const SpecialistActivationPage(
                                key: ValueKey('feed-activation'),
                              )
                        : const CategoriesPage(key: ValueKey('categories')),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/second',
                builder: (_, _) => BlocBuilder<AuthCubit, AuthState>(
                  bloc: authCubit,
                  builder: (context, auth) => _RoleContentSwitcher(
                    child: auth.role == UserRole.specialist
                        ? const MyBidsPage(key: ValueKey('bids'))
                        : const MyOrdersPage(key: ValueKey('orders')),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/third',
                builder: (_, _) => BlocBuilder<AuthCubit, AuthState>(
                  bloc: authCubit,
                  builder: (context, auth) => _RoleContentSwitcher(
                    child: auth.role == UserRole.specialist
                        ? const WalletPage(key: ValueKey('wallet'))
                        : const ChatsPage(key: ValueKey('chats')),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/profile',
                builder: (_, _) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/category/:id/specialists',
        builder: (_, state) =>
            SpecialistsPage(categoryId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/specialist/:id',
        builder: (_, state) => RepositoryProvider<ChatRepository>.value(
          value: getIt<ChatRepository>(),
          child: SpecialistPage(specialistId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/order/create',
        builder: (_, state) => CreateOrderPage(
          initialCategoryId: state.uri.queryParameters['categoryId'],
        ),
      ),
      GoRoute(
        path: '/order/:id',
        builder: (_, state) => _private(
          state,
          RepositoryProvider<ChatRepository>.value(
            value: getIt<ChatRepository>(),
            child: OrderDetailsPage(orderId: state.pathParameters['id']!),
          ),
        ),
      ),
      GoRoute(
        path: '/verification',
        builder: (_, state) => _private(state, const VerificationPage()),
      ),
      GoRoute(
        path: '/wallet/topup',
        builder: (_, state) => _private(state, const TopupPage()),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (_, state) => _private(
          state,
          ChatPage(
            chatId: state.pathParameters['id']!,
            title: state.uri.queryParameters['title'],
          ),
        ),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, state) => _private(state, const NotificationsPage()),
      ),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
      GoRoute(
        path: '/profile/edit',
        builder: (_, state) => _private(state, const ProfileEditPage()),
      ),
      GoRoute(
        path: '/report/:type/:id',
        builder: (_, state) => ReportPage(
          reportableType: state.pathParameters['type']!,
          reportableId: state.pathParameters['id']!,
        ),
      ),
    ],
  );
}

/// Нижняя навигация: 4 вкладки, состав зависит от роли.
class HomeShell extends StatelessWidget {
  const HomeShell({
    super.key,
    required this.navigationShell,
    required this.authCubit,
  });

  final StatefulNavigationShell navigationShell;
  final AuthCubit authCubit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<AuthCubit, AuthState>(
      bloc: authCubit,
      builder: (context, auth) {
        final isSpecialist = auth.role == UserRole.specialist;
        if (navigationShell.currentIndex == 2) {
          unreadCounters()?.chatTabBuilt = true;
        }
        return Scaffold(
          extendBody: true,
          body: navigationShell,
          bottomNavigationBar: UnreadSelector<bool>(
            selector: (unread) => unread.hasUnreadChats,
            builder: (context, unreadChats) => LiquidGlassSplitBottomBar(
            key: const Key('bottom_nav'),
            selectedIndex: navigationShell.currentIndex,
            onTabSelected: (index) {
              unreadCounters()?.tabOpened(
                chatList: index == 2 && !isSpecialist,
              );
              navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              );
            },
            onActionPressed: isSpecialist
                ? null
                : () => context.push('/order/create'),
            actionIcon: Icons.add,
            actionLabel: l10n.createOrder,
            items: [
              LiquidTabItem(
                icon: isSpecialist ? Icons.assignment_outlined : Icons.search,
                activeIcon: isSpecialist ? Icons.assignment : Icons.search,
                title: isSpecialist ? l10n.tabFeed : l10n.tabSearch,
              ),
              LiquidTabItem(
                icon: isSpecialist
                    ? Icons.send_outlined
                    : Icons.receipt_long_outlined,
                activeIcon: isSpecialist ? Icons.send : Icons.receipt_long,
                title: isSpecialist ? l10n.tabMyBids : l10n.tabMyOrders,
              ),
              LiquidTabItem(
                icon: isSpecialist
                    ? Icons.account_balance_wallet_outlined
                    : Icons.chat_bubble_outline,
                activeIcon: isSpecialist
                    ? Icons.account_balance_wallet
                    : Icons.chat_bubble,
                title: isSpecialist ? l10n.tabWallet : l10n.tabChats,
                unreadLabel: !isSpecialist && unreadChats
                    ? l10n.chatsUnread
                    : null,
              ),
              LiquidTabItem(
                icon: Icons.person_outline,
                activeIcon: Icons.person,
                title: l10n.tabProfile,
                // У мастера вход в чаты в профиле.
                unreadLabel: isSpecialist && unreadChats
                    ? l10n.chatsUnread
                    : null,
              ),
            ],
          ),
          ),
        );
      },
    );
  }
}

/// Плавная смена содержимого вкладки при смене роли (клиент ↔ специалист).
///
/// Ветки [TabSwitcher] живут постоянно, поэтому анимируем
/// только содержимого ветки, а не всю навигацию: нижняя панель меняет подписи
/// сразу, а экран мягко заменяется — старый уходит вниз и гаснет, новый
/// приходит снизу. Так скачок между двумя разными наборами экранов читается
/// как переход, а не как переключение.
///
/// Дети обязаны иметь разные `key` — иначе `AnimatedSwitcher` не даст перехода.
class _RoleContentSwitcher extends StatefulWidget {
  const _RoleContentSwitcher({required this.child});

  final Widget child;

  @override
  State<_RoleContentSwitcher> createState() => _RoleContentSwitcherState();
}

class _RoleContentSwitcherState extends State<_RoleContentSwitcher> {
  int _hiddenSwitches = 0;

  @override
  void didUpdateWidget(_RoleContentSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Роль меняют на вкладке профиля, эта вкладка спрятана, и переход стоял бы
    // до возвращения на неё: экран прежней роли жил, снова ходил на сервер и
    // просвечивал под новым. Перехода никто не видит — меняем сразу.
    if (oldWidget.child.key != widget.child.key &&
        !TickerMode.valuesOf(context).enabled) {
      _hiddenSwitches++;
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    key: ValueKey(_hiddenSwitches),
    duration: AppMotion.duration(context, AppMotion.standard),
    reverseDuration: AppMotion.duration(context, AppMotion.fast),
    switchInCurve: AppMotion.enter,
    switchOutCurve: AppMotion.leave,
    // Сдвиг снаружи прозрачности: экран едет готовым слоем.
    transitionBuilder: (child, animation) => AnimatedBuilder(
      animation: animation,
      child: FadeTransition(opacity: animation, child: child),
      builder: (context, child) => Transform.translate(
        offset: Offset(0, AppMotion.blockOffsetPx * (1 - animation.value)),
        child: child,
      ),
    ),
    child: widget.child,
  );
}
