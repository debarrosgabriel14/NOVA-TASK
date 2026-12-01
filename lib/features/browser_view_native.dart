import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;

Widget browserView(Uri url) =>
    [TargetPlatform.android, TargetPlatform.iOS].contains(defaultTargetPlatform)
    ? _Mobile(url, key: ValueKey(url))
    : _Reader(url, key: ValueKey(url));

class _Mobile extends StatefulWidget {
  const _Mobile(this.url, {super.key});
  final Uri url;
  @override
  State<_Mobile> createState() => _MobileState();
}

class _MobileState extends State<_Mobile> {
  late final WebViewController controller;
  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (req) => Uri.tryParse(req.url)?.scheme == 'https'
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
        ),
      )
      ..loadRequest(widget.url);
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: controller);
}

class _Reader extends StatefulWidget {
  const _Reader(this.url, {super.key});
  final Uri url;
  @override
  State<_Reader> createState() => _ReaderState();
}

class _ReaderState extends State<_Reader> {
  late final http.Client client = http.Client();
  late final Future<String> result = fetch();
  @override
  void dispose() {
    client.close();
    super.dispose();
  }

  Future<String> fetch() async {
    final r = await client
        .send(http.Request('GET', widget.url)..followRedirects = false)
        .timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) throw const FormatException();
    final bytes = <int>[];
    await for (final b in r.stream.timeout(const Duration(seconds: 15))) {
      if (bytes.length + b.length > 1500000) throw const FormatException();
      bytes.addAll(b);
    }
    final doc = html.parse(bytes);
    for (final e in doc.querySelectorAll('script,style,nav,footer')) {
      e.remove();
    }
    return (doc.body?.text ?? '').replaceAll(RegExp(r'[ \t]+'), ' ').trim();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: result,
    builder: (c, s) => SingleChildScrollView(
      child: SelectableText(
        s.hasError
            ? 'Página indisponível no leitor de texto.'
            : s.data ?? 'Carregando…',
      ),
    ),
  );
}
