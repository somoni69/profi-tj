import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../domain/orders_repository.dart';
import '../cubit/my_orders_cubit.dart';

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
      floatingActionButton: BlocBuilder<AuthCubit, AuthState>(
        bloc: getIt<AuthCubit>(),
        builder: (context, auth) {
          if (!auth.isAuthenticated) return const SizedBox.shrink();
          // Слот FAB не знает о нижней капсуле (extendBody) — поднимаем вручную.
          return Padding(
            padding: EdgeInsets.only(
              bottom: LiquidGlassInsets.bottomBarExtent(context),
            ),
            child: LiquidGlassFab(
              key: const Key('my_orders_create_button'),
              onPressed: () => context.push('/order/create'),
              icon: Icons.add,
              label: Text(l10n.createOrder),
            ),
          );
        },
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

class _MyOrdersList extends StatelessWidget {
  const _MyOrdersList();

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
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.loadMore),
              ),
            );
          }
          final order = state.orders[index];
          final card = Card(
            child: ListTile(
              key: Key('my_order_${order.id}'),
              onTap: () async {
                await context.push('/order/${order.id}');
                if (context.mounted) context.read<MyOrdersCubit>().load();
              },
              title: Text(order.title),
              subtitle: Text(
                '${orderStatusLabel(l10n, order.status)}'
                ' • ${l10n.bidsCount(order.bidsCount)}'
                ' • ${formatDate(order.createdAt, locale)}',
              ),
              trailing: order.budget == null
                  ? null
                  : Text(l10n.amountTjs(formatMoney(order.budget!))),
            ),
          );
          return PressableScale(child: card);
        },
      ),
    );
  }
}
