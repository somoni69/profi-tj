import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../domain/specialist_repository.dart';
import '../cubit/specialist_list_cubit.dart';
import '../widgets/specialist_card.dart';

/// Список мастеров категории с фильтрами город/район. Guest-доступ.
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
    final locale = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.specialistsTitle),
        actions: const [Padding(padding: EdgeInsets.only(right: 12), child: DemoBadge())],
      ),
      body: BlocBuilder<SpecialistListCubit, SpecialistListState>(
        builder: (context, state) {
          if (state.loading && state.specialists.isEmpty) return const LoadingView();
          if (state.error != null) {
            return ErrorView(
              failure: state.error!,
              onRetry: () => context.read<SpecialistListCubit>().load(),
            );
          }
          final cubit = context.read<SpecialistListCubit>();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        key: const Key('city_filter'),
                        initialValue: state.cityId,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.filterCity),
                        items: [
                          DropdownMenuItem(value: null, child: Text(l10n.filterAll)),
                          for (final city in state.cities)
                            DropdownMenuItem(value: city.id, child: Text(city.nameFor(locale))),
                        ],
                        onChanged: (value) => cubit.applyFilters(cityId: value),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        key: const Key('district_filter'),
                        initialValue: state.districts.any((d) => d.id == state.districtId)
                            ? state.districtId
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.filterDistrict),
                        items: [
                          DropdownMenuItem(value: null, child: Text(l10n.filterAll)),
                          for (final district in state.districts)
                            DropdownMenuItem(
                                value: district.id, child: Text(district.nameFor(locale))),
                        ],
                        onChanged: state.districts.isEmpty
                            ? null
                            : (value) => cubit.applyFilters(
                                  cityId: state.cityId,
                                  districtId: value,
                                ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: state.specialists.isEmpty
                    ? EmptyView(message: l10n.noSpecialists, icon: Icons.person_search)
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: state.specialists.length + (state.hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == state.specialists.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: OutlinedButton(
                                onPressed: state.loadingMore
                                    ? null
                                    : () => context.read<SpecialistListCubit>().loadMore(),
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
                          return SpecialistCardWidget(
                            specialist: state.specialists[index],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}