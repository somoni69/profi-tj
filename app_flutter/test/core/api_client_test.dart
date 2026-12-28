import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/api_client.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/core/network/token_storage.dart';

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  RequestOptions? lastRequest;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    lastRequest = options;
    return handler(options);
  }
}

ResponseBody jsonResponse(
  int status,
  Object body, {
  Map<String, List<String>>? headers,
}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        ...?headers,
      },
    );

void main() {
  late InMemoryTokenStorage tokens;
  late LocaleProvider locale;
  late SessionEvents events;

  setUp(() {
    tokens = InMemoryTokenStorage();
    locale = LocaleProvider();
    events = SessionEvents();
  });

  tearDown(() => events.dispose());

  ApiClient clientWith(FakeAdapter adapter) {
    final dio = Dio(BaseOptions(
      baseUrl: 'https://api.profi.tj/api/v1',
      responseType: ResponseType.json,
    ));
    dio.httpClientAdapter = adapter;
    return ApiClient(
      baseUrl: 'https://api.profi.tj',
      tokenStorage: tokens,
      localeProvider: locale,
      events: events,
      dio: dio,
    );
  }

  test('Bearer-токен и Accept-Language в каждом запросе', () async {
    await tokens.writeToken('token-123');
    locale.locale = 'tg';
    final adapter = FakeAdapter((_) async => jsonResponse(200, {'data': []}));
    final api = clientWith(adapter);

    await api.get('/catalog/categories');
    expect(adapter.lastRequest!.headers['Authorization'], 'Bearer token-123');
    expect(adapter.lastRequest!.headers['Accept-Language'], 'tg');
    expect(adapter.lastRequest!.uri.toString(),
        'https://api.profi.tj/api/v1/catalog/categories');
  });

  test('без токена Authorization не отправляется', () async {
    final adapter = FakeAdapter((_) async => jsonResponse(200, {'data': []}));
    final api = clientWith(adapter);
    await api.get('/catalog/cities');
    expect(adapter.lastRequest!.headers.containsKey('Authorization'), isFalse);
    expect(adapter.lastRequest!.headers['Accept-Language'], 'ru');
  });

  test('успех разворачивается из поля data', () async {
    final adapter = FakeAdapter(
        (_) async => jsonResponse(200, {'data': {'id': 'user-1', 'phone': '+992901234567'}}));
    final api = clientWith(adapter);
    final data = await api.get('/auth/me');
    expect(data, {'id': 'user-1', 'phone': '+992901234567'});
  });

  test('401 → UnauthorizedFailure + событие logout', () async {
    final adapter =
        FakeAdapter((_) async => jsonResponse(401, {'message': 'Unauthenticated.'}));
    final api = clientWith(adapter);
    var unauthorizedEvents = 0;
    events.onUnauthorized.listen((_) => unauthorizedEvents++);

    await expectLater(api.get('/auth/me'), throwsA(isA<UnauthorizedFailure>()));
    await Future<void>.delayed(Duration.zero);
    expect(unauthorizedEvents, 1);
  });

  test('402 → PaymentRequiredFailure', () async {
    final adapter = FakeAdapter(
        (_) async => jsonResponse(402, {'message': 'Insufficient balance.'}));
    final api = clientWith(adapter);
    await expectLater(
      api.post('/orders/order-1/bids', body: {'message': 'test'}),
      throwsA(isA<PaymentRequiredFailure>()),
    );
  });

  test('422 → ValidationFailure с картой ошибок', () async {
    final adapter = FakeAdapter((_) async => jsonResponse(422, {
          'message': 'The phone field is required.',
          'errors': {
            'phone': ['The phone field is required.'],
          },
        }));
    final api = clientWith(adapter);
    try {
      await api.post('/auth/send-otp', body: {});
      fail('должно бросить ValidationFailure');
    } on ValidationFailure catch (failure) {
      expect(failure.errors['phone'], ['The phone field is required.']);
      expect(failure.message, 'The phone field is required.');
    }
  });

  test('429 → RateLimitFailure, 404 → NotFoundFailure', () async {
    final api429 = clientWith(FakeAdapter((_) async => jsonResponse(429, {})));
    await expectLater(api429.get('/catalog/categories'),
        throwsA(isA<RateLimitFailure>()));
    final api404 = clientWith(FakeAdapter((_) async => jsonResponse(404, {})));
    await expectLater(
        api404.get('/specialists/none'), throwsA(isA<NotFoundFailure>()));
  });

  test('403 → ForbiddenFailure с текстом сервера', () async {
    final adapter = FakeAdapter(
        (_) async => jsonResponse(403, {'message': 'Аккаунт заблокирован.'}));
    final api = clientWith(adapter);
    try {
      await api.get('/purchases');
      fail('должно бросить ForbiddenFailure');
    } on ForbiddenFailure catch (failure) {
      expect(failure.message, 'Аккаунт заблокирован.');
    }
  });

  test('409 → ConflictFailure с текстом сервера', () async {
    final adapter = FakeAdapter(
        (_) async => jsonResponse(409, {'message': 'Заказ уже отменён.'}));
    final api = clientWith(adapter);
    try {
      await api.post('/orders/order-1/cancel');
      fail('должно бросить ConflictFailure');
    } on ConflictFailure catch (failure) {
      expect(failure.message, 'Заказ уже отменён.');
    }
  });

  test('403 account_blocked сбрасывает сессию', () async {
    final adapter = FakeAdapter((_) async => jsonResponse(403, {
          'message': 'Аккаунт заблокирован.',
          'errors': {'code': 'account_blocked'},
        }));
    final api = clientWith(adapter);
    var unauthorizedEvents = 0;
    events.onUnauthorized.listen((_) => unauthorizedEvents++);

    await expectLater(api.get('/purchases'), throwsA(isA<ForbiddenFailure>()));
    await Future<void>.delayed(Duration.zero);
    expect(unauthorizedEvents, 1);
  });

  test('403 не вызывает разлогин (только 401)', () async {
    final adapter =
        FakeAdapter((_) async => jsonResponse(403, {'message': 'Доступ запрещён.'}));
    final api = clientWith(adapter);
    var unauthorizedEvents = 0;
    events.onUnauthorized.listen((_) => unauthorizedEvents++);

    await expectLater(api.get('/purchases'), throwsA(isA<ForbiddenFailure>()));
    await Future<void>.delayed(Duration.zero);
    expect(unauthorizedEvents, 0);
  });

  group('429: заголовок Retry-After', () {
    Future<RateLimitFailure> rateLimitOf(Map<String, List<String>>? headers) async {
      final api = clientWith(
        FakeAdapter((_) async => jsonResponse(429, {}, headers: headers)),
      );
      try {
        await api.get('/auth/send-otp');
        fail('должно бросить RateLimitFailure');
      } on RateLimitFailure catch (failure) {
        return failure;
      }
    }

    test('значение из заголовка попадает в retryAfterSeconds', () async {
      final failure = await rateLimitOf({
        'Retry-After': ['42'],
      });
      expect(failure.retryAfterSeconds, 42);
    });

    test('регистр имени заголовка не важен', () async {
      final failure = await rateLimitOf({
        'retry-after': ['7'],
      });
      expect(failure.retryAfterSeconds, 7);
    });

    test('без заголовка — дефолт 60', () async {
      expect((await rateLimitOf(null)).retryAfterSeconds, 60);
    });

    test('неразборчивое значение — дефолт 60', () async {
      final failure = await rateLimitOf({
        'Retry-After': ['Wed, 21 Oct 2015 07:28:00 GMT'],
      });
      expect(failure.retryAfterSeconds, 60);
    });
  });

  test('post: дополнительные заголовки не теряют Authorization и язык',
      () async {
    await tokens.writeToken('token-123');
    locale.locale = 'tg';
    final adapter = FakeAdapter((_) async => jsonResponse(200, {'data': {}}));
    final api = clientWith(adapter);

    await api.post(
      '/orders/order-1/bids',
      body: {'message': 'test'},
      headers: const {'Idempotency-Key': 'key-1'},
    );

    final headers = adapter.lastRequest!.headers;
    expect(headers['Idempotency-Key'], 'key-1');
    expect(headers['Authorization'], 'Bearer token-123');
    expect(headers['Accept-Language'], 'tg');
    expect(adapter.lastRequest!.method, 'POST');
  });

  test('таймаут соединения → NetworkFailure', () async {
    final adapter = FakeAdapter((options) async {
      throw DioException.connectionTimeout(
        requestOptions: options,
        timeout: const Duration(seconds: 15),
      );
    });
    final api = clientWith(adapter);
    await expectLater(
        api.get('/catalog/categories'), throwsA(isA<NetworkFailure>()));
  });

  test('500 → ServerFailure со статусом', () async {
    final adapter =
        FakeAdapter((_) async => jsonResponse(500, {'message': 'Server error'}));
    final api = clientWith(adapter);
    try {
      await api.get('/purchases');
      fail('должно бросить ServerFailure');
    } on ServerFailure catch (failure) {
      expect(failure.statusCode, 500);
    }
  });

  test('5xx → request_id из тела попадает в ошибку', () async {
    final adapter = FakeAdapter(
      (_) async => jsonResponse(500, {
        'message': 'Внутренняя ошибка сервера.',
        'request_id': '01a2879b-c404-f70c8-9787-4c4cfa421fa4',
      }),
    );
    final api = clientWith(adapter);
    try {
      await api.get('/purchases');
      fail('должно бросить ServerFailure');
    } on ServerFailure catch (failure) {
      expect(failure.requestId, '01a2879b-c404-f70c8-9787-4c4cfa421fa4');
    }
  });

  test('5xx → request_id берётся из заголовка, если тела нет', () async {
    final adapter = FakeAdapter(
      (_) async => jsonResponse(
        503,
        {'message': 'Сервис недоступен.'},
        headers: {
          'X-Request-Id': ['01a2879b-e6c8-7266-a6e2-b4536633beff'],
        },
      ),
    );
    final api = clientWith(adapter);
    try {
      await api.get('/purchases');
      fail('должно бросить ServerFailure');
    } on ServerFailure catch (failure) {
      expect(failure.requestId, '01a2879b-e6c8-7266-a6e2-b4536633beff');
    }
  });
}