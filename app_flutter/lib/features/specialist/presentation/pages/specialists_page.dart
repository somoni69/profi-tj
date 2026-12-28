import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../domain/specialist_repository.dart';
import '../cubit/specialist_list_cubit.dart';
import '../widgets/specialist_card.dart';

/// Список мастеров категории с фильтром по городу. Guest-доступ.
class SpecialistsPage extends StatelessWidget {
  const SpecialistsPage({super.key, required this.categoryId});

  final String categoryId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SpecialistListCubit(
        getIt<SpecialistRepository>(),
        getIt<CatalogRepository>(),
        categoryId: categoryId,
      )..load(),
      child: const _SpecialistsView(),
    );
  }
}

class _SpecialistsView extends StatelessWidget {
  const _SpecialistsView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(title: Text(l10n.specialistsTitle)),
      body: BlocListener<SpecialistListCubit, SpecialistListState>(
        // Ошибка догрузки не выбрасывает уже загруженный список: снекбар.
        listenWhen: (previous, current) =>
            current.loadMoreError != null &&
            current.loadMoreError != previous.loadMoreError,
        listener: (context, state) {
          final failure = state.loadMoreError;
          if (failure != null) {
            showAppSnackBar(context, failure.localized(l10n));
          }
        },
        child: BlocBuilder<SpecialistListCubit, SpecialistListState>(
          builder: (context, state) {
            // Смена состояния (спиннер → данные) — плавным перекрёстным затуханием.
            return AppStateSwitcher(child: _content(context, state));
          },
        ),
      ),
    );
  }

  /// Содержимое экрана: фильтры + список мастеров с каскадным появлением.
  Widget _content(BuildContext context, SpecialistListState state) {
    // Города есть — фильтр уже на экране, меняется только список под ним.
    if (state.loading && state.cities.isEmpty) {
      return const LoadingView(key: ValueKey('specialists-loading'));
    }
    if (state.error != null && state.cities.isEmpty) {
      return ErrorView(
        key: const ValueKey('specialists-error'),
        failure: state.error!,
        onRetry: () => context.read<SpecialistListCubit>().load(),
      );
    }
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final cubit = context.read<SpecialistListCubit>();
    final isEmpty = state.specialists.isEmpty;
    return Column(
      // Стабильный ключ: строка фильтров не должна дублироваться во время
      // перехода «список ↔ пусто» — переключается только содержимое списка.
      key: const ValueKey('specialists-content'),
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            // Подпись поля стоит на его верхней кромке: с меньшим отступом она
            // упиралась в шапку.
            16 + LiquidGlassInsets.top(context),
            16,
            0,
          ),
          child: GlassPickerField<String?>(
            key: const Key('city_filter'),
            label: l10n.filterCity,
            value: state.cityId,
            options: [
              GlassOption(value: null, label: l10n.filterAll),
              for (final city in state.cities)
                GlassOption(value: city.id, label: city.nameFor(locale)),
            ],
            onChanged: (value) => cubit.applyFilters(cityId: value),
          ),
        ),
        Expanded(
          // Отступ под шапку уже взяла строка фильтра: без removePadding
          // список добавлял его второй раз, и под фильтром зияла пустота.
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            // Переход «пусто ↔ список» — с затуханием. Фильтры живут выше и
            // в переключении не участвуют, поэтому в дереве всегда ровно одна
            // строка фильтров.
            child: AppStateSwitcher(
              child: state.loading && isEmpty
                  ? const LoadingView(key: ValueKey('specialists-list-loading'))
                  : state.error != null && isEmpty
                  ? ErrorView(
                      key: const ValueKey('specialists-list-error'),
                      failure: state.error!,
                      onRetry: cubit.load,
                    )
                  : isEmpty
                  ? EmptyView(
                      key: const ValueKey('specialists-empty-view'),
                      message: state.cityId == null
                          ? l10n.noSpecialists
                          : l10n.noSpecialistsInCity,
                      icon: Icons.person_search,
                      // Мастеров нет — заказ всё равно можно опубликовать.
                      action: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                      FilledButton.icon(
                        key: const Key('specialists_empty_create_order'),
                        onPressed: () => context.push(
                          '/order/create?categoryId=${cubit.categoryId ?? ''}',
                        ),
                        icon: const Icon(Icons.add),
                        label: Text(l10n.createOrder),
                      ),
                          if (state.cityId != null)
                            TextButton(
                              key: const Key('specialists_all_cities'),
                              onPressed: () => cubit.applyFilters(),
                              child: Text(l10n.showAllCities),
                            ),
                        ],
                      ),
                    )
                  : Builder(
                      key: const ValueKey('specialists-list'),
                      builder: (context) => RevealList(
                        padding: LiquidGlassInsets.content(context),
                        itemCount:
                            state.specialists.length + (state.hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == state.specialists.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: OutlinedButton(
                                onPressed: state.loadingMore
                                    ? null
                                    : () => context
                                          .read<SpecialistListCubit>()
                                          .loadMore(),
                                child: state.loadingMore
                                    ? const SizedBox(
                                        height: 18,
                                        width: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(l10n.loadMore),
                              ),
                            );
                          }
                          return SpecialistCardWidget(
                            specialist: state.specialists[index],
                          );
                        },
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
