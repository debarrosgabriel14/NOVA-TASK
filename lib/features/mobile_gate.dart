import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/focus_controller.dart';
import '../core/local_repository.dart';
import '../core/mobile_vault.dart';
import '../core/nova_store.dart';
import '../main.dart';

class MobileGate extends StatefulWidget {
  const MobileGate({super.key});
  @override
  State<MobileGate> createState() => _MobileGateState();
}

class _MobileGateState extends State<MobileGate> {
  final user = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  final prefs = SharedPreferencesAsync();
  NovaStore? store;
  FocusController? focus;
  MobileVault? vault;
  bool busy = false, creating = false, migrate = true;
  String message = '', legacy = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final names = await MobileVault.accounts(preferences: prefs);
      final previous = names.isEmpty
          ? await prefs.getString(PreferencesRepository.storageKey)
          : null;
      if (mounted) {
        setState(() {
          creating = names.isEmpty;
          legacy = previous ?? '';
          if (names.length == 1) user.text = names.single;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = 'Não foi possível ler os perfis locais. Seus dados foram preservados.',
        );
      }
    }
  }

  Future<void> enter() async {
    if (busy) return;
    if (creating && password.text != confirm.text) {
      setState(() => message = 'As senhas precisam ser iguais.');
      return;
    }
    setState(() {
      busy = true;
      message = 'Desbloqueando seus dados…';
    });
    NovaStore? opened;
    MobileVault? unlocked;
    try {
      final name = user.text.trim().toLowerCase();
      final initial = creating && migrate && legacy.isNotEmpty ? legacy : null;
      // Validate the legacy backup before creating or migrating anything.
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
        create: creating,
        initialDocument: initial,
        preferences: prefs,
      );
      opened = NovaStore(repository: unlocked);
      await opened.initialize();
      if (opened.storageError != null) {
        throw FormatException(opened.storageError!);
      }
      if (initial != null) {
        // Remove the plaintext legacy copy only after verifying the new encrypted one.
        if (await unlocked.read() != initial) {
          throw const FormatException('Não foi possível verificar a migração.');
        }
        await prefs.remove(PreferencesRepository.storageKey);
        legacy = '';
      }
      if (!mounted) {
        opened.dispose();
        unlocked.lock();
        return;
      }
      password.clear();
      confirm.clear();
      setState(() {
        vault = unlocked;
        store = opened;
        focus = FocusController(opened!);
        message = '';
      });
    } on FormatException catch (e) {
      opened?.dispose();
      unlocked?.lock();
      if (mounted) setState(() => message = e.message.toString());
    } catch (_) {
      opened?.dispose();
      unlocked?.lock();
      if (mounted) {
        setState(
          () => message = 'Não foi possível abrir o perfil. Os dados existentes foram preservados.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> lock() async {
    if (busy || store == null) return;
    setState(() => busy = true);
    await store!.flush();
    if (!mounted) return;
    if (store!.storageError != null) {
      setState(() => busy = false);
      return;
    }
    focus!.dispose();
    store!.dispose();
    vault!.lock();
    setState(() {
      store = null;
      focus = null;
      vault = null;
      creating = false;
      busy = false;
      message = 'Espaço bloqueado.';
    });
  }

  @override
  void dispose() {
    user.dispose();
    password.dispose();
    confirm.dispose();
    focus?.dispose();
    store?.dispose();
    vault?.lock();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (store != null) {
      return NovaApp(
        store: store!,
        focus: focus!,
        onLock: busy ? null : lock,
        username: vault!.username,
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5069E8)),
        useMaterial3: true,
      ),
      home: Scaffold(
        backgroundColor: const Color(0xFFF1F4FA),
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
                    const SizedBox(height: 10),
                    Text(
                      creating
                          ? 'Crie seu espaço neste aparelho'
                          : 'Entre no seu espaço local',
                      textAlign: TextAlign.center,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'Funciona sem internet e sem o PC ligado. A conexão com o Ollama é opcional, dentro da NOVA IA.',
                      ),
                    ),
                    TextField(
                      controller: user,
                      enabled: !busy,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Usuário local',
                      ),
                    ),
                    TextField(
                      controller: password,
                      enabled: !busy,
                      obscureText: true,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Senha (mínimo 8 caracteres)',
                      ),
                    ),
                    if (creating)
                      TextField(
                        controller: confirm,
                        enabled: !busy,
                        obscureText: true,
                        enableSuggestions: false,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Confirmar senha',
                        ),
                      ),
                    if (creating && legacy.isNotEmpty)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: migrate,
                        onChanged: busy
                            ? null
                            : (v) => setState(() => migrate = v!),
                        title: const Text(
                          'Trazer meus dados da versão anterior',
                        ),
                        subtitle: const Text(
                          'Transfere a cópia antiga para este perfil e a protege com sua senha.',
                        ),
                      ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: busy ? null : enter,
                      child: Text(creating ? 'Criar espaço local' : 'Entrar'),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              creating = !creating;
                              message = '';
                            }),
                      child: Text(
                        creating
                            ? 'Já tenho um usuário neste aparelho'
                            : 'Criar outro usuário local',
                      ),
                    ),
                    if (busy) const LinearProgressIndicator(),
                    if (message.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(message),
                      ),
                    const SizedBox(height: 16),
                    const Text(
                      'A senha protege os dados neste aparelho. Não há recuperação de senha nem sincronização automática. Guarde backups pelo menu Dados e backup.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF61708A)),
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
