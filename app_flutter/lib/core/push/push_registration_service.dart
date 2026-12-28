import 'dart:async';

import 'push_token_provider.dart';

/// Регистрация FCM-токена на бэкенде (PATCH /auth/fcm-token).
///
/// Best-effort: любой сбой (нет конфига Firebase, нет разрешения,
/// сеть, 401) глотается — вход и работа приложения от push не зависят.
/// Токен уходит, только когда меняется: повторные register() подряд
/// (bootstrap + login) дублей не плодят. При logout токен стирается
/// с аккаунта (null), чтобы пуши не приходили на разлогиненное
/// устройство; следующий вход зарегистрирует новый.
class PushRegistrationService {
  PushRegistrationService({
    required this._provider,
    required this._sendToken,
  });

  final PushTokenProvider _provider;
  final Future<void> Function(String? token) _sendToken;

  StreamSubscription<String>? _subscription;
  String? _lastSent;

  /// Запросить разрешение, отправить текущий токен и подписаться
  /// на обновления. Безопасно вызывать многократно.
  Future<void> register() async {
    // Разрешение — отдельно и best-effort: отказ/ошибка платформы
    // не должны мешать отправке уже имеющегося токена.
    try {
      await _provider.requestPermission();
    } catch (_) {
      // Нет разрешения — токен всё равно пробуем ниже.
    }
    try {
      final token = await _provider.getToken();
      if (token != null) await _send(token);
    } catch (_) {
      return;
    }
    _subscription ??= _provider.onTokenRefresh.listen((token) {
      unawaited(_send(token));
    });
  }

  /// Стереть токен с аккаунта при выходе (null на бэкенде).
  Future<void> clear() async {
    // До запроса, а не после успеха: если сброс не дошёл до сервера, вход
    // следующего пользователя обязан отправить токен заново — это же снимет
    // его с прежнего аккаунта.
    forget();
    try {
      await _sendToken(null);
    } catch (_) {
      // Выход важнее: локальная сессия всё равно очистится.
    }
  }

  /// Забыть, что токен отправлен: сессия закончилась без вызова сервера
  /// (401, удаление аккаунта).
  void forget() => _lastSent = null;

  Future<void> _send(String token) async {
    if (token == _lastSent) return;
    try {
      await _sendToken(token);
      _lastSent = token;
    } catch (_) {
      // Следующий register()/refresh повторит отправку.
    }
  }

  void dispose() {
    unawaited(_subscription?.cancel() ?? Future.value());
    _subscription = null;
  }
}
