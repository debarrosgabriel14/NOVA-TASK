import 'package:material_ui/material_ui.dart';

import '../core/ai_client.dart';
import '../core/nova_store.dart';
import 'ai_chat_tool.dart';

class MobileAiTool extends StatefulWidget {
  const MobileAiTool(this.store, {super.key});
  final NovaStore store;
  @override
  State<MobileAiTool> createState() => _MobileAiState();
}

class _MobileAiState extends State<MobileAiTool> {
  final address = TextEditingController(text: 'https://nova-task.duckdns.org');
  final user = TextEditingController(), password = TextEditingController();
  AiClient? session;
  bool busy = false;
  String message = '';
  @override
  void initState() {
    super.initState();
    session = widget.store.mobileClientFactory?.call();
  }

  @override
  void dispose() {
    address.dispose();
    user.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> connect() async {
    if (busy) return;
    final uri = Uri.tryParse(address.text.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !(uri.path.isEmpty || uri.path == '/')) {
      setState(
        () => message = 'Informe a raiz do servidor com HTTPS válido, como https://nova-task.duckdns.org.',
      );
      return;
    }
    if (user.text.trim().isEmpty || password.text.isEmpty) {
      setState(() => message = 'Informe a conta criada no servidor do PC.');
      return;
    }
    setState(() {
      busy = true;
      message = 'Conectando ao servidor do PC…';
    });
    final client = AiClient(origin: uri, nativeSession: true);
    try {
      await client.login(user.text.trim().toLowerCase(), password.text);
      if (!mounted) {
        client.close();
        return;
      }
      password.clear();
      setState(() => session = client);
    } on FormatException catch (e) {
      client.close();
      if (mounted) setState(() => message = e.message.toString());
    } catch (_) {
      client.close();
      if (mounted) {
        setState(
          () => message = 'Servidor inacessível ou certificado HTTPS inválido. As ferramentas e os comandos locais continuam disponíveis.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> disconnect() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await session?.logout();
    } catch (_) {
      /* Local credentials are still discarded. */
    }
    if (mounted) {
      setState(() {
        session = null;
        busy = false;
        message = 'Desconectado do servidor.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    session ??= widget.store.mobileClientFactory?.call();
    if (session != null && widget.store.mobileUsername != null) {
      return AiChatTool(widget.store, client: session);
    }
    if (session != null) {
      return Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: busy ? null : disconnect,
              child: const Text('Desconectar do PC'),
            ),
          ),
          Expanded(child: AiChatTool(widget.store, client: session)),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          'NOVA IA · conectar ao PC',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const Text(
          'Use a conta criada no servidor NOVA do seu PC. Ela é separada do usuário local deste celular. O PC e o Ollama precisam estar ligados.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: address,
          enabled: !busy,
          autocorrect: false,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'Servidor NOVA (HTTPS)'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: user,
          enabled: !busy,
          autocorrect: false,
          decoration: const InputDecoration(labelText: 'Usuário do servidor'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: password,
          enabled: !busy,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          decoration: const InputDecoration(labelText: 'Senha do servidor'),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy ? null : connect,
          child: const Text('Conectar à NOVA IA'),
        ),
        if (busy) const LinearProgressIndicator(),
        if (message.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(message),
          ),
        const SizedBox(height: 12),
        const Text(
          'Sem servidor? Use a aba Comandos para criar tarefas, notas, abrir ferramentas e iniciar o foco. Nenhuma resposta de modelo é simulada. Senha e sessão do servidor não são salvas no aparelho.',
        ),
      ],
    );
  }
}
