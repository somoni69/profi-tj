import 'dart:async';

/// Шина событий сессии: 401 из ApiClient → logout в AuthCubit.
class SessionEvents {
  final _unauthorized = StreamController<bool>.broadcast();

  /// `true` — аккаунт заблокирован, `false` — сессия истекла.
  Stream<bool> get onUnauthorized => _unauthorized.stream;

  void emitUnauthorized({bool blocked = false}) {
    if (!_unauthorized.isClosed) _unauthorized.add(blocked);
  }

  void dispose() => _unauthorized.close();
}

/// Текущая локаль для заголовка Accept-Language (обновляется SettingsCubit).
class LocaleProvider {
  String locale = 'ru';
}