import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> clear();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'profi_auth_token';
  final FlutterSecureStorage _storage;

  /// Токен этого запуска. Хранилище читаем один раз: на слабых Android
  /// расшифровка перед каждым запросом заметно их задерживает.
  String? _token;
  bool _loaded = false;
  Future<String?>? _reading;

  @override
  Future<String?> readToken() async {
    if (_loaded) return _token;
    final stored = await (_reading ??= _readStored());
    // Пока хранилище читалось, мог пройти вход или выход: он свежее.
    if (!_loaded) {
      _token = stored;
      _loaded = true;
    }
    return _token;
  }

  /// Ключ Keystore может пропасть (обновление системы, перенос на другой
  /// телефон), тогда плагин бросает исключение. Это «входа нет», а не повод
  /// зависнуть на заставке.
  Future<String?> _readStored() async {
    try {
      return await _storage.read(key: _key);
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> writeToken(String token) async {
    _token = token;
    _loaded = true;
    try {
      await _storage.write(key: _key, value: token);
    } on PlatformException {
      // Старые записи зашифрованы пропавшим ключом: стираем и пишем заново.
      try {
        await _storage.deleteAll();
        await _storage.write(key: _key, value: token);
      } on PlatformException {
        // Вход проживёт до перезапуска: это лучше, чем не войти совсем.
      }
    }
  }

  @override
  Future<void> clear() async {
    _token = null;
    _loaded = true;
    try {
      await _storage.delete(key: _key);
    } on PlatformException {
      try {
        await _storage.deleteAll();
      } on PlatformException {
        // Прочитать такую запись всё равно нельзя.
      }
    }
  }
}

/// Для тестов и demo-окружений без platform channels.
class InMemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}