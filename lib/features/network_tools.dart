import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../core/nova_store.dart';

enum ServiceMode { ai, translate, connect }

Uri endpoint(String text, {bool loopback = false}) {
  final u = Uri.tryParse(text.trim());
  if (u == null ||
      u.host.isEmpty ||
      u.userInfo.isNotEmpty ||
      u.fragment.isNotEmpty ||
      !(u.scheme == 'https' ||
          loopback &&
              u.scheme == 'http' &&
              ['localhost', '127.0.0.1'].contains(u.host))) {
    throw const FormatException('Use um endereço HTTPS válido.');
  }
  return u;
}

const phrasebook = [
  ['Olá', 'Hello', 'Hola'],
  ['Obrigado', 'Thank you', 'Gracias'],
  ['Bom dia', 'Good morning', 'Buenos días'],
  ['Boa noite', 'Good night', 'Buenas noches'],
  ['Por favor', 'Please', 'Por favor'],
  ['Até amanhã', 'See you tomorrow', 'Hasta mañana'],
  ['Preciso de ajuda', 'I need help', 'Necesito ayuda'],
  [
    'Onde fica a biblioteca?',
    'Where is the library?',
    '¿Dónde está la biblioteca?',
  ],
  ['Não entendi', 'I did not understand', 'No entendí'],
  ['Tarefa', 'Task', 'Tarea'],
  ['Reunião', 'Meeting', 'Reunión'],
  ['Hoje', 'Today', 'Hoy'],
  ['Amanhã', 'Tomorrow', 'Mañana'],
  ['Estudo', 'Study', 'Estudio'],
  ['Calendário', 'Calendar', 'Calendario'],
];

class NetworkTool extends StatefulWidget {
  const NetworkTool(this.mode, this.store, {super.key});
  final ServiceMode mode;
  final NovaStore store;
  @override
  State<NetworkTool> createState() => _NetworkState();
}

class _NetworkState extends State<NetworkTool> {
  final prompt = TextEditingController(),
      address = TextEditingController(),
      secret = TextEditingController(),
      model = TextEditingController(text: 'gemma3:1b');
  final client = http.Client();
  String result = '', revision = '', revisionUrl = '';
  bool busy = false;
  int from = 0, to = 1;
  @override
  void initState() {
    super.initState();
    if (widget.mode == ServiceMode.ai) {
      address.text = 'http://localhost:11434/api/generate';
    }
  }

  @override
  void dispose() {
    for (final c in [prompt, address, secret, model]) {
      c.dispose();
    }
    client.close();
    super.dispose();
  }

  Future<http.StreamedResponse> send(
    String method,
    Uri url, {
    Map<String, String>? headers,
    String? body,
  }) async {
    final req = http.Request(method, url)..followRedirects = false;
    if (headers != null) req.headers.addAll(headers);
    if (body != null) req.body = body;
    return client.send(req).timeout(const Duration(seconds: 60));
  }

  Future<String> read(http.StreamedResponse r) async {
    if (r.statusCode < 200 || r.statusCode >= 300) {
      await r.stream.listen((_) {}).cancel();
      throw FormatException(
        r.statusCode == 412
            ? 'Conflito: a cópia remota mudou ou já existe. Receba-a antes de enviar.'
            : 'Servidor respondeu HTTP ${r.statusCode}.',
      );
    }
    final bytes = <int>[];
    await for (final chunk in r.stream.timeout(const Duration(seconds: 60))) {
      if (bytes.length + chunk.length > 8000000) {
        throw const FormatException('Resposta muito grande.');
      }
      bytes.addAll(chunk);
    }
    return utf8.decode(bytes);
  }

