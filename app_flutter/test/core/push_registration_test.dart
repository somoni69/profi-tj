import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/push/push_registration_service.dart';
import 'package:profi_tj/core/push/push_token_provider.dart';

/// Фейковый провайдер: токен и поток обновлений под контролем теста,
/// сбои платформы включаются флагами.
class _FakePushTokenProvider implements PushTokenProvider {
  _FakePushTokenProvider({this.token, this.failPermission = false, this.failToken = false});

  String? token;
  final bool failPermission;
  final bool failToken;
  final StreamController<String> refreshController = StreamController<String>.broadcast();
  int permissionRequests = 0;

  @override
  Future<void> requestPermission() async {
    permissionRequests++;
    if (failPermission) throw StateError('platform permission failed');
  }

  @override
  Future<String?> getToken() async {
    if (failToken) throw StateError('platform token failed');
    return token;
  }

  @override
  Stream<String> get onTokenRefresh => refreshController.stream;

  void emitRefresh(String value) => refreshController.add(value);
}

void main() {
  group('PushRegistrationService', () {
    late _FakePushTokenProvider provider;
    late List<String?> sent;
    late PushRegistrationService service;

    setUp(() {
      provider = _FakePushTokenProvider(token: 'token-1');
      sent = [];
      service = PushRegistrationService(
        provider: provider,
        sendToken: (token) async {
          sent.add(token);
        },
      );
    });

    tearDown(() {
      service.dispose();
      provider.refreshController.close();
    });

    test('register отправляет текущий токен один раз', () async {
      await service.register();
      await service.register();

      expect(sent, ['token-1']);
      expect(provider.permissionRequests, 2);
    });

    test('refresh-событие отправляет новый токен', () async {
      await service.register();

      provider.emitRefresh('token-2');
      // Событие и отправка асинхронны — даём очереди оборотов цикл.
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(sent, ['token-1', 'token-2']);
    });

    test('токена нет — молча ничего не шлём', () async {
      provider.token = null;

      await service.register();

      expect(sent, isEmpty);
    });

    test('сбой разрешения не мешает отправке токена', () async {
      provider = _FakePushTokenProvider(token: 'token-1', failPermission: true);
      service = PushRegistrationService(
        provider: provider,
        sendToken: (token) async {
          sent.add(token);
        },
      );

      await service.register();

      expect(sent, ['token-1']);
    });

    test('сбой платформы при токене не бросает наружу', () async {
      provider = _FakePushTokenProvider(failToken: true);
      service = PushRegistrationService(
        provider: provider,
        sendToken: (token) async {
          sent.add(token);
        },
      );

      await service.register();

      expect(sent, isEmpty);
    });

    test('clear шлёт null (очистка при logout)', () async {
      await service.register();
      await service.clear();

      expect(sent, ['token-1', null]);
    });

    test('createPushTokenProvider без конфига Firebase — заглушка', () async {
      // В тестовой среде Firebase не настроен: initializeApp бросает,
      // фабрика обязана вернуть недоступный провайдер, а не упасть.
      final provider = await createPushTokenProvider();

      expect(provider, isA<UnavailablePushTokenProvider>());
      expect(await provider.getToken(), isNull);
    });

    test('clear при сбое сети молча завершается', () async {
      service = PushRegistrationService(
        provider: provider,
        sendToken: (token) async {
          throw StateError('network down');
        },
      );

      await service.clear();
    });

    test('сброс не дошёл до сервера — следующий вход шлёт токен заново', () async {
      var offline = false;
      service = PushRegistrationService(
        provider: provider,
        sendToken: (token) async {
          if (offline) throw StateError('network down');
          sent.add(token);
        },
      );
      await service.register(); // пользователь A
      offline = true;
      await service.clear(); // выход без сети
      offline = false;
      await service.register(); // пользователь B в том же запуске

      expect(sent, ['token-1', 'token-1']);
    });

    test('forget: после конца сессии токен уходит снова', () async {
      await service.register();
      service.forget();
      await service.register();

      expect(sent, ['token-1', 'token-1']);
    });
  });
}
