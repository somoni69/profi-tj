import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/auth_repository.dart';
import '../../domain/entities.dart';
import 'auth_cubit.dart';

enum OtpStep { phone, code }

class OtpState extends Equatable {
  const OtpState({
    this.step = OtpStep.phone,
    this.phoneInput = '',
    this.phone,
    this.challenge,
    this.sending = false,
    this.verifying = false,
    this.verified = false,
    this.resendSeconds = 0,
    this.invalidCode = false,
    this.codeExpired = false,
    this.error,
  });

  final OtpStep step;
  final String phoneInput;
  final String? phone;
  final OtpChallenge? challenge;
  final bool sending;
  final bool verifying;
  final bool verified;
  final int resendSeconds;
  final bool invalidCode;

  /// Уточняет [invalidCode]: код не неверный, а истёк.
  final bool codeExpired;
  final Failure? error;

  OtpState copyWith({
    OtpStep? step,
    String? phoneInput,
    String? phone,
    OtpChallenge? challenge,
    bool? sending,
    bool? verifying,
    bool? verified,
    int? resendSeconds,
    bool? invalidCode,
    bool? codeExpired,
    Failure? error,
  }) => OtpState(
    step: step ?? this.step,
    phoneInput: phoneInput ?? this.phoneInput,
    phone: phone ?? this.phone,
    challenge: challenge ?? this.challenge,
    sending: sending ?? this.sending,
    verifying: verifying ?? this.verifying,
    verified: verified ?? this.verified,
    resendSeconds: resendSeconds ?? this.resendSeconds,
    invalidCode: invalidCode ?? this.invalidCode,
    codeExpired: codeExpired ?? this.codeExpired,
    error: error,
  );

  @override
  List<Object?> get props => [
    step,
    phoneInput,
    phone,
    challenge,
    sending,
    verifying,
    verified,
    resendSeconds,
    invalidCode,
    codeExpired,
    error,
  ];
}

/// OTP-флоу: телефон +992 → код, resend timer 60с.
class OtpCubit extends Cubit<OtpState> {
  OtpCubit(this._repository, this._authCubit) : super(const OtpState());

  final AuthRepository _repository;
  final AuthCubit _authCubit;
  Timer? _timer;

  /// Wall-clock дедлайн обратного отсчёта: остаток считается от него на
  /// каждом тике, а не декрементом, — после сворачивания приложения
  /// Timer.periodic замирает, и декремент врал бы на минуты.
  DateTime? _resendDeadline;

  /// До этого момента сервер не пришлёт на номер из состояния новый код.
  DateTime? _codeSentUntil;

  /// Номер, на который просили код, но ответа не дождались: код мог уйти.
  String? _unconfirmedPhone;

  /// Дольше сервер держит только суточный лимит, а не паузу после отправки.
  static const _resendPause = 60;

  void phoneChanged(String value) =>
      emit(state.copyWith(phoneInput: value, invalidCode: false));

  /// Сброс ошибки кода при редактировании PIN.
  void codeChanged(String value) {
    if (state.invalidCode || state.error != null) {
      emit(state.copyWith(invalidCode: false));
    }
  }

  /// Пересчитать остаток от дедлайна (вызывается по тику таймера и при
  /// возврате приложения в foreground — observer в auth_page).
  void refreshResend({DateTime? now}) {
    if (isClosed) return;
    final deadline = _resendDeadline;
    if (deadline == null) return;
    final remaining = _secondsUntil(deadline, now ?? DateTime.now());
    if (remaining <= 0) {
      _timer?.cancel();
      _timer = null;
      _resendDeadline = null;
      // Ожидание кончилось — сообщение о лимите больше не актуально.
      final error = state.error;
      emit(
        state.copyWith(
          resendSeconds: 0,
          error: error is RateLimitFailure ? null : error,
        ),
      );
    } else if (remaining != state.resendSeconds) {
      // Тик таймера не должен стирать сообщение об ошибке.
      emit(state.copyWith(resendSeconds: remaining, error: state.error));
    }
  }

  /// Вернуться к шагу ввода телефона (сохранив набранный номер).
  void editPhone() {
    _timer?.cancel();
    _timer = null;
    _resendDeadline = null;
    emit(
      state.copyWith(step: OtpStep.phone, invalidCode: false, resendSeconds: 0),
    );
  }

