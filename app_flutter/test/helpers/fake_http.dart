import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:profi_tj/core/network/api_client.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/core/network/token_storage.dart';

/// Тестовый HTTP-адаптер: отвечает заранее заданным JSON, запросы пишет
/// в [requests] — так проверяем путь/метод/параметры без сети.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    // Тело запроса читаем до ответа — так же, как это делает сервер. Иначе
    // multipart-файл остаётся открытым (Windows держит хендл) и временный
    // каталог с фото не удаляется.
    if (requestStream != null) {
      try {
        await requestStream.drain<void>();
      } catch (_) {
        // Тело не прочиталось — ответ всё равно отдаём.
      }
    }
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

/// ApiClient поверх [FakeAdapter] (без сети и без platform channels).
ApiClient fakeApi(FakeAdapter adapter, {SessionEvents? events}) {
  final dio = Dio(BaseOptions(
    baseUrl: 'https://api.profi.tj/api/v1',
    responseType: ResponseType.json,
  ));
  dio.httpClientAdapter = adapter;
  return ApiClient(
    baseUrl: 'https://api.profi.tj',
    tokenStorage: InMemoryTokenStorage(),
    localeProvider: LocaleProvider(),
    events: events ?? SessionEvents(),
    dio: dio,
  );
}
