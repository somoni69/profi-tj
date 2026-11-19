import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/image_picker_service.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../../catalog/domain/entities.dart';
import '../../../catalog/presentation/cubit/catalog_cubit.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';
import '../cubit/order_draft_cubit.dart';

/// Создание заказа: 3 шага, локальный черновик, guest может заполнить всё.
class CreateOrderPage extends StatelessWidget {
  const CreateOrderPage({super.key, this.initialCategoryId});

  final String? initialCategoryId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) {
            final cubit = OrderDraftCubit(
              getIt<OrdersRepository>(),
              getIt<AuthCubit>(),
              getIt<SharedPreferences>(),
            )..restore();
            if (initialCategoryId != null) cubit.setCategory(initialCategoryId!);
            return cubit;
          },
        ),
        BlocProvider(
          create: (_) => CatalogCubit(getIt<CatalogRepository>())..load(),
        ),
      ],
      child: const _CreateOrderView(),
    );
  }
}

class _CreateOrderView extends StatefulWidget {
  const _CreateOrderView();

  @override
  State<_CreateOrderView> createState() => _CreateOrderViewState();
}

class _CreateOrderViewState extends State<_CreateOrderView> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _addressController;
  late final TextEditingController _budgetController;

  @override
  void initState() {
    super.initState();
    final draft = context.read<OrderDraftCubit>().state;
    _titleController = TextEditingController(text: draft.title);
    _descriptionController = TextEditingController(text: draft.description);
    _addressController = TextEditingController(text: draft.address);
    _budgetController = TextEditingController(text: draft.budgetInput);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final cubit = context.read<OrderDraftCubit>();
    if (cubit.state.photos.length >= OrderDraftCubit.maxPhotos) return;
    final path = await getIt<ImagePickerService>().pick(ImageSource.gallery);
    if (path != null) cubit.addPhoto(path);
  }

  Future<void> _pickDate() async {
    final cubit = context.read<OrderDraftCubit>();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: cubit.state.desiredDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) cubit.updatePlace(desiredDate: picked);
  }

  void _next() {
    final cubit = context.read<OrderDraftCubit>();
    final state = cubit.state;
    if (state.step == 0 && state.categoryId == null) {
      showAppSnackBar(context, context.l10n.fillRequiredFields);
      return;
    }
    if (state.step == 1 &&
        (state.title.trim().isEmpty || state.description.trim().isEmpty)) {
      showAppSnackBar(context, context.l10n.fillRequiredFields);
      return;
    }
    cubit.setStep(state.step + 1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stepTitles = [l10n.stepCategory, l10n.stepDetails, l10n.stepPlaceTime];
    return BlocConsumer<OrderDraftCubit, OrderDraftState>(
      listener: (context, state) {
        if (state.authRequired) {
          context.read<OrderDraftCubit>().clearAuthRequired();
          showAppSnackBar(context, l10n.publishRequiresAuth);
          context.push('/auth?returnTo=${Uri.encodeComponent('/order/create')}');
        } else if (state.publishedOrder != null) {
          showAppSnackBar(context, l10n.orderPublished);
          context.go('/order/${state.publishedOrder!.id}');
        } else if (state.validationError) {
          showAppSnackBar(context, l10n.fillRequiredFields);
        } else if (state.error != null) {
          showAppSnackBar(context, state.error!.localized(l10n));
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.newOrderTitle),
            leading: state.step == 0
                ? null
                : IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () =>
                        context.read<OrderDraftCubit>().setStep(state.step - 1),
                  ),
          ),
          body: Column(
            children: [
              const DemoNoticeBar(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    for (var i = 0; i < 3; i++) ...[
                      Expanded(
                        child: Column(
                          children: [
                            Icon(
                              i <= state.step
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: i <= state.step
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).disabledColor,
                              size: 20,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              stepTitles[i],
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: BlocBuilder<CatalogCubit, CatalogState>(
                  builder: (context, catalog) {
                    if (catalog.loading) return const LoadingView();
                    if (catalog.error != null) {
                      return ErrorView(
                        failure: catalog.error!,
                        onRetry: () => context.read<CatalogCubit>().load(),
                      );
                    }
                    return switch (state.step) {
                      0 => _CategoryStep(categories: catalog.categories, state: state),
                      1 => _DetailsStep(
                          state: state,
                          titleController: _titleController,
                          descriptionController: _descriptionController,
                          onAddPhoto: _addPhoto,
                        ),
                      _ => _PlaceStep(
                          state: state,
                          cities: catalog.cities,
                          addressController: _addressController,
                          budgetController: _budgetController,
                          onPickDate: _pickDate,
                        ),
                    };
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: Key(state.step == 2 ? 'publish_order_button' : 'next_step_button'),
                      onPressed: state.publishing
                          ? null
                          : (state.step == 2
                              ? () => context.read<OrderDraftCubit>().publish()
                              : _next),
                      child: state.publishing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(state.step == 2 ? l10n.publishOrder : l10n.next),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryStep extends StatelessWidget {
  const _CategoryStep({required this.categories, required this.state});

  final List<Category> categories;
  final OrderDraftState state;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        for (final category in categories)
          ExpansionTile(
            key: Key('draft_category_${category.id}'),
            title: Text(category.nameFor(locale)),
            initiallyExpanded: category.children
                .any((c) => c.id == state.categoryId),
            children: [
              for (final sub in category.children)
                ListTile(
                  key: Key('draft_subcategory_${sub.id}'),
                  onTap: () => context.read<OrderDraftCubit>().setCategory(sub.id),
                  title: Text(sub.nameFor(locale)),
                  subtitle: Text(
                    context.l10n.amountTjs(formatMoney(sub.leadPrice)),
                  ),
                  trailing: Icon(
                    state.categoryId == sub.id
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: state.categoryId == sub.id
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).disabledColor,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _DetailsStep extends StatelessWidget {
  const _DetailsStep({
    required this.state,
    required this.titleController,
    required this.descriptionController,
    required this.onAddPhoto,
  });

  final OrderDraftState state;
  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final VoidCallback onAddPhoto;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<OrderDraftCubit>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          key: const Key('order_title_field'),
          controller: titleController,
          maxLength: 100,
          decoration: InputDecoration(
            labelText: l10n.orderTitleLabel,
            hintText: l10n.orderTitleHint,
          ),
          onChanged: (value) => cubit.updateDetails(title: value),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('order_description_field'),
          controller: descriptionController,
          maxLines: 5,
          maxLength: 2000,
          decoration: InputDecoration(
            labelText: l10n.orderDescriptionLabel,
            hintText: l10n.orderDescriptionHint,
            alignLabelWithHint: true,
          ),
          onChanged: (value) => cubit.updateDetails(description: value),
        ),
        const SizedBox(height: 8),
        SectionTitle(l10n.addPhotos),
        Text(l10n.photosLimit, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final path in state.photos)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(path),
                      width: 88,
                      height: 88,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 88,
                        height: 88,
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.image_outlined),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton(
                      iconSize: 18,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.cancel),
                      onPressed: () => cubit.removePhoto(path),
                    ),
                  ),
                ],
              ),
            if (state.photos.length < OrderDraftCubit.maxPhotos)
              OutlinedButton.icon(
                key: const Key('add_photo_button'),
                onPressed: onAddPhoto,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(l10n.addPhotos),
              ),
          ],
        ),
        if (state.photos.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(l10n.photoCompressed, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _PlaceStep extends StatelessWidget {
  const _PlaceStep({
    required this.state,
    required this.cities,
    required this.addressController,
    required this.budgetController,
    required this.onPickDate,
  });

  final OrderDraftState state;
  final List<City> cities;
  final TextEditingController addressController;
  final TextEditingController budgetController;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final cubit = context.read<OrderDraftCubit>();
    final city = cities.where((c) => c.id == state.cityId).firstOrNull;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String?>(
          key: const Key('draft_city_dropdown'),
          initialValue: state.cityId,
          decoration: InputDecoration(labelText: l10n.cityLabel),
          items: [
            for (final c in cities)
              DropdownMenuItem(value: c.id, child: Text(c.nameFor(locale))),
          ],
          onChanged: (value) => cubit.updatePlace(cityId: value),
        ),
        const SizedBox(height: 12),
        if (city != null && city.districts.isNotEmpty)
          DropdownButtonFormField<String?>(
            key: const Key('draft_district_dropdown'),
            initialValue: state.districtId,
            decoration: InputDecoration(labelText: l10n.filterDistrict),
            items: [
              for (final d in city.districts)
                DropdownMenuItem(value: d.id, child: Text(d.nameFor(locale))),
            ],
            onChanged: (value) => cubit.updatePlace(districtId: value),
          ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('order_address_field'),
          controller: addressController,
          decoration: InputDecoration(
            labelText: l10n.addressLabel,
            hintText: l10n.addressHint,
          ),
          onChanged: (value) => cubit.updatePlace(address: value),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onPickDate,
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(
            state.desiredDate == null
                ? l10n.pickDate
                : '${l10n.desiredDateLabel}: ${formatDate(state.desiredDate!, locale)}',
          ),
        ),
        const SizedBox(height: 12),
        SectionTitle(l10n.urgencyLabel),
        SegmentedButton<Urgency>(
          key: const Key('urgency_selector'),
          segments: [
            for (final urgency in Urgency.values)
              ButtonSegment(value: urgency, label: Text(urgencyLabel(l10n, urgency))),
          ],
          selected: {state.urgency},
          onSelectionChanged: (selection) =>
              cubit.updatePlace(urgency: selection.first),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('order_budget_field'),
          controller: budgetController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.budgetLabel,
            hintText: l10n.budgetHint,
          ),
          onChanged: (value) => cubit.updatePlace(budgetInput: value),
        ),
      ],
    );
  }
}