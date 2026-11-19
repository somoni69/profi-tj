import 'dart:async';

/// Шина событий сессии: 401 из ApiClient → logout в AuthCubit.
class SessionEvents {
  final _unauthorized = StreamController<void>.broadcast();

  Stream<void> get onUnauthorized => _unauthorized.stream;

  void emitUnauthorized() {
    if (!_unauthorized.isClosed) _unauthorized.add(null);
  }

  void dispose() => _unauthorized.close();
}

/// Текущая локаль для заголовка Accept-Language (обновляется SettingsCubit).
class LocaleProvider {
  String locale = 'ru';
}