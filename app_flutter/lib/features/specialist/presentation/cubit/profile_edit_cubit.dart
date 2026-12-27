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
    this.profile,
    this.cities = const [],
    this.categories = const [],
    this.error,
  });

  final bool loading;
  final bool saving;
  final bool saved;
  final SpecialistProfile? profile;
  final List<City> cities;
  final List<Category> categories;
  final Failure? error;

  ProfileEditState copyWith({
    bool? loading,
    bool? saving,
    bool? saved,
    SpecialistProfile? profile,
    List<City>? cities,
    List<Category>? categories,
    Failure? error,
  }) =>
      ProfileEditState(
        loading: loading ?? this.loading,
        saving: saving ?? this.saving,
        saved: saved ?? this.saved,
        profile: profile ?? this.profile,
        cities: cities ?? this.cities,
        categories: categories ?? this.categories,
        error: error,
      );

  @override
  List<Object?> get props => [loading, saving, saved, profile, cities, categories, error];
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

  Future<void> save({
    String? bio,
    int? experienceYears,
    String? cityId,
    int? serviceRadiusKm,
    bool? isAvailable,
    double? baseLatitude,
    double? baseLongitude,
  }) async {
    // Сохранение уже в полёте: повторный тап ушёл бы вторим PATCH.
    if (state.saving) return;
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
      if (isClosed) return;
      emit(state.copyWith(saving: false, saved: true, profile: profile));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(saving: false, error: failure));
    }
  }

  Future<void> addService({
    required String categoryId,
    required double priceFrom,
    required String priceUnit,
  }) async {
    try {
      await _repository.addService(
        categoryId: categoryId,
        priceFrom: priceFrom,
        priceUnit: priceUnit,
      );
      final profile = await _repository.myProfile();
      if (isClosed) return;
      emit(state.copyWith(profile: profile));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(error: failure));
    }
  }

  Future<void> removeService(String serviceId) async {
    try {
      await _repository.removeService(serviceId);
      final profile = await _repository.myProfile();
      if (isClosed) return;
      emit(state.copyWith(profile: profile));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(error: failure));
    }
  }

  Future<void> addPortfolio(List<String> paths) async {
    try {
      await _repository.addPortfolio(paths);
      final profile = await _repository.myProfile();
      if (isClosed) return;
      emit(state.copyWith(profile: profile));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(error: failure));
    }
  }

  Future<void> removePortfolio(String photoId) async {
    try {
      await _repository.removePortfolio(photoId);
      final profile = await _repository.myProfile();
      if (isClosed) return;
      emit(state.copyWith(profile: profile));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(error: failure));
    }
  }

  void acknowledgeSaved() => emit(state.copyWith(saved: false));
}