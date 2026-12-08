/// Base class for every exception this library throws.
class CoinLoreException implements Exception {
  /// Creates an exception with a [message] and an optional [cause].
  CoinLoreException(this.message, [this.cause]);

  /// What went wrong.
  final String message;

  /// The underlying error, if any.
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

/// The API could not be reached, or it did not answer in time
/// ([isTimeout]). Network errors are retried first.
class ConnectionException extends CoinLoreException {
  /// Creates a connection failure.
  ConnectionException(super.message, super.cause, {required this.isTimeout});

  /// Whether the request ran out of time.
  final bool isTimeout;
}

/// The API answered with an error status.
class ApiException extends CoinLoreException {
  /// Creates an API error.
  ApiException(this.statusCode, this.errorCode, String message, this.body)
      : super(errorCode == null ? '$statusCode: $message' : '$statusCode $errorCode: $message');

  /// The HTTP status, such as 404.
  final int statusCode;

  /// The API's error code, such as `coin_not_found`, or null.
  final String? errorCode;

  /// The raw response body.
  final String body;

  /// The exception class for [statusCode].
  static ApiException fromStatus(int status, String? code, String message, String body) => switch (status) {
        400 => InvalidParameterException(status, code, message, body),
        404 => NotFoundException(status, code, message, body),
        429 => RateLimitException(status, code, message, body),
        503 => DataUnavailableException(status, code, message, body),
        >= 500 => ServerException(status, code, message, body),
        _ => ApiException(status, code, message, body),
      };
}

/// HTTP 400: a parameter was missing or invalid.
class InvalidParameterException extends ApiException {
  /// Creates the exception.
  InvalidParameterException(super.statusCode, super.errorCode, super.message, super.body);
}

/// HTTP 404: the coin, exchange or sector does not exist, or it has no data
/// for this request (`technicals_not_available`, `forecast_not_available`).
/// Check [errorCode].
class NotFoundException extends ApiException {
  /// Creates the exception.
  NotFoundException(super.statusCode, super.errorCode, super.message, super.body);
}

/// HTTP 429: too many requests.
class RateLimitException extends ApiException {
  /// Creates the exception.
  RateLimitException(super.statusCode, super.errorCode, super.message, super.body);
}

/// HTTP 5xx: the API failed to answer the request.
class ServerException extends ApiException {
  /// Creates the exception.
  ServerException(super.statusCode, super.errorCode, super.message, super.body);
}

/// HTTP 503: the data is temporarily unavailable.
class DataUnavailableException extends ServerException {
  /// Creates the exception.
  DataUnavailableException(super.statusCode, super.errorCode, super.message, super.body);
}
