import '../l10n/gen/app_localizations.dart';

/// Типизированные ошибки приложения (исключения уровня данных).
sealed class Failure implements Exception {
  const Failure();
}

class NetworkFailure extends Failure {
  const NetworkFailure();
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure();
}

/// HTTP 402 — устаревший код оплаты (во временном бесплатном режиме сервер его
/// не возвращает; класс оставлен для совместимости с клиентом и тестами).
class PaymentRequiredFailure extends Failure {
  const PaymentRequiredFailure();
}

class ValidationFailure extends Failure {
  const ValidationFailure({this.message, this.errors = const {}});

  final String? message;
  final Map<String, List<String>> errors;

  /// Первая непустая строка из `errors` Laravel 422. `message` у Laravel
  /// часто английский («The given data was invalid.»), а текст для
  /// пользователя лежит в карте полей.
  String? get fieldError {
    for (final messages in errors.values) {
      for (final raw in messages) {
        final text = raw.trim();
        if (text.isNotEmpty) return text;
      }
    }
    return null;
  }
}

class RateLimitFailure extends Failure {
  const RateLimitFailure({this.retryAfterSeconds = 60});

  final int retryAfterSeconds;
}

class NotFoundFailure extends Failure {
  const NotFoundFailure();
}

/// HTTP 403 — доступ запрещён (например, заблокированный аккаунт).
///
/// Отдельный тип, а не [ServerFailure]: «аккаунт заблокирован» и «500» —
/// разные ситуации, и пользователю нужен текст сервера, а не «ошибка
/// сервера».
class ForbiddenFailure extends Failure {
  const ForbiddenFailure({this.message, this.accountBlocked = false});

  final String? message;

  /// Сервер прислал `errors.code = account_blocked`: сессию надо сбросить.
  final bool accountBlocked;
}

/// HTTP 409 — конфликт состояния (например, действие уже выполнено).
class ConflictFailure extends Failure {
  const ConflictFailure({this.message});

  final String? message;
}

/// Чата с мастером ещё нет: сервер создаёт тред после отклика.
class ChatNotOpenFailure extends Failure {
  const ChatNotOpenFailure();
}

class ServerFailure extends Failure {
  const ServerFailure({
    this.statusCode,
    this.message,
    this.requestId,
    this.otpUnavailable = false,
  });

  final int? statusCode;
  final String? message;

  /// Идентификатор запроса из ответа сервера (`X-Request-Id` / `request_id`).
  /// Показывается пользователю, чтобы он назвал его в поддержке: по нему
  /// запрос находится в логах (docs/api-contract.md, §Наблюдаемость).
  final String? requestId;

  /// 503 с `errors.code = otp_unavailable`: код входа отправить нечем.
  final bool otpUnavailable;
}

/// Галерея или камера не открылись (нет разрешения, нет приложения).
class PhotoPickFailure extends Failure {
  const PhotoPickFailure({this.code = ''});

  /// Код плагина: `camera_access_denied`, `photo_access_denied` и другие.
  final String code;
}

/// Снимка больше нет на телефоне: система очистила временную папку.
class PhotoLostFailure extends Failure {
  const PhotoLostFailure();
}

class UnknownFailure extends Failure {
  const UnknownFailure();
}

/// Текст сервера, который можно показать человеку. Сообщения API — на
/// русском; английские («Server Error», «This action is unauthorized.»)
/// приходят от самого фреймворка и пользователю ничего не говорят.
String? _readable(String? message) {
  final text = message?.trim() ?? '';
  return RegExp('[а-яёА-ЯЁ]').hasMatch(text) ? text : null;
}

extension FailureMessage on Failure {
  String localized(AppL10n l10n) => switch (this) {
        NetworkFailure() => l10n.errorNetwork,
        UnauthorizedFailure() => l10n.errorUnauthorized,
        PaymentRequiredFailure() => l10n.errorPaymentRequired,
        ValidationFailure(:final fieldError, :final message) =>
          _readable(fieldError) ?? _readable(message) ?? l10n.errorValidation,
        RateLimitFailure(:final retryAfterSeconds) => switch (retryAfterSeconds) {
          <= 60 => l10n.errorRateLimit,
          < 3600 => l10n.errorRateLimitMinutes((retryAfterSeconds + 59) ~/ 60),
          _ => l10n.errorRateLimitHours((retryAfterSeconds + 3599) ~/ 3600),
        },
        NotFoundFailure() => l10n.errorNotFound,
        ChatNotOpenFailure() => l10n.chatOpensAfterBid,
        ForbiddenFailure(accountBlocked: true) => l10n.errorAccountBlocked,
        ForbiddenFailure(:final message) =>
          _readable(message) ?? l10n.errorForbidden,
        ConflictFailure(:final message) =>
          _readable(message) ?? l10n.errorConflict,
        PhotoPickFailure(:final code) =>
          code.startsWith('camera_access')
              ? l10n.cameraAccessDenied
              : code.startsWith('photo_access')
              ? l10n.photoAccessDenied
              : l10n.errorPhotoPick,
        PhotoLostFailure() => l10n.photosLost,
        // Код запроса здесь не нужен: причина известна и не в запросе.
        ServerFailure(otpUnavailable: true) => l10n.errorOtpUnavailable,
        ServerFailure(:final statusCode, :final message, :final requestId) => [
          _readable(message) ??
              (message != null || const [502, 503, 504].contains(statusCode)
                  ? l10n.errorServer
                  : l10n.errorUnknown),
          if (requestId != null && requestId.trim().isNotEmpty)
            l10n.errorRequestId(requestId.trim()),
        ].join(' '),
        UnknownFailure() => l10n.errorUnknown,
      };
}