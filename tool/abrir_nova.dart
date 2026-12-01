import 'dart:io';

/// Local launcher for the compiled Flutter Web distribution.
Future<void> main(List<String> args) async {
  final root = Directory.fromUri(
    File(Platform.resolvedExecutable).parent.uri.resolve('web/'),
  );
  final index = File.fromUri(root.uri.resolve('index.html'));
  if (!await index.exists()) {
    stderr.writeln('Extraia o pacote completo antes de abrir o NOVA Task.');
    exitCode = 1;
    return;
  }
  const port = 48673;
  final url = 'http://127.0.0.1:$port/';
  late final HttpServer server;
  try {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  } on SocketException {
    stderr.writeln(
      'A porta $port está ocupada. Se o NOVA já estiver aberto, volte à janela anterior.',
    );
    exitCode = 1;
    return;
  }
  // Serve only known files shipped in this bundle, without directory listings.
  final files = <String, File>{'/': index};
  await for (final entry in root.list(recursive: true, followLinks: false)) {
    if (entry is File) {
      final key = entry.absolute.path
          .substring(root.absolute.path.length)
          .replaceAll('\\', '/');
      files[key.startsWith('/') ? key : '/$key'] = entry;
    }
  }
  const types = {
    'html': 'text/html; charset=utf-8',
    'js': 'text/javascript',
    'mjs': 'text/javascript',
    'json': 'application/json',
    'wasm': 'application/wasm',
    'png': 'image/png',
    'svg': 'image/svg+xml',
    'woff2': 'font/woff2',
    'otf': 'font/otf',
    'ttf': 'font/ttf',
    'css': 'text/css',
  };
  stdout.writeln(
    'NOVA Task em $url — mantenha esta janela aberta durante o uso.',
  );
  if (!args.contains('--sem-navegador')) {
    await Process.run('rundll32.exe', ['url.dll,FileProtocolHandler', url]);
  }
  await for (final request in server) {
    try {
      final route = '/${request.uri.pathSegments.join('/')}';
      final file = files[route];
      if (file == null || !{'GET', 'HEAD'}.contains(request.method)) {
        request.response.statusCode = 404;
      } else {
        request.response.headers.set(
          'content-type',
          types[file.path.split('.').last] ?? 'application/octet-stream',
        );
        request.response.headers.set('cache-control', 'no-cache');
        if (request.method == 'GET') {
          await request.response.addStream(file.openRead());
        }
      }
      await request.response.close();
    } on IOException {
      // The browser may cancel a transfer on reload or tab close.
    } on FormatException {
      request.response.statusCode = 400;
      await request.response.close();
    }
  }
}
