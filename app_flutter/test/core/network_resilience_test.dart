import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/network/api_client.dart';
import 'package:profi_tj/core/network/offline_cache.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_http.dart';

final _ru = lookupAppL10n(const Locale('ru'));
final _tg = lookupAppL10n(const Locale('tg'));

Never _drop(RequestOptions options) => throw DioException.connectionError(
  requestOptions: options,
  reason: 'Connection closed before full header was received',
);

void main() {
  group('Повтор запроса', () {
    test('GET после оборванного соединения повторяется один раз', () async {
      var calls = 0;
      final adapter = FakeAdapter((options) async {
        if (++calls == 1) _drop(options);
        return jsonResponse(200, {'data': <Object>[]});
      });

      expect(await fakeApi(adapter).get('/catalog/cities'), isEmpty);
      expect(adapter.requests, hasLength(2));
    });

    test('без сети — два запроса и понятная ошибка, а не цикл', () async {
      final adapter = FakeAdapter((options) async => _drop(options));

      await expectLater(
        fakeApi(adapter).getBody('/chats'),
        throwsA(isA<NetworkFailure>()),
      );
      expect(adapter.requests, hasLength(2));
    });

    test('POST, PATCH и DELETE сами не повторяются', () async {
      final adapter = FakeAdapter((options) async => _drop(options));
      final api = fakeApi(adapter);

      for (final request in [
        () => api.post('/chats/c1/messages', body: {'body': 'Привет'}),
        () => api.patch('/auth/role', body: {'active_role': 'client'}),
        () => api.delete('/auth/account'),
      ]) {
        await expectLater(request(), throwsA(isA<NetworkFailure>()));
      }
      expect(adapter.requests, hasLength(3));
    });
  });

  test('страница входа в Wi-Fi вместо ответа API — нет связи', () async {
    final adapter = FakeAdapter(
      (_) async => ResponseBody.fromString(
        '<html>Login</html>',
        200,
        headers: {
          Headers.contentTypeHeader: ['text/html'],
        },
      ),
    );
    final api = fakeApi(adapter);

    await expectLater(api.get('/auth/me'), throwsA(isA<NetworkFailure>()));
    await expectLater(api.getBody('/chats'), throwsA(isA<NetworkFailure>()));
  });

  test('фото отправляются с увеличенным, но конечным таймаутом', () async {
    final adapter = FakeAdapter((_) async => jsonResponse(201, {'data': {}}));

    await fakeApi(adapter).postMultipart('/chats/c1/messages', FormData());

    expect(adapter.requests.single.sendTimeout, const Duration(minutes: 3));
    expect(adapter.requests.single.receiveTimeout, const Duration(seconds: 60));
  });

  test('поздний 401 по старому токену не закрывает новую сессию', () async {
    final tokens = InMemoryTokenStorage();
    final events = SessionEvents();
    addTearDown(events.dispose);
    var closed = 0;
    events.onUnauthorized.listen((_) => closed++);
    final dio = Dio(BaseOptions(responseType: ResponseType.json))
      ..httpClientAdapter = FakeAdapter((options) async {
        // Пока запрос шёл, вышли и вошли под другим номером.
        if (options.path == '/old') await tokens.writeToken('new');
        return jsonResponse(401, {'message': 'Unauthenticated.'});
      });
    final api = ApiClient(
      baseUrl: 'https://api.profi.tj',
      tokenStorage: tokens,
      localeProvider: LocaleProvider(),
      events: events,
      dio: dio,
    );

    await tokens.writeToken('old');
    await expectLater(api.get('/old'), throwsA(isA<UnauthorizedFailure>()));
    await Future<void>.delayed(Duration.zero);
    expect(closed, 0);

    await expectLater(api.get('/new'), throwsA(isA<UnauthorizedFailure>()));
    await Future<void>.delayed(Duration.zero);
    expect(closed, 1);
  });

  test('код отправить нечем: 503 → понятный текст на ru и tg', () async {
    final adapter = FakeAdapter(
      (_) async => jsonResponse(503, {
        'message': 'Вход временно недоступен: не можем отправить код. Попробуйте позже.',
        'errors': {'code': 'otp_unavailable'},
        'request_id': '01a2879b-c404-f70c8-9787-4c4cfa421fa4',
      }),
    );

    try {
      await fakeApi(adapter).post('/auth/send-otp', body: {});
      fail('должно бросить ServerFailure');
    } on ServerFailure catch (failure) {
      expect(failure.localized(_ru), _ru.errorOtpUnavailable);
      expect(failure.localized(_tg), _tg.errorOtpUnavailable);
      expect(failure.localized(_ru), isNot(contains('01a2879b')));
    }
    expect(adapter.requests, hasLength(1));
  });

  group('Технический текст не показывается', () {
    test('английские сообщения фреймворка', () {
      expect(
        const ServerFailure(
          statusCode: 500,
          message: 'Server Error',
          requestId: 'abc',
        ).localized(_ru),
        '${_ru.errorServer} Код запроса: abc',
      );
      expect(
        const ForbiddenFailure(message: 'This action is unauthorized.')
            .localized(_ru),
        _ru.errorForbidden,
      );
      expect(
        const ValidationFailure(message: 'The given data was invalid.')
            .localized(_tg),
        _tg.errorValidation,
      );
    });

    test('шлюз без тела ответа', () {
      expect(
        const ServerFailure(statusCode: 502).localized(_tg),
        _tg.errorServer,
      );
    });

    test('русский текст сервера остаётся', () {
      expect(
        const ServerFailure(
          statusCode: 503,
          message: 'Пополнение временно недоступно.',
        ).localized(_ru),
        'Пополнение временно недоступно.',
      );
    });

    test('блокировка аккаунта — на языке приложения', () {
      expect(
        const ForbiddenFailure(
          message: 'Аккаунт заблокирован.',
          accountBlocked: true,
        ).localized(_tg),
        _tg.errorAccountBlocked,
      );
    });
  });

  test('повреждённый офлайн-кэш — ошибка сети, а не падение', () async {
    SharedPreferences.setMockInitialValues({
      'offline_cache.catalog.cities': '{"at": 17',
    });
    final prefs = await SharedPreferences.getInstance();

    await expectLater(
      OfflineCache(
        prefs,
      ).getOrFetch('catalog.cities', () async => throw const NetworkFailure()),
      throwsA(isA<NetworkFailure>()),
    );
    expect(prefs.getString('offline_cache.catalog.cities'), isNull);
  });
}
