import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../core/ai_client.dart';
import '../core/nova_store.dart';
import '../core/web_platform.dart'
    if (dart.library.js_interop) '../core/web_platform_browser.dart';

class ConnectTool extends StatefulWidget {
  const ConnectTool(this.store, {super.key});
  final NovaStore store;
  @override
  State<ConnectTool> createState() => _ConnectState();
}

class _ConnectState extends State<ConnectTool> {
  final address = TextEditingController(text: 'https://nova-task.duckdns.org');
  final user = TextEditingController(), password = TextEditingController();
  bool busy = false;
  String error = '';

  Future<void> connect() async {
    setState(() {
      busy = true;
      error = '';
    });
    AiClient? client;
    try {
      final name = kIsWeb ? webUsername() : user.text.trim().toLowerCase();
      if (kIsWeb) {
        client = AiClient();
      } else {
        final uri = Uri.tryParse(address.text.trim());
        if (uri == null ||
            uri.scheme != 'https' ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty ||
            uri.hasQuery ||
            uri.hasFragment ||
            !(uri.path.isEmpty || uri.path == '/')) {
          throw const FormatException(
            'Informe o endereço do servidor com HTTPS válido.',
          );
        }
        client = AiClient(origin: uri, nativeSession: true);
        await client.login(name, password.text);
      }
      if (!mounted) {
        client.close();
        return;
      }
      await widget.store.sync.connect(client, expectedUsername: name);
      if (mounted) password.clear();
    } on FormatException catch (e) {
      client?.close();
      if (mounted) error = e.message.toString();
    } catch (_) {
      client?.close();
      if (mounted) error = 'Não foi possível acessar o PC. Confira se ele está ligado e se o endereço HTTPS abre neste aparelho.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    address.dispose();
    user.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store.sync,
    builder: (context, _) {
      final sync = widget.store.sync;
      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Text(
            'NOVA Connect · sua conta',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          const Text(
            'Tarefas, notas, documentos, planilhas, código e calendário são sincronizados com a mesma conta no PC. O timer de foco fica em cada aparelho.',
          ),
          const SizedBox(height: 10),
          if (!sync.connected && !kIsWeb) ...[
            const Text(
              'Primeiro crie a conta no NOVA Web do PC em localhost. Depois entre aqui com essa conta. Conectar reúne os dados deste perfil e da conta; versões diferentes do mesmo item são preservadas.',
            ),
            TextField(
              controller: address,
              enabled: !busy,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Servidor NOVA (HTTPS)',
              ),
            ),
            TextField(
              controller: user,
              enabled: !busy,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Usuário do servidor',
              ),
            ),
            TextField(
              controller: password,
              enabled: !busy,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Senha do servidor'),
            ),
          ],
          const SizedBox(height: 10),
          Text(sync.message),
          if (error.isNotEmpty) Text(error),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: busy || sync.busy
                    ? null
                    : sync.connected
                    ? sync.synchronize
                    : connect,
                child: Text(
                  sync.connected ? 'Sincronizar agora' : 'Conectar minha conta',
                ),
              ),
              if (sync.connected)
                TextButton(
                  onPressed: busy || sync.busy ? null : sync.disconnect,
                  child: const Text('Pausar sincronização'),
                ),
            ],
          ),
          if (busy || sync.busy) const LinearProgressIndicator(),
          const SizedBox(height: 14),
          const Text(
            'Com o app aberto e conectado, atualiza a cada 15 segundos. Sem PC ou internet, você continua trabalhando localmente; ao voltar a conexão, as alterações são reunidas. No celular, conecte novamente após fechar ou bloquear o app. A senha do servidor não é salva.',
          ),
          const SizedBox(height: 8),
          const Text(
            'A cópia da conta é guardada no seu PC. Os cofres locais continuam criptografados. Não há sincronização em segundo plano com o app fechado.',
          ),
        ],
      );
    },
  );
}
