import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/verification_repository.dart';

class VerificationState extends Equatable {
  const VerificationState({
    this.loading = true,
    this.info = const VerificationInfo(),
    this.passportPath,
    this.selfiePath,
    this.submitting = false,
    this.submitted = false,
    this.error,
  });

  final bool loading;
  final VerificationInfo info;
  final String? passportPath;
  final String? selfiePath;
  final bool submitting;
  final bool submitted;
  final Failure? error;

  bool get canSubmit => passportPath != null && selfiePath != null;

  VerificationState copyWith({
    bool? loading,
    VerificationInfo? info,
    String? passportPath,
    String? selfiePath,
    bool? submitting,
    bool? submitted,
    Failure? error,
  }) =>
      VerificationState(
        loading: loading ?? this.loading,
        info: info ?? this.info,
        passportPath: passportPath ?? this.passportPath,
        selfiePath: selfiePath ?? this.selfiePath,
        submitting: submitting ?? this.submitting,
        submitted: submitted ?? this.submitted,
        error: error,
      );

  @override
  List<Object?> get props =>
      [loading, info, passportPath, selfiePath, submitting, submitted, error];
}

Future<void> _deleteQuietly(String? path) async {
  if (path == null || path.isEmpty) return;
  try {
    final file = File(path);
    if (await file.exists()) await file.delete();
  } on Exception {
    // Успешная отправка важнее локальной уборки.
  }
}

class VerificationCubit extends Cubit<VerificationState> {
  VerificationCubit(this._repository) : super(const VerificationState());

  final VerificationRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final info = await _repository.status();
      if (isClosed) return;
      emit(state.copyWith(loading: false, info: info));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  void setPassport(String path) {
    if (isClosed) return;
    emit(state.copyWith(passportPath: path));
  }

  void setSelfie(String path) {
    if (isClosed) return;
    emit(state.copyWith(selfiePath: path));
  }

  Future<void> submit() async {
    if (!state.canSubmit) {
      emit(state.copyWith(error: const ValidationFailure()));
      return;
    }
    emit(state.copyWith(submitting: true, submitted: false));
    try {
      final passportPath = state.passportPath;
      final selfiePath = state.selfiePath;
      final info = await _repository.submit(
        passportPhotoPath: passportPath!,
        selfiePhotoPath: selfiePath!,
      );
      await _deleteQuietly(passportPath);
      await _deleteQuietly(selfiePath);
      if (isClosed) return;
      emit(state.copyWith(submitting: false, submitted: true, info: info));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(submitting: false, error: failure));
    }
  }
}