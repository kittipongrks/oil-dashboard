import 'package:dio/dio.dart';

/// Creates independent [Dio] instances for each API client.
///
/// Every provider gets its own client so that headers, timeouts and future
/// authentication can change without affecting the other providers.
class DioFactory {
  DioFactory._();

  static Dio create() {
    return Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
        headers: const {'Accept': 'text/html, application/xhtml+xml, */*'},
      ),
    );
  }
}
