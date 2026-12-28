import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/verification_repository.dart';

class VerificationState extends Equatable {
  const VerificationState({
    this.loading = true,
    this.loaded = false,
    this.socials = const SocialLinks(),
    this.saving = false,
    this.saved = false,
    this.linkMissing = false,
    this.error,
  });

  final bool loading;

  /// Ответ сервера хоть раз получен. До этого [socials] — заглушка.
  final bool loaded;
  final SocialLinks socials;
  final bool saving;
  final bool saved;

  /// Сохраняли пустую форму: нужна хотя бы одна соцсеть.
  final bool linkMissing;
  final Failure? error;

  /// Отказ сервера по одному полю: `instagram` или `telegram`.
  ValidationFailure? fieldFailure(String field) => switch (error) {
    ValidationFailure(errors: final errors)
        when errors[field]?.isNotEmpty ?? false =>
      ValidationFailure(errors: {field: errors[field]!}),
    _ => null,
  };

  /// [saved], [linkMissing] и [error] живут, пока их передают явно.
  VerificationState copyWith({
    bool? loading,
    bool? loaded,
    SocialLinks? socials,
    bool? saving,
    bool saved = false,
    bool linkMissing = false,
    Failure? error,
  }) => VerificationState(
    loading: loading ?? this.loading,
    loaded: loaded ?? this.loaded,
    socials: socials ?? this.socials,
    saving: saving ?? this.saving,
    saved: saved,
    linkMissing: linkMissing,
    error: error,
  );

  @override
  List<Object?> get props => [
    loading,
    loaded,
    socials,
    saving,
    saved,
    linkMissing,
    error,
  ];
}

/// Instagram и Telegram мастера: за них анкета получает знак «Проверено».
class VerificationCubit extends Cubit<VerificationState> {
  VerificationCubit(this._repository) : super(const VerificationState());

  final VerificationRepository _repository;

  /// Растёт с каждым сохранением: ответ на чтение, запрошенный раньше, устарел.
  int _revision = 0;

  Future<void> load() async {
    final revision = _revision;
    emit(state.copyWith(loading: true));
    try {
      final socials = await _repository.socials();
      if (isClosed) return;
      emit(
        revision == _revision
            ? state.copyWith(loading: false, loaded: true, socials: socials)
            : state.copyWith(loading: false, error: state.error),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  /// Поле правят: прежняя ошибка уже не про него.
  void edited() {
    if (state.error != null || state.linkMissing) emit(state.copyWith());
  }

  /// null — сохранено. Причину сбоя возвращаем и закрытому экрану: ему
  /// показать состояние уже негде.
  Future<Failure?> save({
    required String instagram,
    required String telegram,
  }) async {
    if (state.saving) return null;
    final instagramLink = _orNull(instagram);
    final telegramLink = _orNull(telegram);
    // Сохранённые ссылки убрать можно, а пустую форму отправлять незачем.
    if (instagramLink == null &&
        telegramLink == null &&
        state.socials.isEmpty) {
      emit(state.copyWith(linkMissing: true));
      return const ValidationFailure();
    }
    _revision++;
    emit(state.copyWith(saving: true));
    try {
      final socials = await _repository.saveSocials(
        instagram: instagramLink,
        telegram: telegramLink,
      );
      if (isClosed) return null;
      _revision++;
      emit(
        state.copyWith(
          saving: false,
          saved: true,
          loaded: true,
          socials: socials,
        ),
      );
      return null;
    } on Failure catch (failure) {
      if (!isClosed) emit(state.copyWith(saving: false, error: failure));
      return failure;
    }
  }

  static String? _orNull(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }
}
