import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../domain/catalog_repository.dart';
import '../../domain/entities.dart';
import '../cubit/catalog_cubit.dart';

/// Категории/поиск: дерево услуг, поиск по услугам. Доступно без входа.
class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => CatalogCubit(getIt<CatalogRepository>())..load(),
      child: const _CategoriesView(),
    );
  }
}

class _CategoriesView extends StatefulWidget {
  const _CategoriesView();

  @override
  State<_CategoriesView> createState() => _CategoriesViewState();
}

class _CategoriesViewState extends State<_CategoriesView> {
  /// Свой контроллер: поле стоит в ленивом списке, и при прокрутке каталога
  /// его текст терялся бы, а отбор по нему оставался.
  final _searchController = TextEditingController();

  /// Один и тот же виджет на все состояния: буква в поиске меняет результаты,
  /// а поле и карточка заказа не перестраиваются.
  late final Widget _searchField = _SearchField(controller: _searchController);

  /// Строки результатов этого списка услуг и языка. Услуга, которая осталась в
  /// выдаче после новой буквы, не собирается заново.
  final Map<String, Widget> _resultTiles = {};
  Object? _resultTilesFor;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Image.asset(
          Theme.of(context).brightness == Brightness.dark
              ? 'assets/brand/profi_tj_logo_dark.png'
              : 'assets/brand/profi_tj_logo_light.png',
          height: 28,
          semanticLabel: 'Profi TJ',
        ),
        actions: const [NotificationsBell()],
      ),
      body: BlocBuilder<CatalogCubit, CatalogState>(
        builder: (context, state) {
          // Смена состояния (спиннер → данные) — плавным перекрёстным затуханием.
          return AppStateSwitcher(child: _content(context, state));
        },
      ),
    );
  }

  /// Содержимое каталога: список с каскадным появлением.
  Widget _content(BuildContext context, CatalogState state) {
    if (state.loading) {
      return const LoadingView(key: ValueKey('catalog-loading'), shape: SkeletonShape.catalog);
    }
    if (state.error != null) {
      return ErrorView(
        key: const ValueKey('catalog-error'),
        failure: state.error!,
        onRetry: () => context.read<CatalogCubit>().load(),
      );
    }
    final locale = Localizations.localeOf(context).languageCode;
    final children = <Widget>[
      _searchField,
      const SizedBox(height: 12),
      if (state.query.trim().isNotEmpty)
        // Первый переход к результатам поиска — мягкое появление. Дальше
        // запрос меняет содержимое на месте: каждый ввод не переигрывает анимацию.
        FadeSlideIn(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: _searchResults(context, state, locale),
          ),
        )
      else
        ..._categoryTree(context, state, locale),
      const SizedBox(height: 12),
      const _CreateOrderCard(),
    ];

    return RevealList(
      key: const ValueKey('catalog-list'),
      padding: LiquidGlassInsets.content(context),
      itemCount: children.length,
      // RepaintBoundary на каждый элемент список добавляет сам.
      itemBuilder: (context, index) => children[index],
    );
  }

  List<Widget> _searchResults(
    BuildContext context,
    CatalogState state,
    String locale,
  ) {
    final parents = {
      for (final root in state.categories)
        for (final sub in root.children) sub.id: root.nameFor(locale),
    };
    final matches = state.searchMatches;
    if (matches.isEmpty) {
      return [
        EmptyView(
          message: context.l10n.searchNothingFound,
          icon: Icons.search_off,
        ),
      ];
    }
    final shownFor = (state.categories, locale);
    if (_resultTilesFor != shownFor) {
      _resultTilesFor = shownFor;
      _resultTiles.clear();
    }
    return [
      for (final category in matches)
        _resultTiles[category.id] ??= Card(
          key: ValueKey(category.id),
          semanticContainer: false,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: const Icon(Icons.build_outlined),
            title: WholeWordsText(category.nameFor(locale)),
            // Ниша, а не цена отклика: её платит мастер, клиент принимал
            // «от 5 с.» за стоимость работы.
            subtitle: switch (parents[category.id]) {
              final parent? => Text(parent),
              null => null,
            },
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/category/${category.id}/specialists'),
          ),
        ),
    ];
  }

  List<Widget> _categoryTree(
    BuildContext context,
    CatalogState state,
    String locale,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return [
      for (final category in state.categories)
        Card(
          // Иначе карточка забирала служебное «Свёрнуто» себе, и TalkBack
          // останавливался на нём перед каждой нишей.
          semanticContainer: false,
          child: ExpansionTile(
            key: Key('category_${category.id}'),
            shape: const Border(),
            // Штатный отступ справа — 24: стрелка ниши стояла левее стрелок
            // её услуг.
            tilePadding: const EdgeInsets.symmetric(horizontal: 16),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            internalAddSemanticForOnTap: true,
            // Крупный шрифт: место значка нужнее названию.
            leading: context.largeText
                ? null
                : Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _categoryIcon(category),
                color: scheme.onPrimaryContainer,
              ),
            ),
            title: WholeWordsText(
              category.nameFor(locale),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: category.children.isEmpty
                ? null
                : Text(
                    category.children.map((c) => c.nameFor(locale)).join(', '),
                    maxLines: context.largeText ? 3 : 1,
                    overflow: TextOverflow.ellipsis,
                  ),
            children: [
              for (final sub in category.children)
                ListTile(
                  contentPadding: EdgeInsets.only(
                    // 76 — под названием ниши: 16 + значок 44 + 16.
                    left: context.largeText ? 32 : 76,
                    right: 16,
                  ),
                  title: WholeWordsText(sub.nameFor(locale)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/category/${sub.id}/specialists'),
                ),
            ],
          ),
        ),
    ];
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<CatalogCubit>();
    return BlocSelector<CatalogCubit, CatalogState, bool>(
      selector: (state) => state.query.isEmpty,
      builder: (context, empty) => TextField(
        key: const Key('catalog_search_field'),
        controller: controller,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: l10n.searchHint,
          hintMaxLines: 2,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: empty
              ? null
              : IconButton(
                  key: const Key('catalog_search_clear'),
                  tooltip: l10n.searchClear,
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    controller.clear();
                    cubit.search('');
                  },
                ),
        ),
        onChanged: cubit.search,
      ),
    );
  }
}

