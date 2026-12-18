import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/utils/idempotency_key.dart';

/// Ключ идемпотентности должен переживать перезапуск приложения: ключ
/// восстанавливается из сохранённого черновика и уходит на повтор того же
/// действия. Другое действие — новый ключ (иначе 422 «ключ уже использован с
/// другими параметрами»).
void main() {
  group('IdempotencyKeyStore', () {
    const savedKey = 'a1b2c3d4-1111-4222-8333-444455556666';

    test('тот же отпечаток — тот же ключ', () {
      final store = IdempotencyKeyStore();
      final first = store.keyFor('fp-1');
      expect(store.keyFor('fp-1'), first);
    });

    test('другой отпечаток — новый ключ', () {
      final store = IdempotencyKeyStore();
      final first = store.keyFor('fp-1');
      expect(store.keyFor('fp-2'), isNot(first));
    });

    test('восстановленный ключ уходит на повтор того же действия', () {
      final store = IdempotencyKeyStore();
      store.restore('fp-1', savedKey);
      expect(store.keyFor('fp-1'), savedKey);
    });

    test('восстановленный ключ не достаётся другому действию', () {
      final store = IdempotencyKeyStore();
      store.restore('fp-1', savedKey);
      final other = store.keyFor('fp-2');
      expect(other, isNot(savedKey));
      expect(other, isNotEmpty);
    });

    test('пустой ключ ничего не восстанавливает', () {
      final store = IdempotencyKeyStore();
      final own = store.keyFor('fp-1');

      store.restore('fp-1', null);
      expect(store.keyFor('fp-1'), own);

      store.restore('fp-1', '');
      expect(store.keyFor('fp-1'), own);
    });

    test('reset сбрасывает восстановленную пару', () {
      final store = IdempotencyKeyStore();
      store.restore('fp-1', savedKey);
      store.reset();
      expect(store.keyFor('fp-1'), isNot(savedKey));
    });
  });
}
