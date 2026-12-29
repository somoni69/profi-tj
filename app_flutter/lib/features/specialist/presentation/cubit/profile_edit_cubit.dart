import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../../catalog/domain/entities.dart';
import '../../domain/entities.dart';
import '../../domain/specialist_repository.dart';

class ProfileEditState extends Equatable {
  const ProfileEditState({
    this.loading = true,
    this.saving = false,
    this.saved = false,
    this.uploadingPhoto = false,
    this.removingIds = const {},
    this.profile,
    this.cities = const [],
    this.categories = const [],
    this.error,
  });

  final bool loading;
  final bool saving;
  final bool saved;

  /// Фото портфолио готовится или летит на сервер.
  final bool uploadingPhoto;

  /// Услуги и фото, которые сейчас удаляются.
  final Set<String> removingIds;
  final SpecialistProfile? profile;
  final List<City> cities;
  final List<Category> categories;
  final Failure? error;

  ProfileEditState copyWith({
    bool? loading,
    bool? saving,
    bool? saved,
    bool? uploadingPhoto,
    Set<String>? removingIds,
    SpecialistProfile? profile,
    List<City>? cities,
    List<Category>? categories,
    Failure? error,
  }) =>
      ProfileEditState(
        loading: loading ?? this.loading,
        saving: saving ?? this.saving,
        saved: saved ?? this.saved,
        uploadingPhoto: uploadingPhoto ?? this.uploadingPhoto,
        removingIds: removingIds ?? this.removingIds,
        profile: profile ?? this.profile,
        cities: cities ?? this.cities,
        categories: categories ?? this.categories,
        error: error,
      );

  @override
  List<Object?> get props => [
        loading,
        saving,
        saved,
        uploadingPhoto,
        removingIds,
        profile,
        cities,
        categories,
        error,
      ];
}

/// Анкета мастера: bio, опыт, город, радиус, доступность, услуги, портфолио.
class ProfileEditCubit extends Cubit<ProfileEditState> {
  ProfileEditCubit(this._repository, this._catalog) : super(const ProfileEditState());

