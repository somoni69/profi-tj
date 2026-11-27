import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../../catalog/domain/entities.dart';
import '../../domain/orders_repository.dart';
import '../cubit/feed_cubit.dart';
import '../widgets/bid_sheet.dart';
import '../widgets/order_card.dart';

/// Лента заказов специалиста: фильтры категория/город/район, отклик.
class FeedPage extends StatelessWidget {
  const FeedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.feedTitle),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 12), child: DemoBadge()),
        ],
      ),
      body: BlocBuilder<AuthCubit, AuthState>(
        bloc: getIt<AuthCubit>(),
        builder: (context, auth) {
          if (!auth.isAuthenticated) {
            return const LoginRequiredView(returnTo: '/home/main');
          }
          return BlocProvider(
            create: (_) =>
                FeedCubit(getIt<OrdersRepository>(), getIt<CatalogRepository>())..load(),
            child: const _FeedView(),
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
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                children: [
                  DropdownButtonFormField<String?>(
                    key: const Key('feed_category_filter'),
                    initialValue: state.categoryId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.filterCategory),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l10n.filterAll)),
                      for (final category in flatCategories.where((c) => c.parentId != null))
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(category.nameFor(locale), overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (value) => cubit.applyFilters(
                      categoryId: value,
                      cityId: state.cityId,
                      districtId: state.districtId,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          key: const Key('feed_city_filter'),
                          initialValue: state.cityId,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: l10n.filterCity),
                          items: [
                            DropdownMenuItem(value: null, child: Text(l10n.filterAll)),
                            for (final city in state.cities)
                              DropdownMenuItem(
                                value: city.id,
                                child: Text(city.nameFor(locale), overflow: TextOverflow.ellipsis),
                              ),
                          ],
                          onChanged: (value) => cubit.applyFilters(
                            categoryId: state.categoryId,
                            cityId: value,
                          ),
                        ),
                      ),
                      if (state.districts.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String?>(
                            key: const Key('feed_district_filter'),
                            initialValue: state.districtId,
                            isExpanded: true,
                            decoration: InputDecoration(labelText: l10n.filterDistrict),
                            items: [
                              DropdownMenuItem(value: null, child: Text(l10n.filterAll)),
                              for (final district in state.districts)
                                DropdownMenuItem(
                                  value: district.id,
                                  child: Text(district.nameFor(locale),
                                      overflow: TextOverflow.ellipsis),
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
              child: Builder(
                builder: (context) {
                  if (state.loading) return const LoadingView();
                  if (state.error != null) {
                    return ErrorView(failure: state.error!, onRetry: cubit.load);
                  }
                  if (state.orders.isEmpty) {
                    return EmptyView(
                      message: l10n.noFeedOrders,
                      icon: Icons.assignment_outlined,
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: cubit.load,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: state.orders.length + (state.hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == state.orders.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: OutlinedButton(
                              onPressed: state.loadingMore ? null : cubit.loadMore,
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
                        return OrderCardWidget(
                          order: order,
                          onTap: () => context.push('/order/${order.id}'),
                          trailing: SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              key: Key('respond_order_${order.id}'),
                              onPressed: () async {
                                await BidSheet.show(context, order);
                                if (context.mounted) cubit.load();
                              },
                              child: Text(l10n.bidAction),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}