import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../../catalog/domain/entities.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../../specialist/presentation/master_approval.dart';
import '../../../specialist/presentation/widgets/approval_notice.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';
import '../cubit/feed_cubit.dart';
import '../master_bids_session.dart';
import '../widgets/bid_sheet.dart';
import '../widgets/card_parts.dart';
import '../widgets/order_card.dart';
import '../widgets/refresh_on_return.dart';

/// Лента заказов специалиста: фильтры категория/город/район, отклик.
class FeedPage extends StatelessWidget {
  const FeedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Text(l10n.feedTitle),
        actions: const [NotificationsBell()],
      ),
      body: BlocBuilder<AuthCubit, AuthState>(
        bloc: getIt<AuthCubit>(),
        builder: (context, auth) {
          if (!auth.isAuthenticated) {
            return const LoginRequiredView(returnTo: '/home/main');
          }
          return BlocProvider(
            create: (_) =>
                FeedCubit(getIt<OrdersRepository>(), getIt<CatalogRepository>())
                  ..load(),
            child: Builder(
              builder: (context) => RefreshOnReturn(
                onReturn: context.read<FeedCubit>().refreshOnReturn,
                child: const _FeedView(),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FeedView extends StatelessWidget {
  const _FeedView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    return BlocBuilder<FeedCubit, FeedState>(
      builder: (context, state) {
        final cubit = context.read<FeedCubit>();
        final flatCategories = flattenCategories(state.categories);
        final stacked = context.largeText;
        return Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                // Подпись поля стоит на его верхней кромке: с меньшим отступом
                // она упиралась в шапку.
                16 + LiquidGlassInsets.top(context),
                16,
                0,
              ),
              child: Column(
                children: [
                  GlassPickerField<String?>(
                    key: const Key('feed_category_filter'),
                    label: l10n.filterCategory,
                    value: state.categoryId,
                    options: [
                      GlassOption(value: null, label: l10n.filterAll),
                      for (final category in flatCategories.where(
                        (c) => c.parentId != null,
                      ))
                        GlassOption(
                          value: category.id,
                          label: category.nameFor(locale),
                        ),
                    ],
                    onChanged: (value) => cubit.applyFilters(
                      categoryId: value,
                      cityId: state.cityId,
                      districtId: state.districtId,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Крупный шрифт: город и район друг под другом.
                  Flex(
                    direction: stacked ? Axis.vertical : Axis.horizontal,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Expanded(
                        flex: stacked ? 0 : 1,
                        child: GlassPickerField<String?>(
                          key: const Key('feed_city_filter'),
                          label: l10n.filterCity,
                          value: state.cityId,
                          options: [
                            GlassOption(value: null, label: l10n.filterAll),
                            for (final city in state.cities)
                              GlassOption(
                                value: city.id,
                                label: city.nameFor(locale),
                              ),
                          ],
                          onChanged: (value) => cubit.applyFilters(
                            categoryId: state.categoryId,
                            cityId: value,
                          ),
                        ),
                      ),
                      if (state.districts.isNotEmpty) ...[
                        const SizedBox(width: 12, height: 12),
                        Expanded(
                          flex: stacked ? 0 : 1,
                          child: GlassPickerField<String?>(
                            key: const Key('feed_district_filter'),
                            label: l10n.filterDistrict,
                            value: state.districtId,
                            options: [
                              GlassOption(value: null, label: l10n.filterAll),
                              for (final district in state.districts)
                                GlassOption(
                                  value: district.id,
                                  label: district.nameFor(locale),
                                ),
                            ],
                            onChanged: (value) => cubit.applyFilters(
                              categoryId: state.categoryId,
                              cityId: state.cityId,
                              districtId: value,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              // Отступ под шапку уже взяли фильтры: списку он не нужен.
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: Builder(
                  builder: (context) {
                    // Смена состояния (спиннер → данные) — плавным перекрёстным затуханием.
                    return BlocListener<FeedCubit, FeedState>(
                      // Ошибка догрузки не выбрасывает уже загруженный список:
                      // сообщаем снекбаром. Ошибка первичной загрузки — снекбаром
                      // только если список уже есть, иначе её показывает ErrorView.
                      listenWhen: (previous, current) =>
                          (current.loadMoreError != null &&
                              current.loadMoreError !=
                                  previous.loadMoreError) ||
                          (current.error != null &&
                              current.error != previous.error &&
                              current.orders.isNotEmpty),
                      listener: (context, state) {
                        final failure = state.loadMoreError ?? state.error;
                        if (failure != null) {
                          showAppSnackBar(context, failure.localized(l10n));
                        }
                      },
                      child: MasterApprovalBuilder(
                        builder: (context, approval) => AppStateSwitcher(
                          child: _content(context, state, cubit, approval),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Содержимое ленты: список заказов с каскадным появлением.
  Widget _content(
    BuildContext context,
    FeedState state,
    FeedCubit cubit,
    MasterApproval approval,
  ) {
    final l10n = context.l10n;
    Future<void> refresh() =>
        Future.wait([cubit.load(), approval.refresh()]);
    // Откликаться ещё нельзя: говорим до того, как мастер выберет заказ.
    ApprovalNotice? notice({bool openProfile = true}) => approval.blocked
        ? ApprovalNotice(
            key: const Key('feed_approval_notice'),
            status: approval.value.status,
            reason: approval.value.reason,
            openProfile: openProfile,
          )
        : null;
    // Скелетон — только когда показать нечего: обновление не должно
    // выбрасывать список, прокрутку и RefreshIndicator.
    if (state.loading && state.orders.isEmpty) {
      return const LoadingView(key: ValueKey('feed-loading'), shape: SkeletonShape.orders);
    }
    // Экран ошибки — только когда показать нечего: иначе сбой обновления
    // выбрасывал бы уже загруженные заказы.
    if (state.error != null && state.orders.isEmpty) {
      return ErrorView(
        key: const ValueKey('feed-error'),
        failure: state.error!,
        onRetry: cubit.load,
      );
    }
    if (state.orders.isEmpty) {
      return EmptyView(
        key: const ValueKey('feed-empty'),
        message: state.hasFilters
            ? l10n.noFeedOrdersFiltered
            : l10n.noFeedOrdersHint,
        icon: Icons.assignment_outlined,
        action: Column(
          children: [
            // Без фильтров в анкету и так ведёт кнопка ниже.
            ?notice(openProfile: false),
            if (state.hasFilters)
              FilledButton(
                key: const Key('feed_reset_filters'),
                onPressed: cubit.resetFilters,
                child: Text(l10n.resetFilters),
              )
            else
              // Вернётся с добавленной услугой — ленту обновит
              // RefreshOnReturn.
              FilledButton(
                key: const Key('feed_check_services'),
                onPressed: () => context.push('/profile/edit'),
                child: Text(
                  l10n.checkMyServices,
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: 8),
            // Пустой экран не тянется вниз: без кнопки обновить его нечем.
            TextButton(
              key: const Key('feed_refresh'),
              onPressed: refresh,
              child: Text(l10n.refresh),
            ),
            // С крупным шрифтом кнопки иначе остаются под панелью вкладок.
            SizedBox(height: LiquidGlassInsets.bottom(context)),
          ],
        ),
      );
    }
    final top = [?notice()];
    return RefreshIndicator(
      key: const ValueKey('feed-list'),
      onRefresh: refresh,
      child: RevealList(
        padding: LiquidGlassInsets.content(context),
        itemCount: top.length + state.orders.length + (state.hasMore ? 1 : 0),
        itemBuilder: (context, position) {
          if (position < top.length) return top[position];
          final index = position - top.length;
          if (index == state.orders.length) {
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton(
                key: const Key('feed_load_more'),
                onPressed: state.loadingMore ? null : cubit.loadMore,
                child: state.loadingMore
                    ? const BusyIndicator(size: 18)
                    : Text(l10n.loadMore),
              ),
            );
          }
          final order = state.orders[index];
          return OrderCardWidget(
            order: order,
            onTap: () => context.push('/order/${order.id}'),
            trailing: SizedBox(
              width: double.infinity,
              child: _RespondAction(order: order),
            ),
          );
        },
      ),
    );
  }
}

/// Действие на карточке. Там, где отклик уже есть, платной кнопки нет;
/// цену и остаток откликов показывает шторка до отправки.
class _RespondAction extends StatelessWidget {
  const _RespondAction({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<Set<String>>(
      valueListenable: MasterBidsSession.current().respondedOrderIds,
      builder: (context, responded, _) =>
          order.myBidStatus != null || responded.contains(order.id)
          ? OutlinedButton.icon(
              key: Key('responded_order_${order.id}'),
              onPressed: () => context.push('/order/${order.id}'),
              icon: const Icon(Icons.check),
              label: Text(l10n.bidAlreadySent, textAlign: TextAlign.center),
            )
          : FilledButton(
              key: Key('respond_order_${order.id}'),
              style: softActionStyle(context),
              onPressed: () => BidSheet.show(context, order),
              child: Text(l10n.bidAction, textAlign: TextAlign.center),
            ),
    );
  }
}
