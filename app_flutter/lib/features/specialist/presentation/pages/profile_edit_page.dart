import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/router/session_gate.dart';
import '../../../../core/utils/image_picker_service.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/lost_photos.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../../catalog/domain/entities.dart';
import '../../domain/entities.dart';
import '../../domain/specialist_repository.dart';
import '../cubit/profile_edit_cubit.dart';
import '../pick_photo.dart';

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
          showAppSnackBar(context, l10n.profileSaved, success: true);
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

  /// Значения формы, которые уже на сервере.
  late _FormValues _savedValues;

  static const _maxExperience = 60;
  static const _maxRadius = 200;
  static const _maxPhotos = 10;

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
    _savedValues = _values;
    _restoreAfterKill();
  }

  /// Приложение закрыли, пока мастер выбирал фото: возвращаем набранное в
  /// анкету и загружаем снимок, который он выбрал.
  void _restoreAfterKill() {
    final lost = getIt<LostPhotos>().take({PhotoTarget.portfolio});
    if (lost == null) return;
    final typed = lost.data;
    if (typed case {
      'bio': final String bio,
      'experience': final String experience,
      'radius': final String radius,
      'available': final bool available,
    }) {
      _bioController.text = bio;
      _experienceController.text = experience;
      _radiusController.text = radius;
      _isAvailable = available;
      _cityId = typed['city'] as String? ?? _cityId;
      _baseLat = (typed['lat'] as num?)?.toDouble() ?? _baseLat;
      _baseLng = (typed['lng'] as num?)?.toDouble() ?? _baseLng;
    }
    final path = lost.path;
    if (path == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfileEditCubit>().addPortfolioFrom(() async => path);
    });
  }

  _FormValues get _values => (
    bio: _bioController.text.trim(),
    experience: _experienceController.text,
    radius: _radiusController.text,
    cityId: _cityId,
    isAvailable: _isAvailable,
    baseLat: _baseLat,
    baseLng: _baseLng,
  );

  /// Число из поля или null, если оно вне границ сервера. Раньше такое поле
  /// молча не сохранялось, а экран говорил «Анкета сохранена».
  static int? _inRange(String text, int min, int max) {
    final value = int.tryParse(text.trim());
    return value == null || value < min || value > max ? null : value;
  }

  Future<void> _save() async {
    final experience = _inRange(_experienceController.text, 0, _maxExperience);
    final radius = _inRange(_radiusController.text, 1, _maxRadius);
    if (experience == null || radius == null) {
      // Поле с ошибкой может быть выше экрана.
      showAppSnackBar(context, context.l10n.errorValidation);
      return;
    }
    final sent = _values;
    final saved = await context.read<ProfileEditCubit>().save(
      bio: _bioController.text.trim(),
      experienceYears: experience,
      cityId: _cityId,
      serviceRadiusKm: radius,
      isAvailable: _isAvailable,
      baseLatitude: _baseLat,
      baseLongitude: _baseLng,
    );
    // Набранное, пока летел запрос, остаётся несохранённым.
    if (saved && mounted) setState(() => _savedValues = sent);
  }

  Future<void> _confirmLeave() async {
    final l10n = context.l10n;
    final leave = await _confirm(
      title: l10n.profileUnsavedTitle,
      message: l10n.profileUnsavedMessage,
      dismiss: l10n.profileUnsavedStay,
      action: l10n.profileUnsavedLeave,
    );
    if (leave && mounted) Navigator.of(context).pop();
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
    String? dismiss,
  }) async {
    final confirmed = await showGlassDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        insetPadding: EdgeInsets.zero,
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            key: const Key('profile_dialog_dismiss'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dismiss ?? dialogContext.l10n.cancel),
          ),
          FilledButton(
            key: const Key('profile_dialog_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
    return confirmed ?? false;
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
    // Вторую услугу в той же категории сервер не примет: не предлагаем.
    final added = {
      for (final service in widget.state.profile!.card.services)
        service.categoryId,
    };
    final leaves = flattenCategories(widget.state.categories)
        .where((c) => c.parentId != null && !added.contains(c.id))
        .toList();
    if (leaves.isEmpty) {
      showAppSnackBar(context, context.l10n.allServicesAdded);
      return;
    }
    // Контроллер живёт в диалоге и освобождается в его dispose — после
    // анимации закрытия, когда TextField уже размонтирован.
    await showGlassDialog<void>(
      context: context,
      builder: (_) => _AddServiceDialog(
        leaves: leaves,
        locale: locale,
        onSubmit: (service) => cubit.addService(
          categoryId: service.categoryId,
          priceFrom: service.price,
          priceUnit: service.unit,
        ),
      ),
    );
  }

  Future<void> _addPortfolioPhoto() async {
    if (widget.state.profile!.portfolio.length >= _maxPhotos) {
      showAppSnackBar(context, context.l10n.portfolioLimit);
      return;
    }
    await context.read<ProfileEditCubit>().addPortfolioFrom(
      () => getIt<LostPhotos>().track(
        PhotoTarget.portfolio,
        () => pickPhotoOrExplain(context, ImageSource.gallery),
        owner: getIt<AuthCubit>().state.user?.id,
        data: {
          'bio': _bioController.text,
          'experience': _experienceController.text,
          'radius': _radiusController.text,
          'available': _isAvailable,
          'city': ?_cityId,
          'lat': ?_baseLat,
          'lng': ?_baseLng,
        },
      ),
    );
  }

  Future<void> _removeService(ServiceItem service, String name) async {
    final l10n = context.l10n;
    final cubit = context.read<ProfileEditCubit>();
    final confirmed = await _confirm(
      title: l10n.deleteService,
      message: l10n.deleteServiceConfirm(name),
      action: l10n.delete,
    );
    if (confirmed) await cubit.removeService(service.id!);
  }

  Future<void> _removePhoto(PortfolioPhoto photo) async {
    final l10n = context.l10n;
    final cubit = context.read<ProfileEditCubit>();
    final confirmed = await _confirm(
      title: l10n.deletePhoto,
      message: l10n.deletePhotoConfirm,
      action: l10n.delete,
    );
    if (confirmed) await cubit.removePortfolio(photo.id);
  }

  String _serviceName(ServiceItem service, String locale) =>
      flattenCategories(widget.state.categories)
          .where((c) => c.id == service.categoryId)
          .firstOrNull
          ?.nameFor(locale) ??
      context.l10n.serviceCategoryOff;

  /// Почему клиенты ещё не видят мастера и что делать.
  Widget? _approvalNotice(SpecialistProfile profile) {
    final l10n = context.l10n;
    final reason = profile.declineReason?.trim() ?? '';
    final (title, lines) = switch (profile.approval) {
      ApprovalStatus.pending => (
        l10n.approvalPendingTitle,
        [l10n.approvalPendingHint],
      ),
      ApprovalStatus.declined => (
        l10n.approvalDeclinedTitle,
        [
          if (reason.isNotEmpty) l10n.rejectionReason(reason),
          l10n.approvalDeclinedHint,
        ],
      ),
      _ => (null, const <String>[]),
    };
    if (title == null) return null;
    final theme = Theme.of(context);
    return Container(
      key: const Key('profile_approval_notice'),
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          for (final line in lines) ...[const SizedBox(height: 4), Text(line)],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final state = widget.state;
    final profile = state.profile!;
    final busyPhoto = state.uploadingPhoto;
    final hintStyle = Theme.of(context).textTheme.bodySmall;
    final city = _cityById(_cityId);
    final atCityCenter =
        city?.centerLat != null &&
        city!.centerLat == _baseLat &&
        city.centerLng == _baseLng;
    final content = ListView(
      padding: LiquidGlassInsets.content(context),
      children: [
        ?_approvalNotice(profile),
        TextField(
          key: const Key('profile_bio_field'),
          controller: _bioController,
          maxLines: 4,
          maxLength: 1000,
          decoration: InputDecoration(
            labelText: l10n.bioLabel,
            alignLabelWithHint: true,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('profile_experience_field'),
          controller: _experienceController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: context.largeText ? null : l10n.experienceLabel,
            label: fittedLabel(context, l10n.experienceLabel),
            errorText:
                _inRange(_experienceController.text, 0, _maxExperience) == null
                ? l10n.numberRange(0, _maxExperience)
                : null,
            errorMaxLines: 3,
          ),
          onChanged: (_) => setState(() {}),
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
              // Координаты человеку ничего не говорят.
              : atCityCenter
              ? l10n.baseLocationAtCity(city.nameFor(locale))
              : l10n.baseLocationSet,
          key: const Key('profile_base_location'),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.baseLocationHint,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        if (!atCityCenter)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('profile_city_center_button'),
            // Подпись вровень с текстом над ней.
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: _applyCityCenter,
            child: Text(l10n.baseLocationCityCenter),
          ),
        ),
        // Без кнопки подпись поля ложилась на строку над ним.
        SizedBox(height: atCityCenter ? 16 : 4),
        TextField(
          key: const Key('profile_radius_field'),
          controller: _radiusController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: context.largeText ? null : l10n.radiusLabel,
            label: fittedLabel(context, l10n.radiusLabel),
            errorText: _inRange(_radiusController.text, 1, _maxRadius) == null
                ? l10n.numberRange(1, _maxRadius)
                : null,
            errorMaxLines: 3,
          ),
          onChanged: (_) => setState(() {}),
        ),
        SwitchListTile(
          key: const Key('profile_availability_switch'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.availabilityLabel),
          subtitle: Text(l10n.availabilityHint),
          value: _isAvailable,
          onChanged: (value) => setState(() => _isAvailable = value),
        ),
        const SizedBox(height: 8),
        FilledButton(
          key: const Key('profile_save_button'),
          onPressed: state.saving ? null : _save,
          child: AppStateSwitcher(
            child: state.saving
                ? const BusyIndicator(key: ValueKey('busy'))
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
        if (profile.card.services.isEmpty)
          Text(
            l10n.noServicesHint,
            key: const Key('no_services_hint'),
            style: hintStyle,
          ),
        for (final service in profile.card.services)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: WholeWordsText(_serviceName(service, locale)),
            subtitle: Text(
              '${l10n.priceFrom(formatSomoni(service.priceFrom))}'
              ' • ${priceUnitLabel(l10n, service.priceUnit)}',
            ),
            trailing: IconButton(
              key: Key('remove_service_${service.id}'),
              tooltip: '${l10n.deleteService}: ${_serviceName(service, locale)}',
              icon: const Icon(Icons.delete_outline),
              onPressed:
                  service.id == null || state.removingIds.contains(service.id)
                  ? null
                  : () =>
                        _removeService(service, _serviceName(service, locale)),
            ),
          ),
        SectionTitle(
          l10n.myPortfolio,
          trailing: IconButton(
            key: const Key('add_portfolio_button'),
            tooltip: l10n.addPhoto,
            icon: const Icon(Icons.add_a_photo_outlined),
            onPressed: busyPhoto ? null : _addPortfolioPhoto,
          ),
        ),
        if (profile.portfolio.isEmpty && !busyPhoto)
          Text(l10n.noPortfolioHint, style: hintStyle),
        if (busyPhoto) ...[
          const LinearProgressIndicator(key: Key('portfolio_uploading')),
          const SizedBox(height: 8),
        ],
        GridView.count(
          // Иначе сетка берёт отступ шапки и оставляет дыру под заголовком.
          padding: EdgeInsets.zero,
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (final (index, photo) in profile.portfolio.indexed)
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
                    child: PhotoRemoveButton(
                      key: Key('remove_portfolio_${photo.id}'),
                      tooltip: '${l10n.deletePhoto} ${index + 1}',
                      onPressed: state.removingIds.contains(photo.id)
                          ? null
                          : () => _removePhoto(photo),
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 24 + LiquidGlassInsets.notice),
      ],
    );
    return PopScope(
      canPop: _values == _savedValues,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: content,
    );
  }
}

/// Поля формы для сравнения «изменено ли что-то с последнего сохранения».
typedef _FormValues = ({
  String bio,
  String experience,
  String radius,
  String? cityId,
  bool isAvailable,
  double? baseLat,
  double? baseLng,
});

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
/// а пустая цена и отказ сервера диалог не закрывают — введённое остаётся.
class _AddServiceDialog extends StatefulWidget {
  const _AddServiceDialog({
    required this.leaves,
    required this.locale,
    required this.onSubmit,
  });

  final List<Category> leaves;
  final String locale;

  /// Отправить услугу; null — принята.
  final Future<Failure?> Function(_NewService service) onSubmit;

  @override
  State<_AddServiceDialog> createState() => _AddServiceDialogState();
}

class _AddServiceDialogState extends State<_AddServiceDialog> {
  late String _categoryId = widget.leaves.first.id;
  String _unit = 'project';
  final _priceController = TextEditingController();
  bool _invalidPrice = false;
  bool _busy = false;
  Failure? _failure;

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final price = parseMoney(_priceController.text);
    if (price == null || price <= 0) {
      setState(() {
        _invalidPrice = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _failure = null;
    });
    final failure = await widget.onSubmit(
      _NewService(categoryId: _categoryId, price: price, unit: _unit),
    );
    if (!mounted) return;
    if (failure == null) {
      // Диалог могли закрыть, пока запрос летел: чужой экран не снимаем.
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        Navigator.of(context).pop();
      }
      return;
    }
    setState(() {
      _busy = false;
      _failure = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final surface = Theme.of(context).colorScheme.surfaceContainerLowest;
    // Штатный стиль списка полужирный: рядом с полем цены он выглядел чужим.
    final valueStyle = Theme.of(context).textTheme.bodyLarge;
    return AlertDialog(
      insetPadding: EdgeInsets.zero,
      // С клавиатурой на 360 dp поля не помещаются.
      scrollable: true,
      title: WholeWordsText(l10n.addService),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            key: const Key('service_category_dropdown'),
            initialValue: _categoryId,
            style: valueStyle,
            isExpanded: true,
            // Плотная строка — 24 px: крупный шрифт в ней срезало.
            isDense: !context.largeText,
            itemHeight: context.largeText ? null : kMinInteractiveDimension,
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
              labelText: context.largeText ? null : l10n.servicePriceFrom,
            label: fittedLabel(context, l10n.servicePriceFrom),
              errorText: _invalidPrice ? l10n.servicePriceInvalid : null,
              errorMaxLines: 4,
            ),
            onChanged: (_) {
              if (_invalidPrice) setState(() => _invalidPrice = false);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const Key('service_unit_dropdown'),
            isExpanded: true,
            isDense: !context.largeText,
            itemHeight: context.largeText ? null : kMinInteractiveDimension,
            initialValue: _unit,
            style: valueStyle,
            dropdownColor: surface,
            borderRadius: BorderRadius.circular(16),
            menuMaxHeight: 320,
            decoration: InputDecoration(labelText: l10n.servicePriceUnit),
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
          if (_failure != null) ...[
            const SizedBox(height: 12),
            ModalFailure(
              failure: _failure!,
              textKey: const Key('service_error_text'),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('service_add_confirm'),
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const BusyIndicator()
              : Text(l10n.add),
        ),
      ],
    );
  }
}
