import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../domain/orders_repository.dart';
import '../cubit/my_orders_cubit.dart';
import '../widgets/card_parts.dart';

/// «Мои заказы» клиента. Guest → предложение войти.
class MyOrdersPage extends StatelessWidget {
  const MyOrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Text(l10n.myOrdersTitle),
      ),
      body: BlocBuilder<AuthCubit, AuthState>(
        bloc: getIt<AuthCubit>(),
        builder: (context, auth) {
          if (!auth.isAuthenticated) {
            return const LoginRequiredView(returnTo: '/home/second');
          }
          return BlocProvider(
            create: (_) => MyOrdersCubit(getIt<OrdersRepository>())..load(),
            child: const _MyOrdersList(),
          );
        },
      ),
    );
  }
}

class _MyOrdersList extends StatefulWidget {
  const _MyOrdersList();

  @override
  State<_MyOrdersList> createState() => _MyOrdersListState();
}

class _MyOrdersListState extends State<_MyOrdersList> {
  static const _path = '/home/second';

  GoRouterDelegate? _delegate;
  bool _onTop = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final delegate = GoRouter.maybeOf(context)?.routerDelegate;
    if (identical(delegate, _delegate)) return;
    _delegate?.removeListener(_onRouteChanged);
    _delegate = delegate;
    if (delegate == null) return;
    _onTop = _isOnTop(delegate);
    delegate.addListener(_onRouteChanged);
  }

  @override
  void dispose() {
    _delegate?.removeListener(_onRouteChanged);
    super.dispose();
  }

  bool _isOnTop(GoRouterDelegate delegate) {
    final matches = delegate.currentConfiguration;
    return matches.isNotEmpty && matches.last.matchedLocation == _path;
  }

  /// Вкладка живёт постоянно, и список сам не узнаёт о новом заказе: после
  /// публикации из «+» человек видел «У вас пока нет заказов». Перечитываем
  /// каждый раз, когда экран снова оказался сверху.
  void _onRouteChanged() {
    final onTop = _isOnTop(_delegate!);
    final returned = onTop && !_onTop;
    _onTop = onTop;
    if (returned && mounted) context.read<MyOrdersCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MyOrdersCubit, MyOrdersState>(
      builder: (context, state) {
        // Смена состояния (спиннер → данные) — плавным перекрёстным затуханием.
        return BlocListener<MyOrdersCubit, MyOrdersState>(
          // Ошибка догрузки не выбрасывает уже загруженный список: сообщаем
          // снекбаром. Ошибка первичной загрузки — снекбаром только если
          // список уже есть, иначе её показывает ErrorView.
          listenWhen: (previous, current) =>
              (current.loadMoreError != null &&
                  current.loadMoreError != previous.loadMoreError) ||
              (current.error != null &&
                  current.error != previous.error &&
                  current.orders.isNotEmpty),
          listener: (context, state) {
            final failure = state.loadMoreError ?? state.error;
            if (failure != null) {
              showAppSnackBar(context, failure.localized(context.l10n));
            }
          },
          child: AppStateSwitcher(child: _content(context, state)),
        );
      },
    );
  }

  /// Содержимое списка: карточки заказов с каскадным появлением.
  Widget _content(BuildContext context, MyOrdersState state) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    // Скелетон — только когда показать нечего: обновление не должно
    // выбрасывать список, прокрутку и RefreshIndicator.
    if (state.loading && state.orders.isEmpty) {
      return const LoadingView(key: ValueKey('my-orders-loading'), shape: SkeletonShape.tiles);
    }
    // Экран ошибки — только когда показать нечем: иначе сбой обновления
    // выбрасывал бы уже загруженные заказы.
    if (state.error != null && state.orders.isEmpty) {
      return ErrorView(
        key: const ValueKey('my-orders-error'),
        failure: state.error!,
        onRetry: () => context.read<MyOrdersCubit>().load(),
      );
    }
    if (state.orders.isEmpty) {
      return EmptyView(
        key: const ValueKey('my-orders-empty'),
        message: l10n.noOrders,
        icon: Icons.assignment_outlined,
        action: FilledButton.icon(
          key: const Key('my_orders_empty_create'),
          onPressed: () => context.push('/order/create'),
          icon: const Icon(Icons.add),
          label: Text(l10n.createOrder),
        ),
      );
    }
    return RefreshIndicator(
      key: const ValueKey('my-orders-list'),
      displacement: LiquidGlassInsets.top(context) + 40,
      onRefresh: () => context.read<MyOrdersCubit>().load(),
      child: RevealList(
        padding: LiquidGlassInsets.content(context),
        itemCount: state.orders.length + (state.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == state.orders.length) {
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton(
                key: const Key('my_orders_load_more'),
                onPressed: state.loadingMore
                    ? null
                    : () => context.read<MyOrdersCubit>().loadMore(),
                child: state.loadingMore
                    ? const BusyIndicator(size: 18)
                    : Text(l10n.loadMore),
              ),
            );
          }
          final order = state.orders[index];
          final text = Theme.of(context).textTheme;
          final card = Card(
            child: Semantics(
              button: true,
              child: InkWell(
                key: Key('my_order_${order.id}'),
                // Возврат обновит список сам — см. _onRouteChanged.
                onTap: () => context.push('/order/${order.id}'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CardTitle(order.title),
                      // Своей строкой, а не справа: цена сжимала название.
                      if (order.budget != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          l10n.amountTjs(formatSomoni(order.budget!)),
                          style: text.titleSmall,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OrderBadge.order(context, order.status),
                          Text(
                            '${l10n.bidsCount(order.bidsCount)}'
                            ' • ${formatDate(order.createdAt, locale)}',
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          return PressableScale(child: card);
        },
      ),
    );
  }
}
