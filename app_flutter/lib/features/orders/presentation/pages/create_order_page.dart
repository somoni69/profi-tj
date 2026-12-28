import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/navigation.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/image_picker_service.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/lost_photos.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../../catalog/domain/entities.dart';
import '../../../catalog/presentation/cubit/catalog_cubit.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';
import '../cubit/order_draft_cubit.dart';
import '../../../../core/widgets/photo_viewer.dart';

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
            final category = initialCategoryId;
            if (category != null && category.isNotEmpty) {
              // Черновик мог остановиться дальше на другой категории: новую
              // показываем на первом шаге, а не подменяем молча.
              if (cubit.state.categoryId != category) cubit.setStep(0);
              cubit.setCategory(category);
            }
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

  /// Поля формы: к полю с ошибкой экран прокручивает и ставит фокус.
  final Map<OrderDraftField, GlobalKey> _fieldKeys = {
    for (final field in OrderDraftField.values) field: GlobalKey(),
  };
  final Map<OrderDraftField, FocusNode> _focusNodes = {
    for (final field in [
      OrderDraftField.title,
      OrderDraftField.description,
      OrderDraftField.address,
      OrderDraftField.budget,
    ])
      field: FocusNode(),
  };

  /// Область шага со своими снекбарами: общий снекбар ложился поверх кнопки
  /// внизу, и повторное нажатие попадало в него, а не в кнопку.
  final _stepAreaKey = GlobalKey<ScaffoldState>();

  bool _pickingPhoto = false;
  int _shownAttempt = 0;
  StreamSubscription<AuthState>? _loginSubscription;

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
    _loginSubscription?.cancel();
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final cubit = context.read<OrderDraftCubit>();
    // Снимок ещё сжимается: второй вызов галереи упал бы с already_active.
    if (_pickingPhoto) return;
    if (cubit.state.photos.length >= OrderDraftCubit.maxPhotos) return;
    setState(() => _pickingPhoto = true);
    try {
      final path = await getIt<LostPhotos>().track(
        PhotoTarget.order,
        () => getIt<ImagePickerService>().pick(ImageSource.gallery),
        owner: getIt<AuthCubit>().state.user?.id,
      );
      if (path != null && !cubit.isClosed) cubit.addPhoto(path);
    } on Exception catch (error) {
      // Нет доступа к галерее или снимок не прочитался — раньше молчали.
      if (mounted) {
        _showStepMessage(
          error is Failure
              ? error.localized(context.l10n)
              : context.l10n.errorPhotoPick,
        );
      }
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _pickDate() async {
    final cubit = context.read<OrderDraftCubit>();
    final now = DateTime.now();
    final saved = cubit.state.desiredDate;
    final picked = await GlassDatePicker.show(
      context: context,
      // Дата из старого черновика могла уже пройти.
      initialDate: saved == null || saved.isBefore(now) ? now : saved,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) cubit.updatePlace(desiredDate: picked);
  }

  /// Переход на шаг мастера.
  ///
  /// Фокус снимаем сразу: иначе клавиатура остаётся висеть поверх уже
  /// сменившегося шага, пока уходит предыдущий.
  void _setStep(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<OrderDraftCubit>().setStep(step);
  }

  /// Услуги, на которые сервер примет заказ. Корневая ниша (пришли из поиска) —
  /// ещё не услуга.
  Set<String>? get _serviceIds {
    final categories = context.read<CatalogCubit>().state.categories;
    if (categories.isEmpty) return null;
    return {
      for (final category in flattenCategories(categories))
        if (category.children.isEmpty) category.id,
    };
  }

  Set<String>? get _cityIds {
    final cities = context.read<CatalogCubit>().state.cities;
    return cities.isEmpty ? null : {for (final city in cities) city.id};
  }

  void _next() {
    if (context.read<OrderDraftCubit>().nextStep(serviceIds: _serviceIds)) {
      // Подсказка прошлого шага не должна висеть над следующим.
      _stepMessenger?.removeCurrentSnackBar();
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  Future<void> _publish() async {
    FocusManager.instance.primaryFocus?.unfocus();
    _stepMessenger?.removeCurrentSnackBar();
    final cubit = context.read<OrderDraftCubit>();
    final notice = LateNotice.of(context);
    final published = context.l10n.orderPublished;
    await cubit.publish(serviceIds: _serviceIds, cityIds: _cityIds);
    // Ушли с экрана, не дождавшись: форма цела в черновике, но об этом и о
    // судьбе заказа надо сказать.
    if (mounted) return;
    switch (cubit.lastPublish) {
      case (order: _, failure: final failure?):
        notice.failed((l10n) => l10n.publishOrder, failure);
      case (order: _?, failure: _):
        notice.done(published);
      case _:
    }
  }

  ScaffoldMessengerState? get _stepMessenger {
    final area = _stepAreaKey.currentContext;
    return area == null ? null : ScaffoldMessenger.of(area);
  }

  void _showStepMessage(String message) =>
      showAppSnackBar(_stepAreaKey.currentContext ?? context, message);

  /// Показать, что не заполнено: текст ошибки уже стоит у поля, здесь экран
  /// подводит к нему. Срабатывает на каждое нажатие кнопки.
  void _revealFieldError(OrderDraftState state) {
    final field = OrderDraftField.values.firstWhere(
      state.fieldErrors.containsKey,
    );
    HapticFeedback.mediumImpact();
    final focus = _focusNodes[field];
    _stepMessenger?.removeCurrentSnackBar();
    if (focus == null) {
      _showStepMessage(_fieldErrorText(context.l10n, state, field)!);
    }
    // Шаг мог только что смениться — ждём, пока поле появится в дереве.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      focus?.requestFocus();
      final target = _fieldKeys[field]!.currentContext;
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.1,
        duration: AppMotion.duration(context, AppMotion.standard),
        curve: AppMotion.enter,
      );
    });
  }

  void _requestLogin() {
    context.read<OrderDraftCubit>().clearAuthRequired();
    showAppSnackBar(context, context.l10n.publishRequiresAuth);
    // Future от push не годится: после входа роутер пересобирает стек, и он
    // не завершается. Ждём саму сессию.
    _loginSubscription ??= getIt<AuthCubit>().stream
        .where((auth) => auth.isAuthenticated)
        .take(1)
        .listen((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).removeCurrentSnackBar();
          // Заказ ещё не опубликован — говорим об этом на вернувшемся черновике.
          _showStepMessage(context.l10n.publishAfterLogin);
        });
    context.push('/auth?returnTo=${Uri.encodeComponent('/order/create')}');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stepTitles = [
      l10n.stepCategory,
      l10n.stepDetails,
      l10n.stepPlaceTime,
    ];
    return BlocConsumer<OrderDraftCubit, OrderDraftState>(
      listener: (context, state) {
        if (state.authRequired) {
          _requestLogin();
        } else if (state.publishedOrder != null) {
          showAppSnackBar(context, l10n.orderPublished, success: true);
          leaveTo(GoRouter.of(context), '/order/${state.publishedOrder!.id}');
        } else if (state.validationAttempt != _shownAttempt) {
          _shownAttempt = state.validationAttempt;
          _revealFieldError(state);
        } else if (state.error != null) {
          _showStepMessage(state.error!.localized(l10n));
        }
      },
      // Набранное показывает само поле: буква не должна перестраивать форму.
      buildWhen: (previous, current) =>
          previous.copyWith(
            title: current.title,
            description: current.description,
            address: current.address,
            budgetInput: current.budgetInput,
          ) !=
          current,
      builder: (context, state) {
        final catalog = context.watch<CatalogCubit>().state;
        final catalogReady = !catalog.loading && catalog.error == null;
        // Каталог не загрузился — шагов на экране нет, листать назад нечего.
        final canLeave = state.step == 0 || catalog.error != null;
        return PopScope(
          // Системное «назад» ведёт на предыдущий шаг. Значение известно до
          // жеста: иначе predictive back показал бы уход с экрана.
          canPop: canLeave,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _setStep(state.step - 1);
          },
          child: Scaffold(
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(
            title: Text(l10n.newOrderTitle),
            leading: canLeave
                ? null
                : IconButton(
                    tooltip: l10n.back,
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => _setStep(state.step - 1),
                  ),
          ),
          // Builder: высоту шапки в padding добавляет Scaffold, и снаружи его
          // отступ был только на статус-бар — шаги уходили под шапку.
          body: LayoutBuilder(
            builder: (context, box) {
              // Телефон на боку с открытой клавиатурой: места хватает только
              // полю. Шаги и кнопка вернутся вместе с местом; замена на пустые
              // виджеты сохраняет форму на её месте в дереве.
              final cramped = box.maxHeight < 240;
              return Column(
              children: [
                SizedBox(height: LiquidGlassInsets.top(context)),
                if (cramped) const SizedBox.shrink() else Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  // Для TalkBack — одна фраза «Шаг 2 из 3: Описание» вместо
                  // трёх слов без объяснения; о новом шаге говорит сам.
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    label: l10n.stepProgress(
                      state.step + 1,
                      3,
                      stepTitles[state.step],
                    ),
                    excludeSemantics: true,
                    child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < 3; i++) ...[
                        Expanded(
                          child: Column(
                            children: [
                              _stepIcon(context, i, state.step),
                              const SizedBox(height: 4),
                              WholeWordsText(
                                stepTitles[i],
                                textAlign: TextAlign.center,
                                // Пройденный шаг отмечен так же, как текущий:
                                // где человек сейчас, говорит подпись.
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: i == state.step
                                          ? null
                                          : Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  ),
                ),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    // Низ экрана занимает панель с кнопкой.
                    removeBottom: true,
                    child: ScaffoldMessenger(
                      child: Scaffold(
                        key: _stepAreaKey,
                        backgroundColor: Colors.transparent,
                        // Клавиатуру уже учёл внешний Scaffold.
                        resizeToAvoidBottomInset: false,
                        // Пока заказ уходит, правки не попали бы в него.
                        body: AbsorbPointer(
                          absorbing: state.publishing,
                          // Смена состояния каталога (спиннер → данные) —
                          // плавным перекрёстным затуханием, а не скачком.
                          child: AppStateSwitcher(
                            child: _catalogBody(context, catalog, state),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (cramped) const SizedBox.shrink() else LiquidGlassSurface(
                  sigma: LiquidGlassTokens.sigma(
                    context,
                    LiquidGlassTokens.blurMd,
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  showShadow: false,
                  // Панель доходит до края экрана, отступ под жесты — внутри:
                  // иначе она висела над пустой полосой с прямыми углами снизу.
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    16 + LiquidGlassInsets.bottom(context),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: Key(
                        state.step == 2
                            ? 'publish_order_button'
                            : 'next_step_button',
                      ),
                      onPressed: state.publishing || !catalogReady
                          ? null
                          : (state.step == 2 ? _publish : _next),
                      // Публикация меняет содержимое кнопки — перекрёстным
                      // затуханием, а не мгновенным скачком «текст → спиннер».
                      child: AppStateSwitcher(
                        child: state.publishing
                            ? const BusyIndicator(key: ValueKey('publishing'))
                            : Text(
                                state.step == 2
                                    ? l10n.publishOrder
                                    : l10n.next,
                                key: const ValueKey('idle'),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            );
            },
          ),
          ),
        );
      },
    );
  }

  /// Область шага: загрузка каталога, ошибка или сам шаг мастера.
  ///
  /// Ключи разные — иначе [AppStateSwitcher] не заметит смену состояния.
  Widget _catalogBody(
    BuildContext context,
    CatalogState catalog,
    OrderDraftState state,
  ) {
    if (catalog.loading) {
      return const LoadingView(key: ValueKey('catalog-loading'));
    }
    if (catalog.error != null) {
      return ErrorView(
        key: const ValueKey('catalog-error'),
        failure: catalog.error!,
        onRetry: () => context.read<CatalogCubit>().load(),
      );
    }
    return _StepTransition(
      key: const ValueKey('catalog-content'),
      step: state.step,
      builder: (context, step) => _buildStep(context, step, catalog, state),
    );
  }

  /// Содержимое шага мастера.
  Widget _buildStep(
    BuildContext context,
    int step,
    CatalogState catalog,
    OrderDraftState state,
  ) {
    return switch (step) {
      0 => _CategoryStep(categories: catalog.categories, state: state),
      1 => _DetailsStep(
        state: state,
        titleController: _titleController,
        descriptionController: _descriptionController,
        onAddPhoto: _addPhoto,
        pickingPhoto: _pickingPhoto,
        fieldKeys: _fieldKeys,
        focusNodes: _focusNodes,
      ),
      _ => _PlaceStep(
        state: state,
        cities: catalog.cities,
        addressController: _addressController,
        budgetController: _budgetController,
        onPickDate: _pickDate,
        fieldKeys: _fieldKeys,
        focusNodes: _focusNodes,
      ),
    };
  }

  /// Иконка шага: смена «не сделан ↔ сделан» перекрёстным затуханием.
  ///
  /// Размер зафиксирован, иначе анимация дёргает высоту строки индикатора.
  Widget _stepIcon(BuildContext context, int index, int currentStep) {
    final done = index <= currentStep;
    final icon = Icon(
      done ? Icons.check_circle : Icons.radio_button_unchecked,
      key: ValueKey('step_icon_${index}_${done ? 'done' : 'todo'}'),
      color: done
          ? Theme.of(context).colorScheme.primary
          : Theme.of(context).colorScheme.onSurfaceVariant,
      size: 20,
    );

    // Система просит не двигать — иконка меняется сразу.
    if (AppMotion.disabled(context)) return icon;

    return SizedBox(
      width: 20,
      height: 20,
      child: AnimatedSwitcher(
        duration: AppMotion.fast,
        switchInCurve: AppMotion.enter,
        switchOutCurve: AppMotion.exit,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.85, end: 1).animate(animation),
            child: child,
          ),
        ),
        child: icon,
      ),
    );
  }
}

/// Переход между шагами мастера.
///
/// Направление зависит от хода пользователя: вперёд — новый шаг приходит
/// справа, назад — слева. Так видно, в какую сторону движется мастер.
/// Анимируются только прозрачность и сдвиг: пересчёта layout не происходит.
class _StepTransition extends StatefulWidget {
  const _StepTransition({required this.step, required this.builder, super.key});

  /// Текущий шаг мастера.
  final int step;

  /// Содержимое шага по его номеру.
  final Widget Function(BuildContext context, int step) builder;

  @override
  State<_StepTransition> createState() => _StepTransitionState();
}

class _StepTransitionState extends State<_StepTransition>
    with SingleTickerProviderStateMixin {
  /// Стандартное движение motion-системы (220 мс) — смена состояния.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
  );

  /// Шаг, который уходит с экрана.
  int _fromStep = 0;

  /// 1 — движение вперёд, -1 — назад.
  int _direction = 1;

  /// Зафиксировано ли системное «уменьшение движения».
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    _fromStep = widget.step;
    // Перехода ещё не было — текущий шаг показан целиком.
    _controller.value = 1.0;
  }

  @override
  void didUpdateWidget(covariant _StepTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step == widget.step) return;
    _fromStep = oldWidget.step;
    _direction = widget.step > oldWidget.step ? 1 : -1;
    _controller.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = AppMotion.disabled(context);
    if (reduced == _reducedMotion) return;
    _reducedMotion = reduced;
    if (reduced) {
      _controller.stop();
    } else {
      // Настройку вернули — показываем шаг целиком, без остатка перехода.
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Система просит не двигать — шаг появляется сразу.
    if (_reducedMotion) return widget.builder(context, widget.step);

    // Шаги собираем один раз, до анимации: иначе вся форма перестраивалась бы
    // на каждом кадре. Кадр меняет только прозрачность и сдвиг.
    final current = widget.builder(context, widget.step);
    // Предыдущий шаг держим в дереве только пока идёт переход.
    final leavingStep = _controller.isCompleted || _fromStep == widget.step
        ? null
        : widget.builder(context, _fromStep);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final entering = AppMotion.enter.transform(t);
        final leaving = AppMotion.exit.transform(t);
        final shift = AppMotion.blockOffsetPx;

        final previous = t < 1.0 ? leavingStep : null;

        return Stack(
          children: [
            if (previous != null)
              // Уходящий шаг не принимает нажатий и прокрутки.
              IgnorePointer(
                key: ValueKey('order_step_$_fromStep'),
                child: _slide(
                  opacity: 1 - leaving,
                  dx: -shift * leaving * _direction,
                  child: previous,
                ),
              ),
            _slide(
              key: ValueKey('order_step_${widget.step}'),
              opacity: entering,
              dx: shift * (1 - entering) * _direction,
              child: current,
            ),
          ],
        );
      },
    );
  }

  /// Прозрачность + сдвиг: только композитёрные свойства, без пересчёта layout.
  Widget _slide({
    Key? key,
    required double opacity,
    required double dx,
    required Widget child,
  }) => Transform.translate(
    key: key,
    offset: Offset(dx, 0),
    // Сдвиг снаружи: форма едет готовым слоем, а не рисуется каждый кадр.
    child: Opacity(opacity: opacity, child: child),
  );
}

/// Текст ошибки поля: слова сервера, а если их нет — что нужно исправить.
String? _fieldErrorText(
  AppL10n l10n,
  OrderDraftState state,
  OrderDraftField field,
) {
  if (!state.fieldErrors.containsKey(field)) return null;
  return state.fieldErrors[field] ??
      switch (field) {
        OrderDraftField.category => l10n.orderCategoryRequired,
        OrderDraftField.title => l10n.orderTitleRequired,
        OrderDraftField.description => l10n.orderDescriptionRequired,
        OrderDraftField.photos => l10n.photosUnavailable,
        OrderDraftField.city => l10n.orderCityRequired,
        OrderDraftField.date => l10n.orderDatePast,
        OrderDraftField.budget => l10n.orderBudgetInvalid,
        OrderDraftField.district ||
        OrderDraftField.address => l10n.errorValidation,
      };
}

/// Ошибка под полем, у которого нет своего `errorText` (выбор, дата, фото).
class _FieldError extends StatelessWidget {
  const _FieldError({required this.field, required this.state});

  final OrderDraftField field;
  final OrderDraftState state;

  @override
  Widget build(BuildContext context) {
    final text = _fieldErrorText(context.l10n, state, field);
    if (text == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    // Вслух о ней уже говорит снекбар: второй раз не объявляем.
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Text(
        text,
        key: Key('field_error_${field.name}'),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Над списком, а не в нём: видно при любой прокрутке.
        _FieldError(field: OrderDraftField.category, state: state),
        Expanded(child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        for (final category in categories)
          // Карточка, как в каталоге: на голом фоне услуги не отличались от
          // ниш, а текст стоял правее полей следующих шагов.
          Card(
            semanticContainer: false,
            child: ExpansionTile(
            key: Key('draft_category_${category.id}'),
            shape: const Border(),
            tilePadding: const EdgeInsets.symmetric(horizontal: 16),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            internalAddSemanticForOnTap: true,
            title: WholeWordsText(
              category.nameFor(locale),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            initiallyExpanded:
                category.id == state.categoryId ||
                category.children.any((c) => c.id == state.categoryId),
            children: [
              for (final sub in category.children)
                ListTile(
                  key: Key('draft_subcategory_${sub.id}'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  onTap: () =>
                      context.read<OrderDraftCubit>().setCategory(sub.id),
                  // Выбор для TalkBack; цвета строки прежние.
                  selected: state.categoryId == sub.id,
                  selectedColor: Theme.of(context).colorScheme.onSurface,
                  title: WholeWordsText(sub.nameFor(locale)),
                  trailing: Icon(
                    state.categoryId == sub.id
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: state.categoryId == sub.id
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          ),
      ],
        )),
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
    required this.pickingPhoto,
    required this.fieldKeys,
    required this.focusNodes,
  });

  final OrderDraftState state;
  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final VoidCallback onAddPhoto;
  final bool pickingPhoto;
  final Map<OrderDraftField, GlobalKey> fieldKeys;
  final Map<OrderDraftField, FocusNode> focusNodes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<OrderDraftCubit>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          key: const Key('order_title_field'),
          focusNode: focusNodes[OrderDraftField.title],
          controller: titleController,
          maxLength: 100,
          decoration: InputDecoration(
            labelText: context.largeText ? null : l10n.orderTitleLabel,
            label: fittedLabel(context, l10n.orderTitleLabel),
            hintText: l10n.orderTitleHint,
            hintMaxLines: 2,
            errorText: _fieldErrorText(l10n, state, OrderDraftField.title),
            errorMaxLines: 3,
            // Счётчик рядом с ошибкой рвал её слова.
            counterText: context.largeText ? '' : null,
          ),
          onChanged: (value) => cubit.updateDetails(title: value),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('order_description_field'),
          focusNode: focusNodes[OrderDraftField.description],
          controller: descriptionController,
          maxLines: 5,
          maxLength: 2000,
          decoration: InputDecoration(
            labelText: context.largeText ? null : l10n.orderDescriptionLabel,
            label: fittedLabel(context, l10n.orderDescriptionLabel),
            hintText: l10n.orderDescriptionHint,
            alignLabelWithHint: true,
            errorText: _fieldErrorText(
              l10n,
              state,
              OrderDraftField.description,
            ),
            errorMaxLines: 3,
            counterText: context.largeText ? '' : null,
          ),
          onChanged: (value) => cubit.updateDetails(description: value),
        ),
        const SizedBox(height: 8),
        SectionTitle(l10n.addPhotos, key: fieldKeys[OrderDraftField.photos]),
        Text(l10n.photosLimit, style: Theme.of(context).textTheme.bodySmall),
        _FieldError(field: OrderDraftField.photos, state: state),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (index, path) in state.photos.indexed)
              Stack(
                children: [
                  PhotoThumbnail(
                    key: Key('draft_photo_$index'),
                    sources: state.photos,
                    index: index,
                    child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image(
                      // Сторона под кадр 4:3: короткой хватает на всё место, а
                      // пропорции целы. Ширина и высота по отдельности снимок
                      // сплющивали.
                      image: ResizeImage(
                        FileImage(File(path)),
                        width: _decodePixels(context, 118),
                        height: _decodePixels(context, 118),
                        policy: ResizeImagePolicy.fit,
                      ),
                      width: 88,
                      height: 88,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 88,
                        height: 88,
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        child: const Icon(Icons.image_outlined),
                      ),
                    ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: PhotoRemoveButton(
                      tooltip: l10n.deletePhoto,
                      onPressed: () => cubit.removePhoto(path),
                    ),
                  ),
                ],
              ),
            if (state.photos.length < OrderDraftCubit.maxPhotos)
              OutlinedButton.icon(
                key: const Key('add_photo_button'),
                onPressed: pickingPhoto ? null : onAddPhoto,
                icon: pickingPhoto
                    ? const BusyIndicator(size: 18)
                    : const Icon(Icons.add_a_photo_outlined),
                label: Text(l10n.addPhoto),
              ),
          ],
        ),
        if (state.photos.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            l10n.photoCompressed,
            style: Theme.of(context).textTheme.bodySmall,
          ),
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
    required this.fieldKeys,
    required this.focusNodes,
  });

  final OrderDraftState state;
  final List<City> cities;
  final TextEditingController addressController;
  final TextEditingController budgetController;
  final VoidCallback onPickDate;
  final Map<OrderDraftField, GlobalKey> fieldKeys;
  final Map<OrderDraftField, FocusNode> focusNodes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final cubit = context.read<OrderDraftCubit>();
    final city = cities.where((c) => c.id == state.cityId).firstOrNull;
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KeyedSubtree(
          key: fieldKeys[OrderDraftField.city],
          child: GlassPickerField<String?>(
          key: const Key('draft_city_dropdown'),
          label: l10n.cityLabel,
          value: state.cityId,
          options: [
            for (final c in cities)
              GlassOption(value: c.id, label: c.nameFor(locale)),
          ],
          onChanged: (value) => cubit.updatePlace(cityId: value),
          ),
        ),
        _FieldError(field: OrderDraftField.city, state: state),
        // Отступ — вместе с полем: без района он удваивался.
        if (city != null && city.districts.isNotEmpty) ...[
          const SizedBox(height: 16),
          GlassPickerField<String?>(
            key: const Key('draft_district_dropdown'),
            label: l10n.filterDistrict,
            value: state.districtId,
            options: [
              for (final d in city.districts)
                GlassOption(value: d.id, label: d.nameFor(locale)),
            ],
            onChanged: (value) => cubit.updatePlace(districtId: value),
          ),
        ],
        KeyedSubtree(
          key: fieldKeys[OrderDraftField.district],
          child: _FieldError(field: OrderDraftField.district, state: state),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('order_address_field'),
          focusNode: focusNodes[OrderDraftField.address],
          controller: addressController,
          maxLength: 255,
          decoration: InputDecoration(
            labelText: context.largeText ? null : l10n.addressLabel,
            label: fittedLabel(context, l10n.addressLabel),
            hintText: l10n.addressHint,
            hintMaxLines: 2,
            // Адрес уходит в ленту всем мастерам: человек должен знать это до
            // того, как напишет номер квартиры.
            helperText: l10n.addressNotice,
            helperMaxLines: 5,
            // Предел сервера; счётчик под полем не нужен.
            counterText: '',
            errorText: _fieldErrorText(l10n, state, OrderDraftField.address),
            errorMaxLines: 3,
          ),
          onChanged: (value) => cubit.updatePlace(address: value),
        ),
        const SizedBox(height: 16),
        Row(
          key: fieldKeys[OrderDraftField.date],
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('order_date_button'),
                onPressed: onPickDate,
                // Среди полей формы — такое же поле, а не красная пилюля.
                style: OutlinedButton.styleFrom(
                  alignment: AlignmentDirectional.centerStart,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  backgroundColor: scheme.surfaceContainerLowest,
                  foregroundColor: scheme.onSurface,
                  side: BorderSide(
                    color: AppTheme.fieldBorder(scheme.brightness),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: Theme.of(context).textTheme.bodyLarge,
                ),
                icon: const Icon(Icons.calendar_today_outlined, size: 20),
                label: Text(
                  state.desiredDate == null
                      ? l10n.pickDate
                      : '${l10n.desiredDateLabel}: ${formatDate(state.desiredDate!, locale)}',
                  textAlign: TextAlign.start,
                ),
              ),
            ),
            if (state.desiredDate != null)
              IconButton(
                key: const Key('order_date_clear'),
                tooltip: l10n.clearDate,
                icon: const Icon(Icons.close),
                onPressed: () => cubit.updatePlace(clearDesiredDate: true),
              ),
          ],
        ),
        _FieldError(field: OrderDraftField.date, state: state),
        const SizedBox(height: 8),
        SectionTitle(l10n.urgencyLabel),
        LiquidGlassSegmentedControl<Urgency>(
          key: const Key('urgency_selector'),
          segments: [
            for (final urgency in Urgency.values)
              LiquidGlassSegment(
                value: urgency,
                title: urgencyLabel(l10n, urgency),
              ),
          ],
          selected: state.urgency,
          onChanged: (urgency) => cubit.updatePlace(urgency: urgency),
        ),
        const SizedBox(height: 24),
        TextField(
          key: const Key('order_budget_field'),
          focusNode: focusNodes[OrderDraftField.budget],
          controller: budgetController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: context.largeText ? null : l10n.budgetLabel,
            label: fittedLabel(context, l10n.budgetLabel),
            hintText: l10n.budgetHint,
            errorText: _fieldErrorText(l10n, state, OrderDraftField.budget),
            errorMaxLines: 3,
          ),
          onChanged: (value) => cubit.updatePlace(budgetInput: value),
        ),
      ],
    );
  }
}

int _decodePixels(BuildContext context, int logical) {
  final ratio = MediaQuery.devicePixelRatioOf(context);
  return (logical * ratio).round().clamp(1, 2048);
}
