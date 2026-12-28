import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../../../core/utils/money.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../data/order_draft_prefs.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';

/// Поле черновика, у которого показывается ошибка, и шаг, где оно стоит.
enum OrderDraftField {
  category(0, ['category_id']),
  title(1, ['title']),
  description(1, ['description']),
  photos(1, ['photos']),
  city(2, ['city_id']),
  district(2, ['district_id']),
  address(2, ['address_text']),
  date(2, ['desired_date']),
  budget(2, ['budget_tjs']);

  const OrderDraftField(this.step, this.apiKeys);

  final int step;

  /// Ключи `errors` в ответе 422 на `POST /orders`.
  final List<String> apiKeys;
}

class OrderDraftState extends Equatable {
  const OrderDraftState({
    this.step = 0,
    this.categoryId,
    this.title = '',
    this.description = '',
    this.photos = const [],
    this.cityId,
    this.districtId,
    this.address = '',
    this.desiredDate,
    this.urgency = Urgency.flexible,
    this.budgetInput = '',
    this.publishing = false,
    this.authRequired = false,
    this.publishedOrder,
    this.error,
    this.fieldErrors = const {},
    this.validationAttempt = 0,
  });

  final int step;
  final String? categoryId;
  final String title;
  final String description;
  final List<String> photos;
  final String? cityId;
  final String? districtId;
  final String address;
  final DateTime? desiredDate;
  final Urgency urgency;
  final String budgetInput;
  final bool publishing;

  /// Guest дошёл до публикации → редирект на auth с возвратом.
  final bool authRequired;
  final Order? publishedOrder;
  final Failure? error;

  /// Поля с ошибкой. Значение — текст сервера, null — причину знает экран
  /// (поле не заполнено или заполнено неверно).
  final Map<OrderDraftField, String?> fieldErrors;

  /// Номер неудачной попытки уйти с шага или опубликовать. Растёт при каждом
  /// нажатии: без него повтор не менял бы состояние, и кнопка молчала бы.
  final int validationAttempt;

  bool get validationError => fieldErrors.isNotEmpty;

  bool get canPublish =>
      categoryId != null &&
      title.trim().isNotEmpty &&
      description.trim().isNotEmpty &&
      cityId != null;

  OrderDraftState copyWith({
    int? step,
    String? categoryId,
    String? title,
    String? description,
    List<String>? photos,
    String? cityId,
    String? districtId,
    String? address,
    DateTime? desiredDate,
    Urgency? urgency,
    String? budgetInput,
    bool? publishing,
    bool? authRequired,
    Order? publishedOrder,
    Failure? error,
    Map<OrderDraftField, String?>? fieldErrors,
    int? validationAttempt,
  }) => OrderDraftState(
    step: step ?? this.step,
    categoryId: categoryId ?? this.categoryId,
    title: title ?? this.title,
    description: description ?? this.description,
    photos: photos ?? this.photos,
    cityId: cityId ?? this.cityId,
    districtId: districtId ?? this.districtId,
    address: address ?? this.address,
    desiredDate: desiredDate ?? this.desiredDate,
    urgency: urgency ?? this.urgency,
    budgetInput: budgetInput ?? this.budgetInput,
    publishing: publishing ?? this.publishing,
    authRequired: authRequired ?? this.authRequired,
    publishedOrder: publishedOrder ?? this.publishedOrder,
    error: error,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    validationAttempt: validationAttempt ?? this.validationAttempt,
  );

  Map<String, dynamic> toDraftJson() => {
    'step': step,
    'category_id': categoryId,
    'title': title,
    'description': description,
    'city_id': cityId,
    'district_id': districtId,
    'address': address,
    'photos': photos,
    'desired_date': desiredDate?.toIso8601String(),
    'urgency': urgency.name,
    'budget': budgetInput,
  };