  Future<void> run(String action) async {
    if (busy) return;
    setState(() {
      busy = true;
      result = '';
    });
    try {
      if (widget.mode == ServiceMode.translate && action == 'offline') {
        final hits = phrasebook.where(
          (p) => p[from].toLowerCase() == prompt.text.trim().toLowerCase(),
        );
        result = hits.isEmpty
            ? 'Expressão fora do guia offline. Escolha um exemplo ou configure um servidor LibreTranslate.'
            : hits.first[to];
      } else {
        final uri = endpoint(
          address.text,
          loopback: widget.mode == ServiceMode.ai,
        );
        if (widget.mode == ServiceMode.connect) {
          final token = secret.text.trim();
          final headers = <String, String>{
            if (token.isNotEmpty) 'Authorization': 'Bearer $token',
          };
          if (action == 'send') {
            final match = revisionUrl == uri.toString() && revision.isNotEmpty;
            final r = await send(
              'PUT',
              uri,
              headers: {
                ...headers,
                'Content-Type': 'application/json',
                if (match) 'If-Match': revision,
                if (!match) 'If-None-Match': '*',
              },
              body: widget.store.exportBackup(),
            );
            await read(r);
            revision = r.headers['etag'] ?? '';
            revisionUrl = uri.toString();
            result = 'Cópia enviada. No outro dispositivo, use Receber.';
          } else {
            final before = widget.store.exportBackup();
            final r = await send('GET', uri, headers: headers);
            final data = await read(r);
            final tag = r.headers['etag'];
            if (tag == null || tag.startsWith('W/')) {
              throw const FormatException(
                'O servidor precisa expor um ETag forte.',
              );
            }
            if (!mounted) return;
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Substituir os dados locais?'),
                content: const Text(
                  'Tarefas, notas, arquivos, calendário e foco serão substituídos pela cópia remota. Você pode cancelar e guardar um backup antes.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Receber cópia'),
                  ),
                ],
              ),
            );
            if (ok != true) {
              result = 'Recebimento cancelado.';
            } else if (before != widget.store.exportBackup()) {
              result = 'Os dados locais mudaram durante a operação. Receba novamente.';
            } else {
              await widget.store.importBackup(data);
              revision = tag;
              revisionUrl = uri.toString();
              result =
                  widget.store.storageError ??
                  'Cópia recebida e salva neste dispositivo.';
            }
          }
        } else {
          final ai = widget.mode == ServiceMode.ai;
          if (prompt.text.trim().isEmpty) {
            throw const FormatException('Digite um texto.');
          }
          if (ai && model.text.trim().isEmpty) {
            throw const FormatException(
              'Informe um modelo instalado no Ollama.',
            );
          }
          const langs = ['pt', 'en', 'es'];
          final payload = ai
              ? {
                  'model': model.text.trim(),
                  'prompt': prompt.text,
                  'stream': false,
                }
              : {
                  'q': prompt.text,
                  'source': langs[from],
                  'target': langs[to],
                  'format': 'text',
                };
          final r = await send(
            'POST',
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          );
          final data = jsonDecode(await read(r));
          final answer = data is Map
              ? data[ai ? 'response' : 'translatedText']
              : null;
          if (answer is! String || answer.trim().isEmpty) {
            throw const FormatException('Resposta incompatível.');
          }
          result = answer;
        }
      }
    } on FormatException catch (e) {
      result = e.message.toString();
    } catch (_) {
      result = 'Não foi possível conectar. Confira endereço, acesso, rede e permissões CORS do servidor.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ai = widget.mode == ServiceMode.ai,
        sync = widget.mode == ServiceMode.connect;
    const langs = ['Português', 'Inglês', 'Espanhol'];
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          ai
              ? 'Consultar modelo Ollama'
              : sync
              ? 'Sincronizar sob demanda'
              : 'Traduzir texto',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (!ai && !sync) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final source in [true, false])
                DropdownButton<int>(
                  isExpanded: true,
                  value: source ? from : to,
                  items: [
                    for (var i = 0; i < 3; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text('${source ? 'De' : 'Para'}: ${langs[i]}'),
                      ),
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          if (source) {
                            from = v!;
                          } else {
                            to = v!;
                          }
                          result = '';
                        }),
                ),
            ],
          ),
          DropdownButton<String>(
            isExpanded: true,
            hint: const Text('Exemplos do guia offline'),
            items: [
              for (final row in phrasebook)
                DropdownMenuItem(value: row[from], child: Text(row[from])),
            ],
            onChanged: busy ? null : (v) => setState(() => prompt.text = v!),
          ),
        ],
        if (!sync)
          TextField(
            controller: prompt,
            maxLines: 3,
            maxLength: 4000,
            decoration: InputDecoration(
              labelText: ai ? 'Pergunta ao modelo' : 'Texto a traduzir',
            ),
          ),
        if (!ai && !sync)
          TextButton(
            onPressed: busy ? null : () => run('offline'),
            child: const Text('Traduzir com o guia offline'),
          ),
        Text(
          sync
              ? 'Informe a URL privada de um arquivo HTTPS com GET, PUT condicional e ETag. Enviar transfere o backup completo.'
              : ai
              ? 'Envie apenas a pergunta para um modelo que você configurou. localhost aponta para este dispositivo.'
              : 'Para traduzir texto livre, informe a URL /translate de um servidor LibreTranslate compatível. Apenas o texto digitado será enviado.',
        ),
        TextField(
          controller: address,
          enabled: !busy,
          decoration: InputDecoration(
            labelText: sync
                ? 'URL do arquivo de sincronização'
                : 'Endpoint do servidor',
          ),
        ),
        if (ai)
          TextField(
            controller: model,
            decoration: const InputDecoration(labelText: 'Modelo instalado'),
          ),
        if (sync)
          TextField(
            controller: secret,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Token de acesso (opcional, só nesta janela)',
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            FilledButton(
              onPressed: busy ? null : () => run(sync ? 'send' : 'online'),
              child: Text(
                sync
                    ? 'Enviar cópia'
                    : ai
                    ? 'Enviar ao modelo'
                    : 'Traduzir no servidor',
              ),
            ),
            if (sync)
              OutlinedButton(
                onPressed: busy ? null : () => run('receive'),
                child: const Text('Receber cópia'),
              ),
          ],
        ),
        if (busy) const LinearProgressIndicator(),
        if (result.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SelectableText(result),
          ),
      ],
    );
  }
}
