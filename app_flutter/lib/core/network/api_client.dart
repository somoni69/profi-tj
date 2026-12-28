import 'package:dio/dio.dart';

import '../errors/failures.dart';
import 'session_events.dart';
import 'token_storage.dart';

/// Dio-клиент API Profi TJ. Контракт: docs/api-contract.md, база {API}/api/v1.
class ApiClient {
  ApiClient({
    required String baseUrl,
    required TokenStorage tokenStorage,
    required LocaleProvider localeProvider,
    required SessionEvents events,
    Dio? dio,
  }) : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: '${baseUrl.replaceAll(RegExp(r'/+$'), '')}/api/v1',
              connectTimeout: const Duration(seconds: 15),
              // Без него отправка на оборванной сети висела бы вечно.
              sendTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 20),
              headers: {'Accept': 'application/json'},
              responseType: ResponseType.json,
            )) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await tokenStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          options.headers['Accept-Language'] = localeProvider.locale;
          handler.next(options);
        },
        onError: (error, handler) async {
          final failure = mapDioException(error);
          if (failure is UnauthorizedFailure ||
              (failure is ForbiddenFailure && failure.accountBlocked)) {
            // Поздний отказ по токену, которого уже нет (вышли и вошли снова),
            // не должен закрывать новую сессию. Запрос без токена — тоже: его
            // отправил ещё гость, а войти успели, пока шёл ответ.
            final sent = error.requestOptions.headers['Authorization'];
            final current = await tokenStorage.readToken();
            final stale =
                current != null &&
                current.isNotEmpty &&
                sent != 'Bearer $current';
            if (!stale) {
              events.emitUnauthorized(blocked: failure is ForbiddenFailure);
            }
          }
          handler.reject(
            DioException(
              requestOptions: error.requestOptions,
              response: error.response,
              type: error.type,
              error: failure,
            ),
          );
        },
      ),
    );
  }

  final Dio _dio;

  /// Фото на мобильном интернете уходят дольше обычного запроса.
  static const _uploadTimeout = Duration(minutes: 3);
  static const _uploadResponseTimeout = Duration(seconds: 60);

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _run(() => _get(path, query), read: true);

  /// После простоя первое соединение часто оказывается уже закрытым. Чтение
  /// безопасно повторить один раз; POST, PATCH и DELETE сами не повторяются:
  /// сервер мог их выполнить.
  Future<Response<dynamic>> _get(
    String path,
    Map<String, dynamic>? query,
  ) async {
    try {
      return await _dio.get<dynamic>(path, queryParameters: query);
    } on DioException catch (e) {
      final dropped =
          e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.unknown && e.response == null;
      if (!dropped) rethrow;
      return _dio.get<dynamic>(path, queryParameters: query);
    }
  }

  /// GET с полным телом ответа (data + meta/links) — для пагинации.
  Future<Map<String, dynamic>> getBody(String path, {Map<String, dynamic>? query}) async {
    try {
      final response = await _get(path, query);
      final body = _json(response.data, read: true);
      return body is Map<String, dynamic> ? body : {'data': body};
    } on DioException catch (e) {
      final error = e.error;
      if (error is Failure) throw error;
      throw mapDioException(e);
    }
  }

  /// POST. [headers] — дополнительные заголовки запроса (например,
  /// `Idempotency-Key` для денежных операций, docs/api-contract.md).
  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) =>
      _run(() => _dio.post<dynamic>(
            path,
            data: body,
            options: headers == null || headers.isEmpty
                ? null
                : Options(headers: headers),
          ));

  Future<dynamic> patch(String path, {Object? body}) =>
      _run(() => _dio.patch<dynamic>(path, data: body));

  Future<dynamic> put(String path, {Object? body}) =>
      _run(() => _dio.put<dynamic>(path, data: body));

  Future<dynamic> delete(String path) => _run(() => _dio.delete<dynamic>(path));

  /// POST multipart. [headers] — дополнительные заголовки запроса
  /// (например, `Idempotency-Key` для создания заказа с фото).
  Future<dynamic> postMultipart(
    String path,
    FormData form, {
    Map<String, String>? headers,
  }) =>
      _run(() => _dio.post<dynamic>(
            path,
            data: form,
            options: Options(
              headers: headers,
              sendTimeout: _uploadTimeout,
              receiveTimeout: _uploadResponseTimeout,
            ),
          ));

  Future<dynamic> _run(
    Future<Response<dynamic>> Function() request, {
    bool read = false,
  }) async {
    try {
      final response = await request();
      return _unwrap(_json(response.data, read: read));
    } on DioException catch (e) {
      final error = e.error;
      if (error is Failure) throw error;
      throw mapDioException(e);
    }
  }

  /// Страница входа в Wi-Fi и заглушка провайдера отвечают 200 с HTML. Это не
  /// ответ API: связи с сервером нет. Пустой ответ на чтение — тоже: иначе
  /// список показался бы пустым, а не незагруженным.
  dynamic _json(dynamic body, {bool read = false}) {
    if (_isPage(body)) throw const NetworkFailure();
    if (read && (body == null || body == '')) throw const NetworkFailure();
    return body;
  }

  /// Laravel API Resources: успех — ресурс/коллекция в поле `data`.
  dynamic _unwrap(dynamic body) {
    if (body is Map<String, dynamic> && body.containsKey('data')) {
      return body['data'];
    }
    return body;
  }
}

