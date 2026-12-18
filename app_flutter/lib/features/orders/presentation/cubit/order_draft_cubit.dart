import 'dart:async';
import 'dart:convert';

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
    this.validationError = false,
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
  final bool validationError;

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
    bool? validationError,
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
    validationError: validationError ?? this.validationError,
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
    validationError,
  ];
}

/// Черновик заказа (3 шага). Guest может заполнить всё; сохраняется локально.
class OrderDraftCubit extends Cubit<OrderDraftState> {
  OrderDraftCubit(this._repository, this._authCubit, this._prefs)
    : super(const OrderDraftState());

  static const draftKey = orderDraftPrefsKey;
  static const maxPhotos = 5;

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
    emit(state.copyWith(categoryId: categoryId, validationError: false));
    _schedulePersist();
  }

  void setStep(int step) {
    emit(state.copyWith(step: step, validationError: false));
    _schedulePersist();
  }

  void updateDetails({String? title, String? description}) {
    emit(
      state.copyWith(
        title: title,
        description: description,
        validationError: false,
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
    emit(state.copyWith(photos: state.photos.where((p) => p != path).toList()));
    _schedulePersist();
  }

  void updatePlace({
    String? cityId,
    String? districtId,
    String? address,
    DateTime? desiredDate,
    Urgency? urgency,
    String? budgetInput,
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
        desiredDate: desiredDate ?? state.desiredDate,
        urgency: urgency ?? state.urgency,
        budgetInput: budgetInput ?? state.budgetInput,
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

  Future<void> publish() async {
    if (state.publishing) return;
    // Публикация — точка выхода из формы: сначала дописываем черновик.
    _flushPersist();
    if (!state.canPublish) {
      emit(state.copyWith(validationError: true));
      return;
    }
    if (!_authCubit.state.isAuthenticated) {
      emit(state.copyWith(authRequired: true));
      return;
    }
    emit(state.copyWith(publishing: true, authRequired: false));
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
      if (isClosed) return;
      emit(OrderDraftState(publishedOrder: order));
    } on Failure catch (failure) {
      // Ключ сохраняется: повтор уйдёт с тем же ключом, backend вернёт тот же
      // заказ, а не создаст второй.
      if (isClosed) return;
      emit(state.copyWith(publishing: false, error: failure));
    }
  }

  void clearAuthRequired() => emit(state.copyWith(authRequired: false));

  @override
  Future<void> close() async {
    // Грязное состояние дописываем сразу — ждать дебаунс уже некому.
    _flushPersist();
    return super.close();
  }
}
