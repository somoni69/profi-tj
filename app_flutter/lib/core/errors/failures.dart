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
}

class RateLimitFailure extends Failure {
  const RateLimitFailure({this.retryAfterSeconds = 60});

  final int retryAfterSeconds;
}

class NotFoundFailure extends Failure {
  const NotFoundFailure();
}

class ServerFailure extends Failure {
  const ServerFailure({this.statusCode, this.message});

  final int? statusCode;
  final String? message;
}

class UnknownFailure extends Failure {
  const UnknownFailure();
}

extension FailureMessage on Failure {
  String localized(AppL10n l10n) => switch (this) {
        NetworkFailure() => l10n.errorNetwork,
        UnauthorizedFailure() => l10n.errorUnauthorized,
        InsufficientBalanceFailure() => l10n.errorInsufficientBalance,
        ValidationFailure(:final message) => message ?? l10n.errorValidation,
        RateLimitFailure() => l10n.errorRateLimit,
        NotFoundFailure() => l10n.errorNotFound,
        ServerFailure(:final message) => message ?? l10n.errorUnknown,
        UnknownFailure() => l10n.errorUnknown,
      };
}