/// Веб-страница вместо JSON.
bool _isPage(dynamic body) => body is String && body.trim().isNotEmpty;

Failure mapDioException(DioException e) {
  final response = e.response;
  final status = response?.statusCode;
  final body = response?.data;
  // Отказ с веб-страницей или переадресация — это Wi-Fi или прокси, а не наш
  // сервер. Верить такому 401 нельзя (он закрыл бы сессию), и 404 тоже (он
  // значит «уже удалено»).
  if (status != null &&
      status < 500 &&
      (_isPage(body) || status >= 300 && status < 400)) {
    return const NetworkFailure();
  }
  String? message;
  if (body is Map<String, dynamic> && body['message'] is String) {
    message = body['message'] as String;
  }
  switch (status) {
    case 401:
      return const UnauthorizedFailure();
    case 402:
      return const InsufficientBalanceFailure();
    case 403:
      // Текст сервера важнее общего «доступ запрещён». Код account_blocked
      // отдельно: это не «нет прав», а сессия, которую надо закрыть.
      return ForbiddenFailure(
        message: message,
        accountBlocked: _hasErrorCode(body, 'account_blocked'),
      );
    case 404:
      return const NotFoundFailure();
    case 409:
      // Конфликт состояния: действие уже выполнено (например, заказ уже
      // отменён). Серверный текст объясняет, что именно произошло.
      return ConflictFailure(message: message);
    case 422:
      final errors = <String, List<String>>{};
      if (body is Map<String, dynamic> && body['errors'] is Map) {
        (body['errors'] as Map).forEach((key, value) {
          errors['$key'] = (value is List ? value : [value]).map((e) => '$e').toList();
        });
      }
      return ValidationFailure(message: message, errors: errors);
    case 429:
      return RateLimitFailure(retryAfterSeconds: _retryAfterSeconds(response));
  }
  if (e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.connectionError ||
      e.type == DioExceptionType.unknown && response == null) {
    return const NetworkFailure();
  }
  if (status != null && status >= 500) {
    return ServerFailure(
      statusCode: status,
      message: message,
      requestId: _requestId(body, response),
      otpUnavailable: _hasErrorCode(body, 'otp_unavailable'),
    );
  }
  return ServerFailure(statusCode: status, message: message);
}

/// Идентификатор запроса из ответа сервера: сначала тело (`request_id`),
/// потом заголовок `X-Request-Id`. Нужен, чтобы показать пользователю код,
/// по которому поддержка найдёт запрос в логах.
String? _requestId(dynamic body, Response<dynamic>? response) {
  if (body is Map) {
    final value = body['request_id'];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }

  final header = response?.headers.value('x-request-id');
  if (header != null && header.trim().isNotEmpty) return header.trim();

  return null;
}

/// Машинный код ошибки из `errors.code` (docs/api-contract.md).
bool _hasErrorCode(dynamic body, String expected) {
  if (body is! Map) return false;
  final errors = body['errors'];
  if (errors is! Map) return false;
  final code = errors['code'];
  if (code == expected) return true;
  if (code is List) return code.map((item) => '$item').contains(expected);
  return false;
}

/// `Retry-After` из ответа 429 (секунды, RFC 9110).
///
/// Сервер сам сообщает, когда можно повторить запрос; без заголовка или при
/// неразборчивом значении остаётся дефолт 60 с — иначе таймер повторной
/// отправки кода был бы неверным (аудит: заголовок не читался вовсе).
int _retryAfterSeconds(Response<dynamic>? response) {
  final values = response?.headers['retry-after'];
  if (values == null || values.isEmpty) return 60;
  final seconds = int.tryParse(values.first.trim());
  if (seconds == null || seconds < 0) return 60;
  return seconds;
}