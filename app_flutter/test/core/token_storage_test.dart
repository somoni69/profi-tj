import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/network/token_storage.dart';

class _MockStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late _MockStorage secure;
  late SecureTokenStorage tokens;
  final broken = PlatformException(code: 'BadPaddingException');

  setUp(() {
    secure = _MockStorage();
    tokens = SecureTokenStorage(secure);
    when(() => secure.deleteAll()).thenAnswer((_) async {});
    when(() => secure.delete(key: any(named: 'key'))).thenAnswer((_) async {});
    when(
      () => secure.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});
  });

  test(
    'хранилище читается один раз за запуск, а не на каждый запрос',
    () async {
      when(() => secure.read(key: any(named: 'key')))
          .thenAnswer((_) async => 'token-1');

      expect(await Future.wait([tokens.readToken(), tokens.readToken()]), [
        'token-1',
        'token-1',
      ]);
      expect(await tokens.readToken(), 'token-1');
      verify(() => secure.read(key: any(named: 'key'))).called(1);
    },
  );

  test('ключ Keystore пропал: входа нет, но приложение не зависает', () async {
    when(() => secure.read(key: any(named: 'key'))).thenThrow(broken);

    expect(await tokens.readToken(), isNull);
  });

  test('после потери ключа вход записывается заново', () async {
    var writes = 0;
    when(
      () => secure.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {
      if (++writes == 1) throw broken;
    });

    await tokens.writeToken('token-2');

    verify(() => secure.deleteAll()).called(1);
    expect(writes, 2);
    expect(await tokens.readToken(), 'token-2');
  });

  test('после выхода токена нет, даже если удаление не удалось', () async {
    await tokens.writeToken('token-3');
    when(() => secure.delete(key: any(named: 'key'))).thenThrow(broken);

    await tokens.clear();

    expect(await tokens.readToken(), isNull);
    verify(() => secure.deleteAll()).called(1);
  });
}