  Future<void> sendCode() async {
    // Код уже отправляется: повторный тап не должен слать второе SMS.
    if (state.sending) return;
    final phone = PhoneValidator.normalize(state.phoneInput);
    if (phone == null) {
      emit(state.copyWith(error: const ValidationFailure()));
      return;
    }
    // Вернулись к номеру, ничего не поменяли и снова просят код: прошлый ещё
    // действует, а сервер ответил бы «слишком много запросов».
    final sentUntil = _codeSentUntil;
    if (sentUntil != null && phone == state.phone) {
      final left = _secondsUntil(sentUntil, DateTime.now());
      if (left > 0) {
        emit(state.copyWith(step: OtpStep.code, resendSeconds: left));
        _startTimer();
        return;
      }
    }
    emit(state.copyWith(sending: true));
    try {
      final challenge = await _repository.sendOtp(phone);
      if (isClosed) return;
      emit(
        state.copyWith(
          step: OtpStep.code,
          phone: phone,
          challenge: challenge,
          sending: false,
          resendSeconds: challenge.retryAfter,
        ),
      );
      _rememberSent(challenge);
      _startTimer();
    } on RateLimitFailure catch (failure) {
      if (isClosed) return;
      if (phone == _unconfirmedPhone &&
          failure.retryAfterSeconds <= _resendPause) {
        // Прошлый запрос дошёл, потерялся только ответ: код уже в телефоне, и
        // его нужно куда-то ввести.
        _unconfirmedPhone = null;
        emit(
          state.copyWith(
            step: OtpStep.code,
            phone: phone,
            sending: false,
            resendSeconds: failure.retryAfterSeconds,
          ),
        );
        _startTimer();
        return;
      }
      // 429: ждать столько, сколько сказал сервер в `Retry-After`, а не
      // минуту по умолчанию.
      emit(
        state.copyWith(
          sending: false,
          error: failure,
          resendSeconds: failure.retryAfterSeconds,
        ),
      );
      _startTimer();
    } on Failure catch (failure) {
      if (isClosed) return;
      if (failure is NetworkFailure) _unconfirmedPhone = phone;
      emit(state.copyWith(sending: false, error: failure));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(sending: false, error: const UnknownFailure()));
    }
  }

  Future<void> resend() async {
    if (state.resendSeconds > 0 || state.phone == null) return;
    // Отправка уже идёт: повторный тап не должен слать второе SMS.
    if (state.sending) return;
    emit(state.copyWith(sending: true));
    try {
      final challenge = await _repository.sendOtp(state.phone!);
      if (isClosed) return;
      emit(
        state.copyWith(
          challenge: challenge,
          sending: false,
          resendSeconds: challenge.retryAfter,
        ),
      );
      _rememberSent(challenge);
      _startTimer();
    } on RateLimitFailure catch (failure) {
      if (isClosed) return;
      // 429: таймер повторной отправки — из заголовка `Retry-After`.
      emit(
        state.copyWith(
          sending: false,
          error: failure,
          resendSeconds: failure.retryAfterSeconds,
        ),
      );
      _startTimer();
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(sending: false, error: failure));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(sending: false, error: const UnknownFailure()));
    }
  }

  Future<void> verify(String code) async {
    // Проверка уже идёт: повторный тап не должен бить код ещё раз.
    if (state.verifying) return;
    if (!isValidOtp(code)) {
      emit(state.copyWith(invalidCode: true, codeExpired: false));
      return;
    }
    final phone = state.phone;
    if (phone == null) return;
    emit(state.copyWith(verifying: true, invalidCode: false));
    try {
      final session = await _repository.verifyOtp(phone, code);
      await _authCubit.onLoggedIn(session);
      if (isClosed) return;
      emit(state.copyWith(verifying: false, verified: true));
    } on ValidationFailure catch (failure) {
      if (isClosed) return;
      emit(
        state.copyWith(
          verifying: false,
          invalidCode: true,
          codeExpired: _isExpiredCode(failure),
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(verifying: false, error: failure));
    } catch (_) {
      // Неожиданный ответ не должен оставить кнопку крутиться навсегда.
      if (isClosed) return;
      emit(state.copyWith(verifying: false, error: const UnknownFailure()));
    }
  }

  void _rememberSent(OtpChallenge challenge) => _codeSentUntil = DateTime.now()
      .add(Duration(seconds: challenge.retryAfter));

  /// Машинного кода у сервера нет: истёкший код отличается только текстом
  /// ошибки поля `code` («Код не найден или истёк…», OtpService).
  static bool _isExpiredCode(ValidationFailure failure) =>
      failure.errors['code']?.any((message) => message.contains('истёк')) ??
      false;

  void _startTimer() {
    _timer?.cancel();
    _timer = null;
    final seconds = state.resendSeconds;
    if (seconds <= 0) {
      _resendDeadline = null;
      return;
    }
    _resendDeadline = DateTime.now().add(Duration(seconds: seconds));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => refreshResend());
  }

  static int _secondsUntil(DateTime deadline, DateTime now) {
    final ms = deadline.difference(now).inMilliseconds;
    if (ms <= 0) return 0;
    return (ms + 999) ~/ 1000;
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    _resendDeadline = null;
    return super.close();
  }
}