  final SpecialistRepository _repository;
  final CatalogRepository _catalog;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      // Запросы независимы — ждём их разом, а не по очереди.
      final results = await Future.wait<Object>([
        _repository.myProfile(),
        _catalog.cities(),
        _catalog.categories(),
      ]);
      final profile = results[0] as SpecialistProfile;
      final cities = results[1] as List<City>;
      final categories = results[2] as List<Category>;
      if (isClosed) return;
      emit(state.copyWith(
        loading: false,
        profile: profile,
        cities: cities,
        categories: categories,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  /// `true` — анкета принята сервером.
  Future<bool> save({
    String? bio,
    int? experienceYears,
    String? cityId,
    int? serviceRadiusKm,
    bool? isAvailable,
    double? baseLatitude,
    double? baseLongitude,
  }) async {
    // Сохранение уже в полёте: повторный тап ушёл бы вторим PATCH.
    if (state.saving) return false;
    emit(state.copyWith(saving: true, saved: false));
    try {
      final profile = await _repository.updateProfile(
        bio: bio,
        experienceYears: experienceYears,
        cityId: cityId,
        serviceRadiusKm: serviceRadiusKm,
        isAvailable: isAvailable,
        baseLatitude: baseLatitude,
        baseLongitude: baseLongitude,
      );
      if (isClosed) return true;
      emit(state.copyWith(saving: false, saved: true, profile: profile));
      return true;
    } on Failure catch (failure) {
      if (isClosed) return false;
      emit(state.copyWith(saving: false, error: failure));
      return false;
    }
  }

  /// null — услуга добавлена; иначе причина, её показывает сам диалог: в нём
  /// и остаются введённые цена и категория.
  Future<Failure?> addService({
    required String categoryId,
    required double priceFrom,
    required String priceUnit,
  }) async {
    try {
      final service = await _repository.addService(
        categoryId: categoryId,
        priceFrom: priceFrom,
        priceUnit: priceUnit,
      );
      // Услугу показываем из ответа. Повторное чтение анкеты могло сорваться
      // и выдать добавленную услугу за ошибку.
      _updateCard(
        (card) => card.copyWith(
          services: [
            ...card.services.where((s) => s.id != service.id),
            service,
          ],
        ),
      );
      _syncDeclined();
      return null;
    } on Failure catch (failure) {
      // «Уже добавлена» или обрыв: прошлая попытка могла дойти до сервера.
      await _syncProfile();
      if (failure is NetworkFailure && _hasService(categoryId)) return null;
      return failure;
    }
  }

  bool _hasService(String categoryId) =>
      state.profile?.card.services.any((s) => s.categoryId == categoryId) ??
      false;

  Future<void> removeService(String serviceId) => _remove(
        serviceId,
        () => _repository.removeService(serviceId),
        (profile) => profile.copyWith(
          card: profile.card.copyWith(
            services: [
              for (final service in profile.card.services)
                if (service.id != serviceId) service,
            ],
          ),
        ),
      );

  /// Добавить фото из [pick]: сжатие снимка тоже занимает секунды, поэтому
  /// занятость начинается до него.
  Future<void> addPortfolioFrom(Future<String?> Function() pick) async {
    if (state.uploadingPhoto) return;
    emit(state.copyWith(uploadingPhoto: true));
    final path = await pick();
    if (path != null && !isClosed) await addPortfolio([path]);
    if (isClosed) return;
    if (state.uploadingPhoto) emit(state.copyWith(uploadingPhoto: false));
  }

  Future<void> addPortfolio(List<String> paths) async {
    final before = state.profile?.portfolio.length ?? 0;
    try {
      final photos = await _repository.addPortfolio(paths);
      final profile = state.profile;
      if (isClosed || profile == null) return;
      emit(state.copyWith(
        uploadingPhoto: false,
        profile: profile.copyWith(
          portfolio: [...profile.portfolio, ...photos],
        ),
      ));
      _syncDeclined();
    } on NetworkFailure catch (failure) {
      // Ответ потерялся: фото могло дойти, и второе нажатие загрузило бы его
      // дважды. Сверяемся с сервером и только потом сообщаем о сбое.
      await _syncProfile();
      if (isClosed) return;
      final arrived = (state.profile?.portfolio.length ?? 0) > before;
      emit(state.copyWith(
        uploadingPhoto: false,
        error: arrived ? null : failure,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(uploadingPhoto: false, error: failure));
    } on FileSystemException {
      if (isClosed) return;
      emit(state.copyWith(
        uploadingPhoto: false,
        error: const PhotoLostFailure(),
      ));
    }
  }

  Future<void> removePortfolio(String photoId) => _remove(
        photoId,
        () => _repository.removePortfolio(photoId),
        (profile) => profile.copyWith(
          portfolio: [
            for (final photo in profile.portfolio)
              if (photo.id != photoId) photo,
          ],
        ),
      );

  Future<void> _remove(
    String id,
    Future<void> Function() request,
    SpecialistProfile Function(SpecialistProfile profile) without,
  ) async {
    if (state.removingIds.contains(id)) return;
    emit(state.copyWith(removingIds: {...state.removingIds, id}));
    Failure? error;
    try {
      await request();
    } on NotFoundFailure {
      // Уже удалено — прошлой попыткой или с другого устройства.
    } on Failure catch (failure) {
      error = failure;
    }
    if (isClosed) return;
    final profile = state.profile;
    emit(state.copyWith(
      removingIds: {...state.removingIds}..remove(id),
      profile: error == null && profile != null ? without(profile) : null,
      error: error,
    ));
    if (error == null) _syncDeclined();
  }

  void _updateCard(SpecialistCard Function(SpecialistCard card) change) {
    final profile = state.profile;
    if (isClosed || profile == null) return;
    emit(state.copyWith(profile: profile.copyWith(card: change(profile.card))));
  }

  /// Правка услуг или фото возвращает отклонённую анкету на проверку: новый
  /// статус знает только сервер.
  void _syncDeclined() {
    if (isClosed || state.profile?.approval != ApprovalStatus.declined) return;
    unawaited(_syncProfile());
  }

  Future<void> _syncProfile() async {
    try {
      final profile = await _repository.myProfile();
      if (isClosed) return;
      emit(state.copyWith(profile: profile));
    } on Failure {
      // Об исходной ошибке сообщает вызывающий.
    }
  }

  void acknowledgeSaved() => emit(state.copyWith(saved: false));
}
