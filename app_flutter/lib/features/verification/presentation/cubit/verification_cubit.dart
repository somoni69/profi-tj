import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../data/kyc_files.dart';
import '../../domain/entities.dart';
import '../../domain/verification_repository.dart';

class VerificationState extends Equatable {
  const VerificationState({
    this.loading = true,
    this.loaded = false,
    this.info = const VerificationInfo(),
    this.passportPath,
    this.selfiePath,
    this.submitting = false,
    this.submitted = false,
    this.photosLost = false,
    this.error,
  });

  final bool loading;

  /// Статус хоть раз получен с сервера. До этого [info] — заглушка «не
  /// отправлено», и показывать её мастеру с заявкой на проверке нельзя.
  final bool loaded;
  final VerificationInfo info;
  final String? passportPath;
  final String? selfiePath;
  final bool submitting;
  final bool submitted;

  /// Система стёрла выбранные фото из временной папки: нужны новые.
  final bool photosLost;
  final Failure? error;

  bool get canSubmit => passportPath != null && selfiePath != null;

  VerificationState copyWith({
    bool? loading,
    bool? loaded,
    VerificationInfo? info,
    String? passportPath,
    String? selfiePath,
    bool? submitting,
    bool? submitted,
    Failure? error,
  }) =>
      VerificationState(
        loading: loading ?? this.loading,
        loaded: loaded ?? this.loaded,
        info: info ?? this.info,
        passportPath: passportPath ?? this.passportPath,
        selfiePath: selfiePath ?? this.selfiePath,
        submitting: submitting ?? this.submitting,
        submitted: submitted ?? this.submitted,
        error: error,
      );

  @override
  List<Object?> get props => [
        loading,
        loaded,
        info,
        passportPath,
        selfiePath,
        submitting,
        submitted,
        photosLost,
        error,
      ];
}

class VerificationCubit extends Cubit<VerificationState> {
  /// [passportPath] и [selfiePath] — снимки, с которыми форму закрыла система.
  VerificationCubit(
    this._repository, {
    KycFiles? files,
    String? passportPath,
    String? selfiePath,
  }) : _files = files ?? KycFiles(),
       super(
         VerificationState(passportPath: passportPath, selfiePath: selfiePath),
       );

  final VerificationRepository _repository;
  final KycFiles _files;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final info = await _repository.status();
      if (isClosed) return;
      emit(state.copyWith(loading: false, loaded: true, info: info));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  void setPassport(String path) {
    unawaited(_replace(state.passportPath, path));
    if (!isClosed) emit(state.copyWith(passportPath: path));
  }

  void setSelfie(String path) {
    unawaited(_replace(state.selfiePath, path));
    if (!isClosed) emit(state.copyWith(selfiePath: path));
  }

  /// Прежний снимок больше не нужен, а если формы уже нет, то и новый.
  Future<void> _replace(String? old, String path) async {
    if (isClosed) return _files.delete(path);
    await _files.remember(path);
    if (old != path) await _files.delete(old);
  }

  /// Форму закрыли: снимки паспорта на телефоне не остаются. Если они ещё
  /// уходят на сервер, их сотрёт [submit].
  @override
  Future<void> close() {
    if (!state.submitting) unawaited(_erase());
    return super.close();
  }

  Future<void> _erase() async {
    await _files.delete(state.passportPath);
    await _files.delete(state.selfiePath);
  }

  /// null — документы приняты. Причину сбоя возвращаем и закрытому экрану: ему
  /// показать состояние уже негде.
  Future<Failure?> submit() async {
    // Отправка паспорта уже идёт: второй запрос создал бы вторую заявку
    // на верификацию.
    if (state.submitting) return null;
    if (!state.canSubmit) {
      const failure = ValidationFailure();
      emit(state.copyWith(error: failure));
      return failure;
    }
    emit(state.copyWith(submitting: true, submitted: false));
    try {
      final passportPath = state.passportPath;
      final selfiePath = state.selfiePath;
      final info = await _repository.submit(
        passportPhotoPath: passportPath!,
        selfiePhotoPath: selfiePath!,
      );
      await _files.delete(passportPath);
      await _files.delete(selfiePath);
      if (isClosed) return null;
      // Пути стёртых фото не держим: после отказа модератора форма
      // предложила бы отправить файлы, которых уже нет.
      emit(VerificationState(
        loading: false,
        loaded: true,
        submitted: true,
        info: info,
      ));
      return null;
    } on FileSystemException {
      if (isClosed) return const PhotoLostFailure();
      emit(VerificationState(
        loading: false,
        loaded: state.loaded,
        info: state.info,
        photosLost: true,
      ));
      return const PhotoLostFailure();
    } on ValidationFailure catch (failure) {
      if (isClosed) return failure;
      emit(state.copyWith(submitting: false, error: failure));
      // «Документы уже на проверке»: первая отправка дошла, а ответ
      // потерялся. Показываем настоящий статус, а не форму.
      await _syncStatus();
      return failure;
    } on Failure catch (failure) {
      if (isClosed) return failure;
      emit(state.copyWith(submitting: false, error: failure));
      return failure;
    } finally {
      if (isClosed) await _erase();
    }
  }

  Future<void> _syncStatus() async {
    try {
      final info = await _repository.status();
      if (isClosed) return;
      emit(state.copyWith(loaded: true, info: info));
    } on Failure {
      // Ошибка отправки уже показана.
    }
  }
}
