import 'package:dio/dio.dart';

import '../error/app_exception.dart';

/// Converts Dio errors into the app's centralized exception types.
AppException mapDioException(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return RequestTimeoutException(
        'The request timed out.',
        cause: error,
      );
    case DioExceptionType.badResponse:
      final status = error.response?.statusCode;
      return ServerException(
        'The server responded with status ${status ?? 'unknown'}.',
        statusCode: status,
        cause: error,
      );
    case DioExceptionType.connectionError:
      return NetworkException(
        'Could not connect to the provider.',
        cause: error,
      );
    case DioExceptionType.badCertificate:
      return NetworkException(
        'The provider certificate is not valid.',
        cause: error,
      );
    case DioExceptionType.cancel:
      return NetworkException('The request was cancelled.', cause: error);
    case DioExceptionType.unknown:
      return NetworkException(
        'Network request failed: ${error.message ?? 'unknown error'}',
        cause: error,
      );
  }
}