class _CreateOrderCard extends StatelessWidget {
  const _CreateOrderCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.createOrderHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('create_order_button'),
              onPressed: () => context.push('/order/create'),
              icon: const Icon(Icons.add),
              label: Text(l10n.createOrder),
            ),
          ],
        ),
      ),
    );
  }
}

/// Значок ниши по названию: незнакомая ниша получает общий значок.
///
/// Берётся первое совпадение, поэтому порядок важен: «сантех» раньше «техник»
/// (сан-техник-а), а общий «ремонт» — последним, иначе он забирает и бытовую
/// технику, и «Мелкий бытовой ремонт».
IconData _categoryIcon(Category category) {
  final name = category.nameFor('ru').toLowerCase();
  const icons = <String, IconData>{
    'сантех': Icons.plumbing,
    'электр': Icons.electrical_services,
    'клининг': Icons.cleaning_services_outlined,
    'уборк': Icons.cleaning_services_outlined,
    'мелкий': Icons.handyman_outlined,
    'на час': Icons.handyman_outlined,
    'компьют': Icons.computer_outlined,
    'мебел': Icons.chair_outlined,
    'техник': Icons.kitchen_outlined,
    'перевоз': Icons.local_shipping_outlined,
    'груз': Icons.local_shipping_outlined,
    'красот': Icons.content_cut,
    'репетит': Icons.school_outlined,
    'авто': Icons.directions_car_outlined,
    'ремонт': Icons.format_paint_outlined,
  };
  for (final entry in icons.entries) {
    if (name.contains(entry.key)) return entry.value;
  }
  return Icons.home_repair_service_outlined;
}
