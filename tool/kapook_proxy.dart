// ignore_for_file: avoid_print
//
// Local CORS helper for Flutter web development only.
//
// The Kapook Gas Price page sends no `Access-Control-Allow-Origin` header, so
// a browser cannot read it. This small server fetches the page on your
// machine and adds the CORS header. Mobile builds do not need it.
//
// Run in a second terminal, then start the web app:
//
//   dart run tool/kapook_proxy.dart
//   flutter run -d chrome
//
// Optional port argument: `dart run tool/kapook_proxy.dart 9000`
// Then pass `--dart-define=KAPOOK_PROXY_URL=http://127.0.0.1:9000/` to Flutter.
//
// This script is a developer tool. It is not part of the app bundle.
import 'dart:async';
import 'dart:io';

const String _targetUrl = 'https://gasprice.kapook.com/';
const int _defaultPort = 8787;

Future<void> main(List<String> args) async {
  final port = args.isNotEmpty
      ? int.tryParse(args.first) ?? _defaultPort
      : _defaultPort;

  final HttpServer server;
  try {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  } on SocketException catch (error) {
    print('Cannot start the proxy on port $port: ${error.message}');
    exitCode = 1;
    return;
  }

  print('Kapook proxy running at http://127.0.0.1:$port/');
  print('Keep this window open while you use the web build.');
  print('Press Ctrl+C to stop.');

  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);

  await for (final request in server) {
    await _handle(request, client);
  }
}

Future<void> _handle(HttpRequest request, HttpClient client) async {
  final response = request.response;
  response.headers.set('Access-Control-Allow-Origin', '*');
  response.headers.set('Access-Control-Allow-Methods', 'GET, OPTIONS');
  response.headers.set('Access-Control-Allow-Headers', 'Content-Type, Accept');
  response.headers.set('Cache-Control', 'no-store');

  if (request.method == 'OPTIONS') {
    response.statusCode = HttpStatus.noContent;
    await response.close();
    return;
  }
  if (request.method != 'GET') {
    response.statusCode = HttpStatus.methodNotAllowed;
    response.write('Use GET.');
    await response.close();
    return;
  }

  final started = DateTime.now();
  try {
    final upstream = await client.getUrl(Uri.parse(_targetUrl));
    upstream.headers.set(
      HttpHeaders.userAgentHeader,
      'Mozilla/5.0 (Fuel Tracker Thailand local proxy)',
    );
    upstream.headers.set(HttpHeaders.acceptHeader, 'text/html');

    final upstreamResponse = await upstream.close();
    final bytes = await upstreamResponse.fold<List<int>>(
      <int>[],
      (buffer, chunk) => buffer..addAll(chunk),
    );

    response.statusCode = upstreamResponse.statusCode;
    response.headers.set(
      HttpHeaders.contentTypeHeader,
      'text/html; charset=utf-8',
    );
    response.add(bytes);
    await response.close();

    final ms = DateTime.now().difference(started).inMilliseconds;
    print(
      'GET / -> ${upstreamResponse.statusCode} '
      '${bytes.length} bytes in $ms ms',
    );
  } catch (error) {
    response.statusCode = HttpStatus.badGateway;
    response.headers.set(
      HttpHeaders.contentTypeHeader,
      'text/plain; charset=utf-8',
    );
    response.write('Cannot load $_targetUrl: $error');
    await response.close();
    print('GET / failed: $error');
  }
}
