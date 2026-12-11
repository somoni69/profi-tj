import 'dart:math';

final Random _random = Random.secure();

/// Значение заголовка `Idempotency-Key` для денежных POST-запросов.
///
/// Контракт (docs/api-contract.md): 8–80 символов `[A-Za-z0-9._:-]`, ключ
/// уникален в паре с операцией (`orders.bid` / `orders.open-contact` /
/// `wallet.topup`). UUID v4 (36 символов) контракту удовлетворяет.
///
/// Ключ генерируется кубитом под конкретное действие (см.
/// [IdempotencyKeyStore]), а не внутри репозитория: повтор того же действия
/// после обрыва связи должен уйти с тем же ключом, иначе списание пройдёт
/// дважды.
String newIdempotencyKey() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  // Версия 4 и вариант RFC 4122.
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = [
    for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0'),
  ];
  return '${hex.sublist(0, 4).join()}-'
      '${hex.sublist(4, 6).join()}-'
      '${hex.sublist(6, 8).join()}-'
      '${hex.sublist(8, 10).join()}-'
      '${hex.sublist(10, 16).join()}';
}

/// Заголовок идемпотентности для одного вызова репозитория.
Map<String, String> idempotencyHeaders(String key) => {'Idempotency-Key': key};

/// Ключ идемпотентности одного действия.
///
/// Ключ живёт в кубите: он генерируется при первом обращении к действию,
/// переиспользуется при повторе того же действия (тот же [fingerprint]) и
/// сбрасывается после успеха. Повтор после ошибки сети уходит с тем же
/// ключом — сервер вернёт тот же результат, а не спишет деньги дважды;
/// новое действие получает свежий ключ и не ловит 422 «ключ уже использован
/// с другими параметрами».
class IdempotencyKeyStore {
  String? _fingerprint;
  String? _key;

  /// Ключ для действия с отпечатком [fingerprint].
  ///
  /// Отпечаток описывает смысл действия (сумма и провайдер пополнения,
  /// заказ, цена и текст отклика), а не конкретный вызов: повтор того же
  /// действия получает тот же ключ.
  String keyFor(String fingerprint) {
    if (_key == null || _fingerprint != fingerprint) {
      _fingerprint = fingerprint;
      _key = newIdempotencyKey();
    }
    return _key!;
  }

  /// Действие завершилось успехом — следующее действие получит новый ключ.
  void reset() {
    _fingerprint = null;
    _key = null;
  }
}
