import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../errors/failures.dart';

/// Офлайн-кэш последних успешных ответов API (каталог, лента заказов).
/// TTL (аудит M29): протухший кэш не выдаётся за свежий; clear() вызывается
/// при logout/удалении аккаунта, чтобы данные пользователя A не достались B.
class OfflineCache {
  OfflineCache(this._prefs, {this.ttl = const Duration(minutes: 10)});

  final SharedPreferences _prefs;
  final Duration ttl;

  static const _prefix = 'offline_cache.';

  /// При обрыве сети отдаёт последний успешный ответ из кэша (если не протух).
  /// HTTP-ошибки (401, 402, 500…) не подменяются кэшем.
  Future<dynamic> getOrFetch(String key, Future<dynamic> Function() fetch) async {
    try {
      final data = await fetch();
      await _dropExpired();
      await _prefs.setString(
        '$_prefix$key',
        jsonEncode({'at': DateTime.now().millisecondsSinceEpoch, 'data': data}),
      );
      return data;
    } on NetworkFailure {
      final cached = _prefs.getString('$_prefix$key');
      if (cached == null) rethrow;

      dynamic entry;
      try {
        entry = jsonDecode(cached);
      } on FormatException {
        // Запись оборвалась: ниже стираем её и показываем ошибку сети.
      }
      if (entry is Map<String, dynamic> && entry['at'] is int) {
        final age = DateTime.now().millisecondsSinceEpoch - (entry['at'] as int);
        if (age <= ttl.inMilliseconds) return entry['data'];
        await _prefs.remove('$_prefix$key');
      } else {
        await _prefs.remove('$_prefix$key');
      }

      rethrow;
    }
  }

  /// Протухшая запись не нужна уже никому, но оставалась навсегда: каждый
  /// фильтр ленты добавлял свою, а настройки читаются целиком при запуске и
  /// целиком переписываются при каждой записи.
  Future<void> _dropExpired() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final key in _prefs.getKeys().toList()) {
      if (!key.startsWith(_prefix)) continue;
      final stamp = _stamp.matchAsPrefix(_prefs.getString(key) ?? '');
      final at = int.tryParse(stamp?.group(1) ?? '');
      if (at == null || now - at > ttl.inMilliseconds) await _prefs.remove(key);
    }
  }

  /// Время записи стоит первым: разбирать ради него весь ответ незачем.
  static final _stamp = RegExp(r'\{"at":(\d+)');

  Future<void> clear() async {
    for (final key in _prefs.getKeys().where((k) => k.startsWith(_prefix)).toList()) {
      await _prefs.remove(key);
    }
  }
}