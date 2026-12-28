import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/errors/failures.dart';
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

/// Стирает локальное KYC-фото только если канонический путь лежит внутри
/// временной папки приложения. Чужой путь и `..` не удаляем.
Future<void> _deleteQuietly(String? path) async {
  if (path == null || path.isEmpty) return;
  if (path.split(RegExp(r'[\\/]')).contains('..')) return;
  try {
    final file = File(path);
    if (!await file.exists()) return;
    final canonical = await file.resolveSymbolicLinks();
    final tempRoot = await Directory(
      (await getTemporaryDirectory()).path,
    ).resolveSymbolicLinks();
    if (!_isInside(tempRoot, canonical)) return;
    await File(canonical).delete();
  } on Exception {
    // Успешная отправка важнее локальной уборки.
  }
}

bool _isInside(String root, String file) {
  final normalizedRoot = root.replaceAll('\\', '/').replaceAll(RegExp(r'/+$'), '');
  final normalizedFile = file.replaceAll('\\', '/');
  return normalizedFile.startsWith('$normalizedRoot/');
}

class VerificationCubit extends Cubit<VerificationState> {
  VerificationCubit(this._repository) : super(const VerificationState());

  final VerificationRepository _repository;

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
    if (isClosed) return;
    emit(state.copyWith(passportPath: path));
  }

  void setSelfie(String path) {
    if (isClosed) return;
    emit(state.copyWith(selfiePath: path));
  }

  Future<void> submit() async {
    // Отправка паспорта уже идёт: второй запрос создал бы вторую заявку
    // на верификацию.
    if (state.submitting) return;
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
      // Пути стёртых фото не держим: после отказа модератора форма
      // предложила бы отправить файлы, которых уже нет.
      emit(VerificationState(
        loading: false,
        loaded: true,
        submitted: true,
        info: info,
      ));
    } on FileSystemException {
      if (isClosed) return;
      emit(VerificationState(
        loading: false,
        loaded: state.loaded,
        info: state.info,
        photosLost: true,
      ));
    } on ValidationFailure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(submitting: false, error: failure));
      // «Документы уже на проверке»: первая отправка дошла, а ответ
      // потерялся. Показываем настоящий статус, а не форму.
      await _syncStatus();
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(submitting: false, error: failure));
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
