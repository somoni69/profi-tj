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

/// HTTP 402 — недостаточно средств на кошельке.
class InsufficientBalanceFailure extends Failure {
  const InsufficientBalanceFailure();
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
  const ServerFailure({this.statusCode, this.message, this.requestId});

  final int? statusCode;
  final String? message;

  /// Идентификатор запроса из ответа сервера (`X-Request-Id` / `request_id`).
  /// Показывается пользователю, чтобы он назвал его в поддержке: по нему
  /// запрос находится в логах (docs/api-contract.md, §Наблюдаемость).
  final String? requestId;
}

class UnknownFailure extends Failure {
  const UnknownFailure();
}

extension FailureMessage on Failure {
  String localized(AppL10n l10n) => switch (this) {
        NetworkFailure() => l10n.errorNetwork,
        UnauthorizedFailure() => l10n.errorUnauthorized,
        InsufficientBalanceFailure() => l10n.errorInsufficientBalance,
        ValidationFailure(:final fieldError, :final message) =>
          fieldError ??
              (message != null && message.trim().isNotEmpty
                  ? message.trim()
                  : null) ??
              l10n.errorValidation,
        RateLimitFailure(:final retryAfterSeconds) => switch (retryAfterSeconds) {
          <= 60 => l10n.errorRateLimit,
          < 3600 => l10n.errorRateLimitMinutes((retryAfterSeconds + 59) ~/ 60),
          _ => l10n.errorRateLimitHours((retryAfterSeconds + 3599) ~/ 3600),
        },
        NotFoundFailure() => l10n.errorNotFound,
        ChatNotOpenFailure() => l10n.chatOpensAfterBid,
        ForbiddenFailure(:final message) =>
          (message != null && message.trim().isNotEmpty)
              ? message.trim()
              : l10n.errorForbidden,
        ConflictFailure(:final message) =>
          (message != null && message.trim().isNotEmpty)
              ? message.trim()
              : l10n.errorConflict,
        ServerFailure(:final message, :final requestId) => [
          message ?? l10n.errorUnknown,
          if (requestId != null && requestId.trim().isNotEmpty)
            l10n.errorRequestId(requestId.trim()),
        ].join(' '),
        UnknownFailure() => l10n.errorUnknown,
      };
}