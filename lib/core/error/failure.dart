/// Categories of errors that the UI can translate into a user message.
enum FailureType { network, timeout, server, parse, cache, unavailable, unknown }

/// A normalized, serializable error description.
///
/// Adapters and repositories convert exceptions into [Failure] objects so the
/// presentation layer never needs to know about Dio, XML or JSON details.
class Failure {
  const Failure({required this.type, required this.message});

  final FailureType type;
  final String message;

  factory Failure.fromException(Object error) {
    if (error is Failure) return error;
    if (error is AppExceptionLike) {
      return Failure(type: error.failureType, message: error.message);
    }
    return Failure(type: FailureType.unknown, message: error.toString());
  }

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'message': message,
  };

  factory Failure.fromJson(Map<String, dynamic> json) {
    final typeName = json['type']?.toString();
    final type = FailureType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => FailureType.unknown,
    );
    return Failure(type: type, message: json['message']?.toString() ?? '');
  }

  @override
  String toString() => 'Failure(${type.name}): $message';
}

/// Small interface implemented by `AppException` in `app_exception.dart`.
///
/// It lives here to keep [Failure] independent from the exception hierarchy.
abstract interface class AppExceptionLike implements Exception {
  String get message;
  FailureType get failureType;
}
