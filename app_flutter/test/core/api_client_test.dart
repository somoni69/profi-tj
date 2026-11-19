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

ResponseBody jsonResponse(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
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

  test('402 → InsufficientBalanceFailure', () async {
    final adapter = FakeAdapter(
        (_) async => jsonResponse(402, {'message': 'Insufficient balance.'}));
    final api = clientWith(adapter);
    await expectLater(
      api.post('/orders/order-1/bids', body: {'message': 'test'}),
      throwsA(isA<InsufficientBalanceFailure>()),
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
      await api.get('/wallet');
      fail('должно бросить ServerFailure');
    } on ServerFailure catch (failure) {
      expect(failure.statusCode, 500);
    }
  });
}