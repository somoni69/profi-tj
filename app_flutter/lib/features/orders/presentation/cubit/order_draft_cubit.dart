import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/errors/failures.dart';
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
      emit(OrderDraftState.fromDraftJson(decoded));
    } on FormatException {
      _prefs.remove(draftKey);
    }
  }

  void _persist() {
    _persistDirty = false;
    _prefs.setString(draftKey, jsonEncode(state.toDraftJson()));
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
    try {
      final order = await _repository.create(
        categoryId: state.categoryId!,
        cityId: state.cityId!,
        districtId: state.districtId,
        title: state.title.trim(),
        description: state.description.trim(),
        budget: parseMoney(state.budgetInput),
        addressText: state.address.trim().isEmpty ? null : state.address.trim(),
        desiredDate: state.desiredDate,
        urgency: state.urgency,
        photoPaths: state.photos,
      );
      // Таймер из отменённой серии не должен воскресить черновик.
      _cancelPersistTimer();
      _persistDirty = false;
      await _prefs.remove(draftKey);
      if (isClosed) return;
      emit(OrderDraftState(publishedOrder: order));
    } on Failure catch (failure) {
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