  static OrderDraftState fromDraftJson(Map<String, dynamic> json) =>
      OrderDraftState(
        step: (json['step'] as int?) ?? 0,
        categoryId: json['category_id'] as String?,
        title: (json['title'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        cityId: json['city_id'] as String?,
        districtId: json['district_id'] as String?,
        address: (json['address'] as String?) ?? '',
        photos: [
          for (final path in (json['photos'] as List?) ?? const [])
            if (path is String) path,
        ],
        desiredDate: json['desired_date'] == null
            ? null
            : DateTime.tryParse(json['desired_date'] as String),
        urgency: Urgency.values.firstWhere(
          (u) => u.name == json['urgency'],
          orElse: () => Urgency.flexible,
        ),
        budgetInput: (json['budget'] as String?) ?? '',
      );

  @override
  List<Object?> get props => [
    step,
    categoryId,
    title,
    description,
    photos,
    cityId,
    districtId,
    address,
    desiredDate,
    urgency,
    budgetInput,
    publishing,
    authRequired,
    publishedOrder,
    error,
    fieldErrors,
    validationAttempt,
  ];
}

/// Черновик заказа (3 шага). Guest может заполнить всё; сохраняется локально.
class OrderDraftCubit extends Cubit<OrderDraftState> {
  OrderDraftCubit(this._repository, this._authCubit, this._prefs)
    : super(const OrderDraftState()) {
    // Конец сессии стирает с телефона данные аккаунта, черновик тоже. Но форма
    // открыта, и человек продолжает её заполнять: записываем её снова.
    _sessionEnd = _authCubit.stream
        .where((auth) => auth.isGuest)
        .listen((_) => _schedulePersist());
  }

  late final StreamSubscription<AuthState> _sessionEnd;

  static const draftKey = orderDraftPrefsKey;
  static const maxPhotos = maxOrderPhotos;

  /// Потолок `budget_tjs` на сервере.
  static const maxBudget = 99999999.99;

  /// Тишина после последнего изменения, по истечении которой черновик
  /// пишется в SharedPreferences одной записью за серию правок.
  static const persistDebounce = Duration(milliseconds: 500);

  final OrdersRepository _repository;
  final AuthCubit _authCubit;
  final SharedPreferences _prefs;

  /// Ключ идемпотентности публикации: повтор той же публикации после обрыва
  /// связи уходит с тем же ключом, и backend возвращает тот же заказ вместо
  /// второго. После успеха ключ сбрасывается — следующий заказ получит свежий.
  final IdempotencyKeyStore _idempotency = IdempotencyKeyStore();

  /// Выданный ключ публикации и отпечаток, под который он выдан.
  ///
  /// Живут в JSON черновика: ключ обязан пережить перезапуск приложения
  /// вместе с черновиком. Иначе после сбоя сети (ответ потерялся, первый POST
  /// дошёл до сервера) повтор ушёл бы с новым ключом — и сервер создал бы
  /// ВТОРОЙ заказ. Ровно тот дубль, ради которого сделана идемпотентность.
  String? _publishKey;
  String? _keyFingerprint;

  /// Пользователь, под которым выдан ключ: смена аккаунта обнуляет ключ,
  /// чтобы новый пользователь не ушёл с чужим ключом идемпотентности.
  String? _publishOwner;

  Timer? _persistTimer;
  bool _persistDirty = false;

  void restore() {
    final raw = _prefs.getString(draftKey);
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        _prefs.remove(draftKey);
        return;
      }
      final restored = OrderDraftState.fromDraftJson(decoded);
      emit(restored);
      _restorePublishKey(decoded, restored);
    } on FormatException {
      _prefs.remove(draftKey);
    }
  }

  /// Вернуть ключ идемпотентности, если действие с момента выдачи ключа не
  /// менялось.
  ///
  /// Отпечаток пересчитывается из восстановленного черновика и сравнивается с
  /// тем, под который ключ был выдан: черновик после сбоя могли поправить, а
  /// это уже другое действие — старый ключ переиспользовать нельзя (сервер
  /// ответил бы 422 «ключ уже использован с другими параметрами»).
  void _restorePublishKey(Map<String, dynamic> json, OrderDraftState restored) {
    final key = json['publish_key'];
    final fingerprint = json['publish_fingerprint'];
    if (key is! String || key.isEmpty) return;
    if (fingerprint is! String || fingerprint.isEmpty) return;
    final current = _publishFingerprint(
      restored,
      budget: parseMoney(restored.budgetInput),
    );
    if (current != fingerprint) return;
    final owner = json['publish_owner'];
    _publishKey = key;
    _keyFingerprint = fingerprint;
    _publishOwner = owner is String ? owner : null;
    _idempotency.restore(current, key);
  }

