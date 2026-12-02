import 'package:material_ui/material_ui.dart';

import '../core/assistant_engine.dart';
import '../core/focus_controller.dart';
import '../core/nova_store.dart';
import 'feature_support.dart';

class AssistantTool extends StatefulWidget {
  const AssistantTool({
    required this.store,
    required this.focus,
    required this.onReply,
    this.service,
    super.key,
  });
  final NovaStore store;
  final FocusController focus;
  final void Function(AssistantReply) onReply;
  final AssistantService? service;
  @override
  State<AssistantTool> createState() => _AssistantToolState();
}

class _AssistantToolState extends State<AssistantTool> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _engine = AssistantEngine();
  bool _busy = false;
  final List<(bool, String)> _messages = [
    (
      false,
      'Olá! Posso abrir ferramentas, criar tarefas e notas, dividir janelas e iniciar seu foco.\n\nSou um assistente de comandos locais. Nesta aba, os comandos ficam no dispositivo. Para consultar um modelo configurado, use a aba Modelo IA.\n\nExperimente: tarefa Revisar meu projeto',
    ),
  ];

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _submit([String? suggestion]) async {
    if (_busy) return;
    final command = (suggestion ?? _input.text).trim();
    if (command.isEmpty) return;
    _input.clear();
    setState(() {
      _busy = true;
      _messages.add((true, command));
    });
    AssistantReply? reply;
    String message;
    try {
      reply = await (widget.service ?? _engine).execute(
        command,
        widget.store,
        widget.focus,
      );
      message = reply.message;
    } on FormatException catch (error) {
      message = error.message;
    } catch (_) {
      message = 'Não consegui executar esse comando. Digite ajuda para ver as opções disponíveis.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _messages.add((false, message));
      if (_messages.length > 101) _messages.removeRange(1, 3);
    });
    if (reply != null) widget.onReply(reply);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF3C9D7F),
              ),
            ),
            const SizedBox(width: 7),
            const Expanded(
              child: Text(
                      'Comandos locais · funciona offline',
                style: TextStyle(fontSize: 10, color: novaMuted),
              ),
            ),
            IconButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      if (_messages.length > 1) {
                        _messages.removeRange(1, _messages.length);
                      }
                    }),
              tooltip: 'Limpar conversa',
              icon: const Icon(Icons.restart_alt, size: 17),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
      SizedBox(
        height: 36,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            for (final item in const [
              ('ajuda', 'Ver comandos'),
              ('dividir notas e calculadora', 'Notas + calculadora'),
              ('foco 25', 'Focar 25 min'),
              ('abrir tarefas', 'Abrir tarefas'),
            ])
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ActionChip(
                  label: Text(item.$2, style: const TextStyle(fontSize: 10)),
                  onPressed: _busy ? null : () => _submit(item.$1),
                  visualDensity: VisualDensity.compact,
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 6),
      Expanded(
        child: ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.all(16),
          itemCount: _messages.length,
          itemBuilder: (context, index) {
            final message = _messages[index];
            return Align(
              alignment: message.$1
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Container(
                margin: EdgeInsets.only(
                  bottom: 12,
                  left: message.$1 ? 22 : 0,
                  right: message.$1 ? 0 : 14,
                ),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: message.$1 ? novaBlue : const Color(0xFFF3F5FA),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(14),
                    topRight: const Radius.circular(14),
                    bottomLeft: Radius.circular(message.$1 ? 14 : 3),
                    bottomRight: Radius.circular(message.$1 ? 3 : 14),
                  ),
                ),
                child: SelectableText(
                  message.$2,
                  style: TextStyle(
                    color: message.$1 ? Colors.white : novaInk,
                    fontSize: 12,
                    height: 1.55,
                  ),
                ),
              ),
            );
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _input,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Digite um comando...',
                  counterText: '',
                  isDense: true,
                ),
                onSubmitted: (_) => _submit(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _busy ? null : _submit,
              tooltip: 'Executar comando',
              icon: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.arrow_upward, size: 20),
            ),
          ],
        ),
      ),
    ],
  );
}
