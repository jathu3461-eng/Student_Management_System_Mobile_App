/// Typed application exceptions for deterministic, recoverable error handling.
sealed class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}

class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'Your session expired. Please sign in again.',
  ]);
}

class InvalidCredentialsException extends AppException {
  const InvalidCredentialsException([
    super.message = 'Invalid email or password. Please try again.',
  ]);
}

class ForbiddenException extends AppException {
  const ForbiddenException([
    super.message = 'Access to another student record is denied.',
  ]);
}

class NetworkTimeoutException extends AppException {
  const NetworkTimeoutException([
    super.message = 'The request timed out. Please check your connection and retry.',
  ]);
}

class OfflineException extends AppException {
  const OfflineException([
    super.message = 'Unable to reach the server. You appear to be offline.',
  ]);
}

class ServerApiException extends AppException {
  const ServerApiException(super.message, {this.statusCode});
  final int? statusCode;
}
