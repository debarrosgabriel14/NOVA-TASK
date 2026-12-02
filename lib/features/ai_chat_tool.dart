import 'package:material_ui/material_ui.dart';

import '../core/ai_client.dart';
import '../core/nova_store.dart';

class AiChatTool extends StatefulWidget {
  const AiChatTool(this.store, {super.key, this.client});
  final NovaStore store;
  final AiClient? client;
  @override
  State<AiChatTool> createState() => _AiChatState();
}

class _AiChatState extends State<AiChatTool> {
  late final AiClient service;
  final input = TextEditingController();
  final messages = <Map<String, String>>[];
  List<String> models = [];
  String model = '', status = 'Atualizando modelos…';
  bool busy = false, includeTasks = false, loadingModels = false;

  @override
  void initState() {
    super.initState();
    service = widget.client ?? AiClient();
    refresh();
  }

  @override
  void dispose() {
    service.close();
    input.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    setState(() => loadingModels = true);
    try {
      final found = await service.models();
      if (!mounted) return;
      setState(() {
        models = found;
        if (!models.contains(model)) model = models.firstOrNull ?? '';
        status = models.isEmpty
            ? 'Instale um modelo no Ollama do PC.'
            : 'Ollama conectado · ${models.length} modelo(s)';
      });
    } on FormatException catch (e) {
      if (mounted) setState(() => status = e.message.toString());
    } catch (_) {
      if (mounted) {
        setState(
          () => status = 'Servidor offline. A aba Comandos continua funcionando neste dispositivo.',
        );
      }
    } finally {
      if (mounted) setState(() => loadingModels = false);
    }
  }

  Future<void> submit() async {
    final text = input.text.trim();
    if (busy || text.isEmpty) return;
    setState(() {
      busy = true;
      status = 'Pensando no seu PC…';
    });
    final history = messages.map((m) => Map<String, String>.from(m)).toList();
    // Keep whole dialogue pairs and reserve room for the latest question.
    while (history.length > 16 ||
        history.fold<int>(0, (n, m) => n + m['content']!.length) > 24000) {
      history.removeRange(0, history.length >= 2 ? 2 : 1);
    }
    history.add({'role': 'user', 'content': text});
    var contextText = includeTasks
        ? widget.store.tasks
              .take(20)
              .map((t) => '${t.done ? "Concluída" : "Pendente"}: ${t.title}')
              .join('\n')
        : '';
    if (contextText.length > 4000) contextText = contextText.substring(0, 4000);
    try {
      final answer = await service.chat(
        history,
        model: model,
        context: contextText,
      );
      if (!mounted) return;
      setState(() {
        messages
          ..clear()
          ..addAll(history)
          ..add({'role': 'assistant', 'content': answer});
        input.clear();
        status = 'Resposta do Ollama · revise antes de usar';
      });
    } on FormatException catch (e) {
      if (mounted) setState(() => status = e.message.toString());
    } catch (_) {
      if (mounted) {
        setState(
          () => status = 'Sem resposta do servidor. Sua pergunta foi mantida. Use a aba Comandos enquanto o PC estiver offline.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(14),
    children: [
      Text(
        'NOVA IA · conversa com contexto',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 6),
      const Text(
        'Converse, planeje e revise textos. As últimas 8 trocas acompanham a pergunta. Histórico só nesta janela; nenhuma ação é executada pelo modelo.',
      ),
      if (models.isNotEmpty)
        DropdownButton<String>(
          isExpanded: true,
          value: model,
          items: models
              .map(
                (m) => DropdownMenuItem(
                  value: m,
                  child: Text(m, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: busy ? null : (v) => setState(() => model = v!),
        ),
      Wrap(
        spacing: 8,
        children: [
          TextButton(
            onPressed: busy || loadingModels ? null : refresh,
            child: const Text('Atualizar modelos'),
          ),
          TextButton(
            onPressed: busy || messages.isEmpty
                ? null
                : () => setState(() {
                    messages.clear();
                    status = 'Nova conversa.';
                  }),
            child: const Text('Nova conversa'),
          ),
        ],
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: includeTasks,
        title: const Text('Incluir minhas tarefas nesta pergunta'),
        subtitle: const Text(
          'Envia até 20 títulos ao Ollama do PC. Notas e arquivos não são enviados.',
        ),
        onChanged: busy ? null : (v) => setState(() => includeTasks = v!),
      ),
      for (final m in messages)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: m['role'] == 'user'
                ? const Color(0xFFEEF2FF)
                : const Color(0xFFF5F7FA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: SelectableText(
            '${m['role'] == 'user' ? "Você" : "NOVA IA"}\n${m['content']}',
          ),
        ),
      if (messages.isEmpty)
        Wrap(
          spacing: 6,
          children: [
            for (final suggestion in [
              'Monte um plano de estudo de 30 minutos',
              'Ajude a organizar meu dia',
              'Revise um texto comigo',
            ])
              ActionChip(
                label: Text(suggestion),
                onPressed: busy
                    ? null
                    : () => setState(() => input.text = suggestion),
              ),
          ],
        ),
      const SizedBox(height: 8),
      TextField(
        controller: input,
        minLines: 2,
        maxLines: 5,
        maxLength: 4000,
        enabled: !busy,
        decoration: const InputDecoration(labelText: 'Mensagem para a NOVA IA'),
      ),
      Wrap(
        spacing: 8,
        children: [
          FilledButton(
            onPressed: busy ? null : submit,
            child: const Text('Enviar mensagem'),
          ),
          if (messages.isNotEmpty)
            TextButton(
              onPressed: busy
                  ? null
                  : () {
                      widget.store.addNote(
                        title: 'Resposta da NOVA IA',
                        body: messages.last['content']!,
                      );
                      setState(() => status = 'Resposta salva no NOVA Notes.');
                    },
              child: const Text('Salvar resposta em nota'),
            ),
        ],
      ),
      if (busy || loadingModels) const LinearProgressIndicator(),
      const SizedBox(height: 8),
      Text(status),
    ],
  );
}
