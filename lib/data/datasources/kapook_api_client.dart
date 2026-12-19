import 'package:dio/dio.dart';

import '../../core/constants/api_endpoints.dart';
import '../../core/error/app_exception.dart';
import '../../core/network/error_mapper.dart';

/// True on Flutter web (JavaScript / WebAssembly), false on mobile and VM.
///
/// Uses the Dart environment constant directly so this file stays free of
/// Flutter imports and works with `dart run tool/live_api_check.dart`.
const bool _kIsWeb = bool.fromEnvironment('dart.library.js_util');

/// Low-level client for the Kapook Gas Price page.
///
/// The client only sends the request and returns the raw HTML. Parsing is done
/// by `KapookParser`, so the client stays independent from the domain layer.
class KapookApiClient {
  KapookApiClient(this._dio, {this._webProxyUrl});

  final Dio _dio;
  final String? _webProxyUrl;

  /// URL used for the request.
  ///
  /// Mobile and desktop use the Kapook page directly. Browsers block the page
  /// because Kapook sends no CORS header, so web builds go through the local
  /// helper `tool/kapook_proxy.dart`.
  String get requestUrl {
    if (_kIsWeb) {
      final custom = _webProxyUrl?.trim();
      if (custom != null && custom.isNotEmpty) return custom;
      return ApiEndpoints.kapookWebProxyUrl;
    }
    return ApiEndpoints.kapookGasPrice;
  }

  /// Downloads the public gas price page.
  ///
  /// `http://gasprice.kapook.com/gasprice.php` answers with a 301 redirect to
  /// `https://gasprice.kapook.com/gasprice.php` (which serves the page). Dio
  /// follows redirects by default.
  Future<String> fetchGasPricePage() async {
    try {
      final response = await _dio.get<String>(
        requestUrl,
        options: Options(
          responseType: ResponseType.plain,
          headers: const {'Accept': 'text/html,application/xhtml+xml'},
        ),
      );
      final data = response.data;
      if (data == null || data.trim().isEmpty) {
        throw const ParseException('Kapook returned an empty page.');
      }
      return data;
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }
}
