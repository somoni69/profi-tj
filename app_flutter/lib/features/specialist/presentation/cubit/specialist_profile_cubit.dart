import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/specialist_repository.dart';

class SpecialistProfileState extends Equatable {
  const SpecialistProfileState({this.loading = true, this.profile, this.error});

  final bool loading;
  final SpecialistProfile? profile;
  final Failure? error;

  SpecialistProfileState copyWith({
    bool? loading,
    SpecialistProfile? profile,
    Failure? error,
  }) =>
      SpecialistProfileState(
        loading: loading ?? this.loading,
        profile: profile ?? this.profile,
        error: error,
      );

  @override
  List<Object?> get props => [loading, profile, error];
}

class SpecialistProfileCubit extends Cubit<SpecialistProfileState> {
  SpecialistProfileCubit(this._repository, this.specialistId)
      : super(const SpecialistProfileState());

  final SpecialistRepository _repository;
  final String specialistId;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final profile = await _repository.byId(specialistId);
      if (isClosed) return;
      emit(state.copyWith(loading: false, profile: profile));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }
}