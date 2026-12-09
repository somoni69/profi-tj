import 'dart:math';

final Random _random = Random.secure();

/// Значение заголовка `Idempotency-Key` для денежных POST-запросов.
///
/// Контракт (docs/api-contract.md): 8–80 символов `[A-Za-z0-9._:-]`, ключ
/// уникален в паре с операцией (`orders.bid` / `orders.open-contact` /
/// `wallet.topup`). UUID v4 (36 символов) контракту удовлетворяет.
///
/// Ключ генерируется на каждый вызов репозитория, то есть на одно действие
/// пользователя: повторное нажатие кнопки с другим телом получает новый ключ
/// и не ловит 422 «ключ уже использован с другими параметрами».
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
Map<String, String> idempotencyHeaders() => {'Idempotency-Key': newIdempotencyKey()};