  /// JSON черновика: поля состояния плюс ключ идемпотентности публикации.
  Map<String, dynamic> _draftJson() => {
    ...state.toDraftJson(),
    if (_publishKey != null) 'publish_key': _publishKey,
    if (_keyFingerprint != null) 'publish_fingerprint': _keyFingerprint,
    if (_publishOwner != null) 'publish_owner': _publishOwner,
  };

  void _persist() {
    _persistDirty = false;
    _prefs.setString(draftKey, jsonEncode(_draftJson()));
  }

  /// Записать черновик немедленно, минуя дебаунс.
  ///
  /// Так ключ идемпотентности уцелеет, даже если приложение убили сразу после
  /// отправки запроса: черновик с ключом уже в prefs.
  void _persistImmediately() {
    _cancelPersistTimer();
    _persist();
  }

  /// Каждое изменение перепланирует запись: серия печатает один persist
  /// в конце, а не по записи на каждый символ.
  void _schedulePersist() {
    _persistDirty = true;
    _persistTimer?.cancel();
    _persistTimer = Timer(persistDebounce, () {
      _persistTimer = null;
      _persist();
    });
  }

  void _cancelPersistTimer() {
    _persistTimer?.cancel();
    _persistTimer = null;
  }

  /// Дописать грязное состояние немедленно (close, публикация).
  void _flushPersist() {
    _cancelPersistTimer();
    if (_persistDirty) _persist();
  }

  void setCategory(String categoryId) {
    emit(
      state.copyWith(
        categoryId: categoryId,
        fieldErrors: _errorsWithout({OrderDraftField.category}),
      ),
    );
    _schedulePersist();
  }

  void setStep(int step) {
    emit(state.copyWith(step: step));
    _schedulePersist();
  }

  /// Ошибки без исправленных полей: остальные остаются на своих местах.
  Map<OrderDraftField, String?> _errorsWithout(Set<OrderDraftField> fixed) => {
    for (final MapEntry(:key, :value) in state.fieldErrors.entries)
      if (!fixed.contains(key)) key: value,
  };

  /// Незаполненные и неверные поля. [serviceIds] и [cityIds] — то, что сейчас
  /// есть в каталоге: черновик мог сохранить услугу, которой уже нет, а из
  /// поиска можно прийти с целой нишей вместо услуги.
  Set<OrderDraftField> _invalidFields({
    Set<String>? serviceIds,
    Set<String>? cityIds,
  }) {
    final category = state.categoryId;
    final city = state.cityId;
    final budget = parseMoney(state.budgetInput);
    final date = state.desiredDate;
    final now = DateTime.now();
    return {
      if (category == null || !(serviceIds?.contains(category) ?? true))
        OrderDraftField.category,
      if (state.title.trim().isEmpty) OrderDraftField.title,
      if (state.description.trim().isEmpty) OrderDraftField.description,
      if (city == null || !(cityIds?.contains(city) ?? true))
        OrderDraftField.city,
      if (date != null &&
          date.isBefore(DateTime(now.year, now.month, now.day)))
        OrderDraftField.date,
      // Нечисловой бюджет раньше молча терялся: заказ уходил «договорным».
      if (state.budgetInput.trim().isNotEmpty &&
          (budget == null || budget < 0 || budget > maxBudget))
        OrderDraftField.budget,
    };
  }

  void _emitFieldErrors(Map<OrderDraftField, String?> errors) {
    final step = errors.keys
        .map((field) => field.step)
        .reduce((a, b) => a < b ? a : b);
    emit(
      state.copyWith(
        step: step,
        publishing: false,
        fieldErrors: errors,
        validationAttempt: state.validationAttempt + 1,
      ),
    );
    _schedulePersist();
  }

  /// Перейти дальше, если текущий шаг заполнен; иначе показать ошибки полей.
  bool nextStep({Set<String>? serviceIds}) {
    final invalid = _invalidFields(
      serviceIds: serviceIds,
    ).where((field) => field.step == state.step);
    if (invalid.isNotEmpty) {
      _emitFieldErrors({for (final field in invalid) field: null});
      return false;
    }
    emit(state.copyWith(step: state.step + 1, fieldErrors: const {}));
    _schedulePersist();
    return true;
  }

