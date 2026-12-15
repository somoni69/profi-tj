import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/image_picker_service.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../../catalog/domain/entities.dart';
import '../../domain/specialist_repository.dart';
import '../cubit/profile_edit_cubit.dart';

/// Редактирование анкеты мастера.
class ProfileEditPage extends StatelessWidget {
  const ProfileEditPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProfileEditCubit(
        getIt<SpecialistRepository>(),
        getIt<CatalogRepository>(),
      )..load(),
      child: const _ProfileEditView(),
    );
  }
}

class _ProfileEditView extends StatelessWidget {
  const _ProfileEditView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<ProfileEditCubit, ProfileEditState>(
      listener: (context, state) {
        if (state.saved) {
          context.read<ProfileEditCubit>().acknowledgeSaved();
          showAppSnackBar(context, l10n.profileSaved);
        } else if (state.error != null) {
          showAppSnackBar(context, state.error!.localized(l10n));
        }
      },
      builder: (context, state) {
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(title: Text(l10n.specialistProfileTitle)),
          body: Builder(
            builder: (context) {
              // Смена состояния (спиннер → форма / ошибка) — плавным затуханием.
              return AppStateSwitcher(
                child: state.loading
                    ? const LoadingView(key: ValueKey('profile-edit-loading'))
                    : state.profile == null
                    ? ErrorView(
                        key: const ValueKey('profile-edit-error'),
                        failure: state.error ?? const UnknownFailure(),
                        onRetry: () => context.read<ProfileEditCubit>().load(),
                      )
                    : _ProfileForm(
                        key: const ValueKey('profile-edit-form'),
                        state: state,
                      ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({super.key, required this.state});

  final ProfileEditState state;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  late final TextEditingController _bioController;
  late final TextEditingController _experienceController;
  late final TextEditingController _radiusController;
  late String? _cityId;
  late bool _isAvailable;
  double? _baseLat;
  double? _baseLng;

  @override
  void initState() {
    super.initState();
    final profile = widget.state.profile!;
    _bioController = TextEditingController(text: profile.card.bio);
    _experienceController = TextEditingController(
      text: '${profile.card.experienceYears}',
    );
    _radiusController = TextEditingController(
      text: '${profile.serviceRadiusKm}',
    );
    _cityId = profile.card.cityId;
    _isAvailable = profile.card.isAvailable;
    _baseLat = profile.baseLatitude;
    _baseLng = profile.baseLongitude;
    // Без точки выезда мастер не попадает в гео-подбор. Пока своей точки нет,
    // берём центр выбранного города — его можно сменить кнопкой.
    if (_baseLat == null || _baseLng == null) {
      final city = _cityById(_cityId);
      _baseLat ??= city?.centerLat;
      _baseLng ??= city?.centerLng;
    }
  }

  City? _cityById(String? id) =>
      widget.state.cities.where((city) => city.id == id).firstOrNull;

  void _applyCityCenter() {
    final l10n = context.l10n;
    final city = _cityById(_cityId);
    if (city == null) {
      showAppSnackBar(context, l10n.baseLocationNoCity);
      return;
    }
    if (city.centerLat == null || city.centerLng == null) {
      showAppSnackBar(context, l10n.baseLocationNoCenter);
      return;
    }
    setState(() {
      _baseLat = city.centerLat;
      _baseLng = city.centerLng;
    });
  }

  @override
  void dispose() {
    _bioController.dispose();
    _experienceController.dispose();
    _radiusController.dispose();
    super.dispose();
  }

  Future<void> _addServiceDialog() async {
    final locale = Localizations.localeOf(context).languageCode;
    final cubit = context.read<ProfileEditCubit>();
    final leaves = flattenCategories(widget.state.categories)
        .where((c) => c.parentId != null)
        .toList();
    if (leaves.isEmpty) return;
    // Контроллер живёт в диалоге и освобождается в его dispose — после
    // анимации закрытия, когда TextField уже размонтирован.
    final result = await showGlassDialog<_NewService>(
      context: context,
      builder: (_) => _AddServiceDialog(leaves: leaves, locale: locale),
    );
    if (result == null) return;
    await cubit.addService(
      categoryId: result.categoryId,
      priceFrom: result.price,
      priceUnit: result.unit,
    );
  }

  Future<void> _addPortfolioPhoto() async {
    final path = await getIt<ImagePickerService>().pick(ImageSource.gallery);
    if (path != null && mounted) {
      await context.read<ProfileEditCubit>().addPortfolio([path]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final state = widget.state;
    final profile = state.profile!;
    final cubit = context.read<ProfileEditCubit>();
    final flat = flattenCategories(state.categories);
    return ListView(
      padding: LiquidGlassInsets.content(context),
      children: [
        const DemoNoticeBar(),
        TextField(
          key: const Key('profile_bio_field'),
          controller: _bioController,
          maxLines: 4,
          maxLength: 1000,
          decoration: InputDecoration(
            labelText: l10n.bioLabel,
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('profile_experience_field'),
          controller: _experienceController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.experienceLabel),
        ),
        const SizedBox(height: 12),
        GlassPickerField<String?>(
          key: const Key('profile_city_dropdown'),
          label: l10n.cityLabel,
          value: _cityId,
          options: [
            for (final city in state.cities)
              GlassOption(value: city.id, label: city.nameFor(locale)),
          ],
          onChanged: (value) => setState(() {
            _cityId = value;
            final city = _cityById(value);
            if (city?.centerLat != null && city?.centerLng != null) {
              _baseLat = city!.centerLat;
              _baseLng = city.centerLng;
            }
          }),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.baseLocationLabel,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(
          _baseLat == null || _baseLng == null
              ? l10n.baseLocationUnset
              : '${_baseLat!.toStringAsFixed(5)}, ${_baseLng!.toStringAsFixed(5)}',
          key: const Key('profile_base_location'),
        ),
        Text(
          l10n.baseLocationHint,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('profile_city_center_button'),
            onPressed: _applyCityCenter,
            child: Text(l10n.baseLocationCityCenter),
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          key: const Key('profile_radius_field'),
          controller: _radiusController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.radiusLabel),
        ),
        SwitchListTile(
          key: const Key('profile_availability_switch'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.availabilityLabel),
          subtitle: Text(_isAvailable ? l10n.availableNow : l10n.notAvailable),
          value: _isAvailable,
          onChanged: (value) => setState(() => _isAvailable = value),
        ),
        const SizedBox(height: 8),
        FilledButton(
          key: const Key('profile_save_button'),
          onPressed: state.saving
              ? null
              : () => cubit.save(
                  bio: _bioController.text.trim(),
                  experienceYears: int.tryParse(_experienceController.text),
                  cityId: _cityId,
                  serviceRadiusKm: int.tryParse(_radiusController.text),
                  isAvailable: _isAvailable,
                  baseLatitude: _baseLat,
                  baseLongitude: _baseLng,
                ),
          child: AppStateSwitcher(
            child: state.saving
                ? const SizedBox(
                    key: ValueKey('busy'),
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.save, key: const ValueKey('idle')),
          ),
        ),
        SectionTitle(
          l10n.myServices,
          trailing: IconButton(
            key: const Key('add_service_button'),
            tooltip: l10n.addService,
            icon: const Icon(Icons.add),
            onPressed: _addServiceDialog,
          ),
        ),
        for (final service in profile.card.services)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              flat
                      .where((c) => c.id == service.categoryId)
                      .firstOrNull
                      ?.nameFor(locale) ??
                  service.categoryId,
            ),
            subtitle: Text(
              '${l10n.priceFrom(formatMoney(service.priceFrom))}'
              ' • ${priceUnitLabel(l10n, service.priceUnit)}',
            ),
            trailing: IconButton(
              key: Key('remove_service_${service.id}'),
              tooltip: l10n.deleteService,
              icon: const Icon(Icons.delete_outline),
              onPressed: service.id == null
                  ? null
                  : () => cubit.removeService(service.id!),
            ),
          ),
        SectionTitle(
          l10n.myPortfolio,
          trailing: IconButton(
            key: const Key('add_portfolio_button'),
            tooltip: l10n.addPhoto,
            icon: const Icon(Icons.add_a_photo_outlined),
            onPressed: _addPortfolioPhoto,
          ),
        ),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (final photo in profile.portfolio)
              Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AppNetworkImage(url: photo.url, logicalWidth: 110),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton(
                      key: Key('remove_portfolio_${photo.id}'),
                      tooltip: l10n.deletePhoto,
                      iconSize: 18,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.cancel),
                      onPressed: () => cubit.removePortfolio(photo.id),
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _NewService {
  const _NewService({
    required this.categoryId,
    required this.price,
    required this.unit,
  });

  final String categoryId;
  final double price;
  final String unit;
}

/// Диалог сам владеет полем цены: dispose после анимации закрытия,
/// а пустая цена диалог не закрывает.
class _AddServiceDialog extends StatefulWidget {
  const _AddServiceDialog({required this.leaves, required this.locale});

  final List<Category> leaves;
  final String locale;

  @override
  State<_AddServiceDialog> createState() => _AddServiceDialogState();
}

class _AddServiceDialogState extends State<_AddServiceDialog> {
  late String _categoryId = widget.leaves.first.id;
  String _unit = 'project';
  final _priceController = TextEditingController();
  bool _invalidPrice = false;

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  void _submit() {
    final price = parseMoney(_priceController.text);
    if (price == null) {
      setState(() => _invalidPrice = true);
      return;
    }
    Navigator.of(context)
        .pop(_NewService(categoryId: _categoryId, price: price, unit: _unit));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final surface = Theme.of(context).colorScheme.surfaceContainerLowest;
    return AlertDialog(
      insetPadding: EdgeInsets.zero,
      title: Text(l10n.addService),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            key: const Key('service_category_dropdown'),
            initialValue: _categoryId,
            isExpanded: true,
            dropdownColor: surface,
            borderRadius: BorderRadius.circular(16),
            menuMaxHeight: 320,
            decoration: InputDecoration(labelText: l10n.serviceCategory),
            items: [
              for (final category in widget.leaves)
                DropdownMenuItem(
                  value: category.id,
                  child: Text(
                    category.nameFor(widget.locale),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _categoryId = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('service_price_field'),
            controller: _priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.servicePriceFrom,
              errorText: _invalidPrice ? l10n.errorValidation : null,
            ),
            onChanged: (_) {
              if (_invalidPrice) setState(() => _invalidPrice = false);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const Key('service_unit_dropdown'),
            initialValue: _unit,
            dropdownColor: surface,
            borderRadius: BorderRadius.circular(16),
            menuMaxHeight: 320,
            decoration: InputDecoration(labelText: l10n.servicePriceFrom),
            items: [
              for (final unit in const ['project', 'hour', 'm2', 'item'])
                DropdownMenuItem(
                  value: unit,
                  child: Text(priceUnitLabel(l10n, unit)),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _unit = value);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('service_add_confirm'),
          onPressed: _submit,
          child: Text(l10n.add),
        ),
      ],
    );
  }
}
