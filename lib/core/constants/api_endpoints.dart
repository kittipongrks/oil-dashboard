/// Public endpoints used by the app.
///
/// The app uses one data source: the Kapook Gas Price page, which lists
/// current retail prices for every Thai fuel brand on one HTML page.
class ApiEndpoints {
  ApiEndpoints._();

  // ---------------------------------------------------------------------------
  // Kapook Gas Price — public HTML page (http redirects to https).
  // Page: https://gasprice.kapook.com/
  // Each brand is a section with id `brand-<section>`, for example
  // `#brand-ptt`, `#brand-bcp`, `#brand-shell`.
  // ---------------------------------------------------------------------------
  static const String kapookGasPrice =
      'http://gasprice.kapook.com/gasprice.php';
  static const String kapookBaseUrl = 'https://gasprice.kapook.com/';

  // ---------------------------------------------------------------------------
  // Web only: the Kapook page sends no CORS header, so a browser cannot read
  // it directly. `tool/kapook_proxy.dart` is a local helper that fetches the
  // page and adds `Access-Control-Allow-Origin: *`.
  //
  // Override the address with:
  //   flutter run -d chrome --dart-define=KAPOOK_PROXY_URL=http://127.0.0.1:8787/
  // ---------------------------------------------------------------------------
  static const String kapookWebProxyDefault = 'http://127.0.0.1:8787/';
  static const String kapookWebProxyUrl = String.fromEnvironment(
    'KAPOOK_PROXY_URL',
    defaultValue: kapookWebProxyDefault,
  );
}
