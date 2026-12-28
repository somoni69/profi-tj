import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'push_message.dart';

/// Включён ли Firebase по сборке: --dart-define=FCM_ENABLED=false
/// выключает даже попытку инициализации (тесты, dev-сборки без конфига).
const fcmEnabled = bool.fromEnvironment('FCM_ENABLED', defaultValue: true);

/// Источник FCM-токена устройства. Реальная реализация требует
/// Firebase-конфига проекта (google-services.json / GoogleService-Info.plist);
/// пока его нет, используется [UnavailablePushTokenProvider].
abstract interface class PushTokenProvider {
  /// Разрешение на уведомления (best-effort: отказ не должен ломать вход).
  Future<void> requestPermission();

  /// Текущий токен или null, если платформа его не отдала.
  Future<String?> getToken();

  /// Обновления токена за время жизни приложения.
  Stream<String> get onTokenRefresh;
}

/// Firebase-реализация поверх firebase_messaging.
class FirebasePushTokenProvider implements PushTokenProvider, PushMessageSource {
  FirebasePushTokenProvider([FirebaseMessaging? messaging])
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  @override
  Future<void> requestPermission() async {
    await _messaging.requestPermission();
  }

  // getToken/onTokenRefresh помечены deprecated в firebase_messaging 17
  // в пользу register()/onRegistered, но onRegistered эмитит FID для
  // direct-send API, а наш бэкенд шлёт через FCM HTTP v1 (message.token =
  // классический регистрационный токен). Пока бэкенд на HTTP v1 —
  // нужен именно getToken; мигрировать оба конца вместе.
  @override
  // ignore: deprecated_member_use
  Future<String?> getToken() => _messaging.getToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<PushMessage> get onForeground =>
      FirebaseMessaging.onMessage.map(_message);

  @override
  Stream<PushMessage> get onOpened =>
      FirebaseMessaging.onMessageOpenedApp.map(_message);

  @override
  Future<PushMessage?> initialMessage() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _message(message);
  }

  static PushMessage _message(RemoteMessage message) =>
      PushMessage(message.data);
}

/// Заглушка без Firebase: токена нет, обновлений нет, разрешения не просим.
/// Приложение работает как раньше — просто без push.
class UnavailablePushTokenProvider implements PushTokenProvider {
  @override
  Future<void> requestPermission() async {}

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
}

/// Провайдер, который ещё инициализируется: старт приложения не ждёт
/// Firebase, а первые обращения дожидаются готовности.
class LazyPushTokenProvider implements PushTokenProvider, PushMessageSource {
  LazyPushTokenProvider(this._provider);

  final Future<PushTokenProvider> _provider;

  @override
  Future<void> requestPermission() async =>
      (await _provider).requestPermission();

  @override
  Future<String?> getToken() async => (await _provider).getToken();

  @override
  Stream<String> get onTokenRefresh =>
      Stream.fromFuture(_provider).asyncExpand((p) => p.onTokenRefresh);

  @override
  Stream<PushMessage> get onForeground => _messages((s) => s.onForeground);

  @override
  Stream<PushMessage> get onOpened => _messages((s) => s.onOpened);

  @override
  Future<PushMessage?> initialMessage() async => switch (await _provider) {
    final PushMessageSource source => source.initialMessage(),
    _ => null,
  };

  /// Без Firebase сообщений нет: поток просто пуст.
  Stream<PushMessage> _messages(
    Stream<PushMessage> Function(PushMessageSource source) pick,
  ) => Stream.fromFuture(_provider).asyncExpand(
    (provider) => switch (provider) {
      final PushMessageSource source => pick(source),
      _ => const Stream.empty(),
    },
  );
}

/// Подобрать провайдер по наличию конфига: инициализация Firebase без
/// google-services.json бросает — тогда честно уходим в заглушку.
Future<PushTokenProvider> createPushTokenProvider() async {
  if (!fcmEnabled) return UnavailablePushTokenProvider();
  try {
    // Таймаут обязателен: зависшая инициализация без конфига не должна
    // держать регистрацию push вечно.
    await Firebase.initializeApp().timeout(const Duration(seconds: 10));
    return FirebasePushTokenProvider();
  } catch (_) {
    // Конфига Firebase в сборке нет — push просто недоступен.
    return UnavailablePushTokenProvider();
  }
}
