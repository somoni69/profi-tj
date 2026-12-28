import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/core/utils/json_helpers.dart';
import 'package:profi_tj/features/orders/data/repositories/remote_orders_repository.dart';
import 'package:profi_tj/features/catalog/data/repositories/remote_catalog_repository.dart';
import 'package:profi_tj/features/verification/data/repositories/remote_verification_repository.dart';

import '../helpers/fake_http.dart';

/// Ответ пришёл не от нашего сервера или не той формы.
void main() {
  ResponseBody page(int status, [String body = '<html>Wi-Fi</html>']) =>
      ResponseBody.fromString(
        body,
        status,
        headers: {
          Headers.contentTypeHeader: ['text/html'],
        },
      );

  for (final status in [302, 401, 403, 404, 422, 429]) {
    test('веб-страница со статусом $status — это нет связи', () async {
      final events = SessionEvents();
      var closed = false;
      events.onUnauthorized.listen((_) => closed = true);
      final api = fakeApi(FakeAdapter((_) async => page(status)), events: events);
      await expectLater(api.delete('/x'), throwsA(isA<NetworkFailure>()));
      await pumpEventQueue();
      expect(closed, isFalse, reason: 'сессию закрывает только наш сервер');
    });
  }

  test('настоящий 401 сессию закрывает', () async {
    final events = SessionEvents();
    var closed = false;
    events.onUnauthorized.listen((_) => closed = true);
    final api = fakeApi(
      FakeAdapter((_) async => jsonResponse(401, {'message': 'x'})),
      events: events,
    );
    await expectLater(api.get('/x'), throwsA(isA<UnauthorizedFailure>()));
    await pumpEventQueue();
    expect(closed, isTrue);
  });

  test('пустой ответ на чтение — сбой, а не пустой список', () async {
    final api = fakeApi(FakeAdapter((_) async => page(200, '')));
    await expectLater(api.getBody('/orders/my'), throwsA(isA<NetworkFailure>()));
    await expectLater(api.get('/orders/1'), throwsA(isA<NetworkFailure>()));
    // Удаление отвечает 204 без тела, и это успех.
    await api.delete('/specialist/services/1');
  });

  test('ответ не той формы — ошибка с повтором, а не вечная загрузка', () async {
    final api = fakeApi(
      FakeAdapter((_) async => jsonResponse(200, {'data': {'title': 'x'}})),
    );
    final orders = RemoteOrdersRepository(api, RemoteCatalogRepository(api));
    await expectLater(orders.byId('1'), throwsA(isA<ServerFailure>()));
    final broken = fakeApi(
      FakeAdapter((_) async => jsonResponse(200, {'data': 'x'})),
    );
    await expectLater(
      RemoteVerificationRepository(broken).socials(),
      throwsA(isA<ServerFailure>()),
    );
  });

  test('один испорченный элемент не прячет остальные', () {
    final items = jsonItems([
      {'id': 'a'},
      {'id': 5},
    ], (json) => json['id'] as String);
    expect(items, ['a']);
    expect(
      () => jsonItems([
        {'id': 5},
      ], (json) => json['id'] as String),
      throwsA(isA<ServerFailure>()),
    );
  });
}
