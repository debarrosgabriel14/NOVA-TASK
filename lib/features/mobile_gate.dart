import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/ai_client.dart';
import '../core/focus_controller.dart';
import '../core/local_repository.dart';
import '../core/mobile_vault.dart';
import '../core/nova_store.dart';
import '../core/remembered_account.dart';
import '../main.dart';

class MobileGate extends StatefulWidget {
  const MobileGate({super.key, this.accountStorage, this.clientFactory});
  final RememberedAccount? accountStorage;
  final AiClient Function(Uri)? clientFactory;
  @override
  State<MobileGate> createState() => _MobileGateState();
}

class _MobileGateState extends State<MobileGate> with WidgetsBindingObserver {
  final user = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  final address = TextEditingController(text: 'https://nova-task.duckdns.org');
  final prefs = SharedPreferencesAsync();
  late final remembered = widget.accountStorage ?? const RememberedAccount();
  AiClient newClient(Uri uri) =>
      widget.clientFactory?.call(uri) ??
      AiClient(origin: uri, nativeSession: true);
  NovaStore? store;
  FocusController? focus;
  MobileVault? vault;
  AiClient? accountSession;
  String? accountName;
  Timer? retry;
  bool busy = true,
      creating = false,
      offline = false,
      remember = true,
      reconnecting = false;
  String message = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(load());
  }

  Future<void> load() async {
    MobileVault? unlocked;
    NovaStore? opened;
    try {
      final names = await MobileVault.accounts(preferences: prefs);
      if (names.length == 1) user.text = names.single;
      final saved = await remembered.read();
      if (saved != null) {
        unlocked = await MobileVault.resume(
          saved['localUsername'] as String,
          saved['key'] as String,
          preferences: prefs,
        );
        opened = NovaStore(repository: unlocked);
        await opened.initialize();
        if (opened.storageError != null) {
          throw FormatException(opened.storageError!);
        }
        AiClient? client;
        if (saved['cookie'] is String &&
            saved['origin'] is String &&
            saved['username'] is String) {
          client = newClient(serverUri(saved['origin'] as String));
          client.restoreSession(saved['cookie'] as String);
          accountName = saved['username'] as String;
        }
        if (!mounted) {
          opened.dispose();
          unlocked.lock();
          client?.close();
          return;
        }
        attach(opened, unlocked, client);
        user.text = unlocked.username;
      }
    } catch (_) {
      opened?.dispose();
      unlocked?.lock();
      message = 'Entre uma vez para ativar a entrada automática. Seus dados locais foram preservados.';
    } finally {
      if (mounted) {
        setState(() => busy = false);
        unawaited(reconnect());
      }
    }
  }

  Uri serverUri(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !(uri.path.isEmpty || uri.path == '/')) {
      throw const FormatException(
        'Informe a raiz do servidor com HTTPS válido.',
      );
    }
    return uri;
  }

  Future<void> save(
    MobileVault unlocked,
    AiClient? client,
    String? name,
  ) async {
    if (!remember) {
      await remembered.clear();
      return;
    }
    await remembered.save({
      'localUsername': unlocked.username,
      'key': await unlocked.rememberedKey(),
      if (client != null) 'origin': client.origin.origin,
      if (client != null) 'cookie': client.sessionCookie,
      'username': ?name,
    });
  }

  void attach(NovaStore opened, MobileVault unlocked, AiClient? client) {
    store = opened;
    vault = unlocked;
    accountSession = client;
    focus = FocusController(opened);
    opened.mobileUsername = accountName;
    opened.mobileClientFactory = () => accountSession?.copySession();
    opened.persistMobileAccount = (connected, name) async {
      // ConnectTool already validated and pinned the server/account before saving.
      await save(unlocked, connected, name);
      accountSession?.close();
      accountSession = connected.copySession();
      accountName = name;
      opened.mobileUsername = name;
    };
    retry?.cancel();
    retry = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(reconnect()),
    );
    unawaited(reconnect());
  }

  Future<void> reconnect() async {
    final opened = store, session = accountSession, name = accountName;
    if (reconnecting ||
        busy ||
        opened == null ||
        session == null ||
        name == null ||
        opened.sync.connected ||
        opened.sync.paused) {
      return;
    }
    reconnecting = true;
    try {
      await opened.sync.connect(session.copySession(), expectedUsername: name);
    } on ServerException catch (e) {
      if (mounted && identical(store, opened)) {
        opened.sync.reportStatus(
          e.status == 401
              ? 'Sua sessão expirou. Entre novamente em NOVA Connect; a cópia local continua disponível.'
              : e.message.toString(),
        );
        if (e.status == 401) {
          accountSession?.close();
          accountSession = null;
          try {
            await save(vault!, null, null);
          } catch (_) {
            // The expired server token cannot authenticate; keep local data.
          }
        }
      }
    } on FormatException catch (e) {
      if (mounted && identical(store, opened)) {
        opened.sync.reportStatus(e.message.toString());
      }
    } catch (_) {
      if (mounted && identical(store, opened)) {
        opened.sync.reportStatus(
          'PC indisponível. Sua cópia local está aberta; tentaremos reconectar automaticamente.',
        );
      }
    } finally {
      reconnecting = false;
    }
  }

  Future<void> enter() async {
    if (busy) return;
    final name = user.text.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9_.-]{3,32}$').hasMatch(name) ||
        password.text.length < 8 ||
        password.text.length > 128) {
      setState(
        () => message = 'Use um usuário de 3 a 32 letras minúsculas, números, ponto, hífen ou _, e senha de 8 a 128 caracteres.',
      );
      return;
    }
    if (creating && !offline && password.text != confirm.text) {
      setState(() => message = 'As senhas precisam ser iguais.');
      return;
    }
    setState(() {
      busy = true;
      message = offline
          ? 'Abrindo a cópia local…'
          : 'Conectando sua conta no PC…';
    });
    MobileVault? unlocked;
    NovaStore? opened;
    AiClient? client;
    try {
      final names = await MobileVault.accounts(preferences: prefs);
      if (!offline) {
        client = newClient(serverUri(address.text));
        await client.login(
          name,
          password.text,
          register: creating,
          remember: remember,
        );
      }
      // Never replace an existing vault, even when its old password differs.
      final initial = names.isEmpty
          ? await prefs.getString(PreferencesRepository.storageKey)
          : null;
      if (initial != null) {
        final check = NovaStore(repository: MemoryRepository(initial));
        await check.initialize();
        final error = check.storageError;
        check.dispose();
        if (error != null) throw FormatException(error);
      }
      unlocked = await MobileVault.unlock(
        name,
        password.text,
        create: !offline && !names.contains(name),
        initialDocument: initial,
        preferences: prefs,
      );
      opened = NovaStore(repository: unlocked);
      await opened.initialize();
      if (opened.storageError != null) {
        throw FormatException(opened.storageError!);
      }
      if (client != null) {
        await opened.sync.connect(client.copySession(), expectedUsername: name);
      }
      await save(unlocked, client, client == null ? null : name);
      if (initial != null && await unlocked.read() == initial) {
        await prefs.remove(PreferencesRepository.storageKey);
      }
      if (!mounted) {
        opened.dispose();
        unlocked.lock();
        client?.close();
        return;
      }
      accountName = client == null ? null : name;
      attach(opened, unlocked, client);
      password.clear();
      confirm.clear();
      message = '';
    } on FormatException catch (e) {
      opened?.dispose();
      unlocked?.lock();
      client?.close();
      message =
          '${e.message} Se você usava outra senha local, abra o perfil antigo abaixo e conecte sua conta pelo NOVA Connect.';
    } catch (_) {
      opened?.dispose();
      unlocked?.lock();
      client?.close();
      message = 'Não foi possível concluir a entrada. Ligue o PC e o ngrok e aguarde um minuto se a ponte estiver iniciando. Se o armazenamento protegido não estiver disponível, desmarque Manter conectado para entrar nesta sessão.';
    } finally {
      if (mounted) {
        setState(() => busy = false);
        unawaited(reconnect());
      }
    }
  }

  Future<void> signOut() async {
    final opened = store;
    if (busy || opened == null) return;
    setState(() => busy = true);
    await opened.flush();
    if (!mounted) return;
    if (opened.storageError != null) {
      setState(() => busy = false);
      return;
    }
    try {
      await remembered.clear();
    } catch (_) {
      setState(() {
        busy = false;
        message = 'Não foi possível remover a sessão protegida.';
      });
      return;
    }
    retry?.cancel();
    final session = accountSession;
    accountSession = null;
    accountName = null;
    if (session != null) {
      unawaited(
        session.logout().catchError((_) {}).whenComplete(session.close),
      );
    }
    focus!.dispose();
    opened.dispose();
    vault!.lock();
    setState(() {
      store = null;
      focus = null;
      vault = null;
      creating = false;
      offline = false;
      busy = false;
      message = 'Você saiu. Os dados locais foram preservados.';
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(reconnect());
    if (state == AppLifecycleState.paused && store != null) {
      unawaited(store!.flush());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    retry?.cancel();
    user.dispose();
    password.dispose();
    confirm.dispose();
    address.dispose();
    focus?.dispose();
    store?.dispose();
    vault?.lock();
    accountSession?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (store != null) {
      return NovaApp(
        store: store!,
        focus: focus!,
        onLock: busy ? null : signOut,
        username: accountName ?? vault!.username,
        lockLabel: 'Sair da conta',
        accountNotice: message,
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5069E8)),
        useMaterial3: true,
      ),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.layers_rounded,
                      size: 54,
                      color: Color(0xFF5069E8),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'NOVA Task',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      offline
                          ? 'Abrir perfil antigo ou cópia offline'
                          : creating
                          ? 'Criar uma conta no seu PC'
                          : 'Entrar na mesma conta do PC',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      offline
                          ? 'Use o usuário e a senha que protegiam os dados neste aparelho. Depois abra NOVA Connect para vincular sua conta do PC.'
                          : 'A conta é criada no servidor do PC. Após entrar, sua cópia fica disponível neste aparelho mesmo sem internet.',
                    ),
                    if (!offline)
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
                      decoration: InputDecoration(
                        labelText: offline ? 'Usuário local antigo' : 'Usuário',
                      ),
                    ),
                    TextField(
                      controller: password,
                      enabled: !busy,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: const InputDecoration(labelText: 'Senha'),
                    ),
                    if (creating && !offline)
                      TextField(
                        controller: confirm,
                        enabled: !busy,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: const InputDecoration(
                          labelText: 'Confirmar senha',
                        ),
                      ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: remember,
                      onChanged: busy
                          ? null
                          : (v) => setState(() => remember = v!),
                      title: const Text('Manter conectado neste aparelho'),
                      subtitle: const Text(
                        'Abra novamente sem digitar a senha. Use Sair da conta para encerrar.',
                      ),
                    ),
                    FilledButton(
                      onPressed: busy ? null : enter,
                      child: Text(
                        offline
                            ? 'Abrir cópia local'
                            : creating
                            ? 'Criar conta no PC'
                            : 'Entrar',
                      ),
                    ),
                    if (!offline)
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => setState(() {
                                creating = !creating;
                                message = '';
                              }),
                        child: Text(
                          creating ? 'Já tenho conta' : 'Criar conta',
                        ),
                      ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              offline = !offline;
                              creating = false;
                              message = '';
                            }),
                      child: Text(
                        offline
                            ? 'Voltar à conta do PC'
                            : 'Abrir perfil antigo ou usar offline',
                      ),
                    ),
                    if (busy) const LinearProgressIndicator(),
                    if (message.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(message),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