  void updateDetails({String? title, String? description}) {
    emit(
      state.copyWith(
        title: title,
        description: description,
        fieldErrors: _errorsWithout({
          if (title != null) OrderDraftField.title,
          if (description != null) OrderDraftField.description,
        }),
      ),
    );
    _schedulePersist();
  }

  void addPhoto(String path) {
    if (state.photos.length >= maxPhotos) return;
    emit(state.copyWith(photos: [...state.photos, path]));
    _schedulePersist();
  }

  void removePhoto(String path) {
    emit(
      state.copyWith(
        photos: state.photos.where((p) => p != path).toList(),
        fieldErrors: _errorsWithout({OrderDraftField.photos}),
      ),
    );
    _schedulePersist();
  }

  void updatePlace({
    String? cityId,
    String? districtId,
    String? address,
    DateTime? desiredDate,
    Urgency? urgency,
    String? budgetInput,
    bool clearDesiredDate = false,
  }) {
    final cityChanged = cityId != null && cityId != state.cityId;
    emit(
      OrderDraftState(
        step: state.step,
        categoryId: state.categoryId,
        title: state.title,
        description: state.description,
        photos: state.photos,
        cityId: cityId ?? state.cityId,
        districtId: districtId ?? (cityChanged ? null : state.districtId),
        address: address ?? state.address,
        desiredDate: clearDesiredDate
            ? null
            : desiredDate ?? state.desiredDate,
        urgency: urgency ?? state.urgency,
        budgetInput: budgetInput ?? state.budgetInput,
        // Правка поля не должна разблокировать кнопку, пока заказ уходит:
        // второе нажатие с новым содержимым создало бы второй заказ.
        publishing: state.publishing,
        fieldErrors: _errorsWithout({
          if (cityId != null) ...[
            OrderDraftField.city,
            OrderDraftField.district,
          ],
          if (districtId != null) OrderDraftField.district,
          if (address != null) OrderDraftField.address,
          if (desiredDate != null || clearDesiredDate) OrderDraftField.date,
          if (budgetInput != null) OrderDraftField.budget,
        }),
        validationAttempt: state.validationAttempt,
      ),
    );
    _schedulePersist();
  }

  /// Отпечаток публикации: смысл действия, а не конкретный вызов.
  ///
  /// Повтор той же публикации после обрыва связи даёт тот же отпечаток →
  /// тот же ключ → backend вернёт тот же заказ. Изменение содержимого
  /// черновика меняет отпечаток → новый ключ (иначе сервер ответил бы 422
  /// «ключ уже использован с другими параметрами»).
  ///
  /// Поля совпадают с телом `POST /orders`; список фото тоже входит — смена
  /// фото меняет тело запроса, а значит и действие. Отпечаток считается по
  /// состоянию [source], а не по текущему: при восстановлении черновика его
  /// нужно пересчитать из восстановленного состояния.
  String _publishFingerprint(
    OrderDraftState source, {
    required double? budget,
  }) => jsonEncode([
    'order',
    source.categoryId ?? '',
    source.cityId ?? '',
    source.districtId ?? '',
    source.title.trim(),
    source.description.trim(),
    budget?.toStringAsFixed(2) ?? '',
    source.address.trim(),
    source.desiredDate?.toIso8601String() ?? '',
    source.urgency.name,
    source.photos,
  ]);

  /// Чем кончилась публикация: нужно, когда экран уже закрыт и состояние некому
  /// показать.
  ({Order? order, Failure? failure})? get lastPublish => _lastPublish;
  ({Order? order, Failure? failure})? _lastPublish;

