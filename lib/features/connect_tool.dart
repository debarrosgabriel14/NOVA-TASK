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
  bool busy = false, creating = false;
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
        await client.login(
          name,
          password.text,
          register: creating,
          remember: true,
        );
      }
      if (!mounted) {
        client.close();
        return;
      }
      await widget.store.sync.connect(client, expectedUsername: name);
      try {
        await widget.store.persistMobileAccount?.call(client, name);
      } catch (_) {
        widget.store.sync.disconnect();
        throw const FormatException(
          'Não foi possível guardar a sessão protegida neste aparelho. A conta no PC e os dados foram preservados.',
        );
      }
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
              'Entre com a conta do PC ou crie uma conta no servidor. Conectar reúne os dados deste perfil e da conta; versões diferentes do mesmo item são preservadas.',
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
            CheckboxListTile(
              value: creating,
              onChanged: busy ? null : (v) => setState(() => creating = v!),
              title: const Text('Criar esta conta no PC'),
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
            'Com o app aberto, atualiza a cada 15 segundos. Sem PC ou internet, os dados continuam locais. Com Manter conectado ativo, a sessão é restaurada ao reabrir o app. Sua senha não é salva.',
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
