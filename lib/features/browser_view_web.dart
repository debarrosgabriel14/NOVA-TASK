import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

Widget browserView(Uri url) => HtmlElementView.fromTagName(
  key: ValueKey(url.toString()),
  tagName: 'iframe',
  onElementCreated: (element) {
    final frame = element as web.HTMLIFrameElement;
    frame.setAttribute('sandbox', 'allow-scripts allow-forms');
    frame.referrerPolicy = 'no-referrer';
    frame.title = 'NOVA Browser';
    frame.style.border = '0';
    frame.style.width = '100%';
    frame.style.height = '100%';
    frame.src = url.toString();
  },
);