  Future<void> publish({
    Set<String>? serviceIds,
    Set<String>? cityIds,
  }) async {
    if (state.publishing) return;
    // Публикация — точка выхода из формы: сначала дописываем черновик.
    _flushPersist();
    final invalid = _invalidFields(serviceIds: serviceIds, cityIds: cityIds);
    if (invalid.isNotEmpty) {
      _emitFieldErrors({for (final field in invalid) field: null});
      return;
    }
    if (!_authCubit.state.isAuthenticated) {
      emit(state.copyWith(authRequired: true));
      return;
    }
    emit(
      state.copyWith(
        publishing: true,
        authRequired: false,
        fieldErrors: const {},
      ),
    );
    final budget = parseMoney(state.budgetInput);
    final fingerprint = _publishFingerprint(state, budget: budget);
    // Смена аккаунта: прежний ключ чужим пользователем не переиспользуем —
    // новый пользователь получил бы чужой ключ идемпотентности.
    final userId = _authCubit.state.user?.id;
    if (_publishOwner != null && _publishOwner != userId) {
      _idempotency.reset();
      _publishKey = null;
      _keyFingerprint = null;
    }
    // Ключ выдаётся ДО отправки и сразу уходит в prefs: убитое приложение не
    // потеряет ключ, и повтор после перезапуска уйдёт с тем же ключом.
    final key = _idempotency.keyFor(fingerprint);
    _publishKey = key;
    _keyFingerprint = fingerprint;
    _publishOwner = userId;
    _persistImmediately();
    try {
      final order = await _repository.create(
        categoryId: state.categoryId!,
        cityId: state.cityId!,
        districtId: state.districtId,
        title: state.title.trim(),
        description: state.description.trim(),
        budget: budget,
        addressText: state.address.trim().isEmpty ? null : state.address.trim(),
        desiredDate: state.desiredDate,
        urgency: state.urgency,
        photoPaths: state.photos,
        // Тот же черновик — тот же ключ: обрыв связи не создаст второй заказ.
        idempotencyKey: key,
      );
      // Заказ создан — действие завершено: следующий заказ получит свежий ключ.
      _idempotency.reset();
      _publishKey = null;
      _keyFingerprint = null;
      _publishOwner = null;
      // Таймер из отменённой серии не должен воскресить черновик.
      _cancelPersistTimer();
      _persistDirty = false;
      await _prefs.remove(draftKey);
      _lastPublish = (order: order, failure: null);
      if (isClosed) return;
      // Шаг сохраняем: пока экран уходит, под ним не должен мелькнуть первый.
      emit(OrderDraftState(step: state.step, publishedOrder: order));
    } on FileSystemException {
      // Снимок из черновика система уже удалила: без перехвата кнопка
      // крутилась бы вечно.
      _lastPublish = (order: null, failure: const PhotoLostFailure());
      if (isClosed) return;
      _emitFieldErrors({OrderDraftField.photos: null});
    } on ValidationFailure catch (failure) {
      _lastPublish = (order: null, failure: failure);
      if (isClosed) return;
      final errors = _serverFieldErrors(failure);
      if (errors.isEmpty) {
        emit(state.copyWith(publishing: false, error: failure));
      } else {
        _emitFieldErrors(errors);
      }
    } on UnauthorizedFailure catch (failure) {
      _lastPublish = (order: null, failure: failure);
      // Сессия истекла — дальше как у гостя: вход и возврат к этому черновику.
      if (isClosed) return;
      emit(state.copyWith(publishing: false, authRequired: true));
    } on Failure catch (failure) {
      // Ключ сохраняется: повтор уйдёт с тем же ключом, backend вернёт тот же
      // заказ, а не создаст второй.
      _lastPublish = (order: null, failure: failure);
      if (isClosed) return;
      emit(state.copyWith(publishing: false, error: failure));
    }
  }

  /// Отказ сервера по конкретным полям — к этим же полям на экране.
  Map<OrderDraftField, String?> _serverFieldErrors(ValidationFailure failure) =>
      {
        for (final field in OrderDraftField.values)
          for (final MapEntry(:key, :value) in failure.errors.entries)
            if (field.apiKeys.contains(key.split('.').first) &&
                value.any((text) => text.trim().isNotEmpty))
              field: value.firstWhere((text) => text.trim().isNotEmpty).trim(),
      };

  void clearAuthRequired() => emit(state.copyWith(authRequired: false));

  @override
  Future<void> close() async {
    // Грязное состояние дописываем сразу — ждать дебаунс уже некому.
    _flushPersist();
    await _sessionEnd.cancel();
    return super.close();
  }
}
