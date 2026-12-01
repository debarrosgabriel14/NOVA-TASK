import 'package:material_ui/material_ui.dart';

import 'browser_view_native.dart'
    if (dart.library.js_interop) 'browser_view_web.dart';

class BrowserTool extends StatefulWidget {
  const BrowserTool({super.key});
  @override
  State<BrowserTool> createState() => _BrowserState();
}

class _BrowserState extends State<BrowserTool> {
  final input = TextEditingController();
  final pages = <Uri>[];
  int index = -1;
  String? error;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void go() {
    var s = input.text.trim();
    if (!s.contains('://')) s = 'https://$s';
    final u = Uri.tryParse(s);
    if (u == null ||
        u.scheme != 'https' ||
        u.host.isEmpty ||
        u.userInfo.isNotEmpty) {
      setState(() => error = 'Informe um endereço HTTPS.');
      return;
    }
    setState(() {
      error = null;
      pages.removeRange(index + 1, pages.length);
      pages.add(u);
      index++;
      input.text = u.toString();
    });
  }

  void move(int delta) => setState(() {
    index += delta;
    input.text = pages[index].toString();
  });
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          IconButton(
            tooltip: 'Endereço anterior',
            onPressed: index > 0 ? () => move(-1) : null,
            icon: const Icon(Icons.arrow_back),
          ),
          IconButton(
            tooltip: 'Próximo endereço',
            onPressed: index + 1 < pages.length ? () => move(1) : null,
            icon: const Icon(Icons.arrow_forward),
          ),
          Expanded(
            child: TextField(
              controller: input,
              onSubmitted: (_) => go(),
              decoration: const InputDecoration(hintText: 'https://…'),
            ),
          ),
          IconButton(
            tooltip: 'Abrir endereço',
            onPressed: go,
            icon: const Icon(Icons.arrow_circle_right_outlined),
          ),
        ],
      ),
      Expanded(
        child: index < 0
            ? ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  Text(
                    error ?? 'Digite o endereço da página que deseja abrir. Na Web, alguns sites bloqueiam a exibição interna. No desktop nativo, as páginas abrem em modo leitura.',
                  ),
                ],
              )
            : error != null
            ? Text(error!)
            : browserView(pages[index]),
      ),
    ],
  );
}
