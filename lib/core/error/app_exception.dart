import 'failure.dart';

/// Base class for all expected application errors.
class AppException implements AppExceptionLike {
  const AppException(
    this.message, {
    this.cause,
    this.failureType = FailureType.unknown,
  });

  @override
  final String message;
  final Object? cause;
  @override
  final FailureType failureType;

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkException extends AppException {
  const NetworkException(super.message, {super.cause})
    : super(failureType: FailureType.network);
}

class RequestTimeoutException extends AppException {
  const RequestTimeoutException(super.message, {super.cause})
    : super(failureType: FailureType.timeout);
}

class ServerException extends AppException {
  const ServerException(super.message, {this.statusCode, super.cause})
    : super(failureType: FailureType.server);

  final int? statusCode;
}

class ParseException extends AppException {
  const ParseException(super.message, {super.cause})
    : super(failureType: FailureType.parse);
}

class CacheException extends AppException {
  const CacheException(super.message, {super.cause})
    : super(failureType: FailureType.cache);
}

class AllProvidersUnavailableException extends AppException {
  const AllProvidersUnavailableException(super.message, {super.cause})
    : super(failureType: FailureType.unavailable);
}
