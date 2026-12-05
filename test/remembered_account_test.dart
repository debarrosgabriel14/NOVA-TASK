import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:nova_task/core/ai_client.dart';
import 'package:nova_task/core/mobile_vault.dart';
import 'package:nova_task/core/remembered_account.dart';
import 'package:nova_task/features/mobile_gate.dart';
import 'package:nova_task/main.dart';

class MemoryAccount extends RememberedAccount {
  Map<String, dynamic>? data;
  @override
  Future<Map<String, dynamic>?> read() async => data;
  @override
  Future<void> save(Map<String, dynamic> value) async {
    data = Map.of(value);
  }

  @override
  Future<void> clear() async {
    data = null;
  }
}

class UnavailableClient extends AiClient {
  @override
  Future<void> logout() async {}
  UnavailableClient()
    : super(
        origin: Uri.parse('https://nova-task.duckdns.org'),
        nativeSession: true,
      );
  @override
  Future<void> login(
    String username,
    String password, {
    bool register = false,
    bool remember = false,
  }) async {
    throw const ServerException(503, 'PC indisponível.');
  }

  @override
  Future<Map<String, dynamic>> account() async => throw Exception('offline');
  @override
  AiClient copySession() => UnavailableClient()..restoreSession(sessionCookie);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  testWidgets('Falha no PC não cria uma falsa conta local', (tester) async {
    final saved = MemoryAccount();
    await tester.pumpWidget(
      MobileGate(
        accountStorage: saved,
        clientFactory: (_) => UnavailableClient(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Usuário'), 'alice');
    await tester.enterText(
      find.widgetWithText(TextField, 'Senha'),
      'test-password',
    );
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(await MobileVault.accounts(), isEmpty);
    expect(saved.data, isNull);
    expect(find.byType(NovaApp), findsNothing);
    expect(find.textContaining('PC indisponível'), findsOneWidget);
  });

  testWidgets(
    'Reabertura offline usa chave protegida; Sair apaga sessão mas mantém dados',
    (tester) async {
      final saved = MemoryAccount();
      final vault = await tester.runAsync(
        () => MobileVault.unlock('alice', 'test-password', create: true),
      );
      await vault!.write(
        jsonEncode({
          'schemaVersion': 1,
          'tasks': [],
          'notes': [],
          'events': [],
          'files': [],
          'focus': {
            'durationMinutes': 25,
            'remainingSeconds': 1500,
            'isRunning': false,
            'completedSessions': 0,
          },
        }),
      );
      saved.data = {
        'localUsername': 'alice',
        'key': await vault.rememberedKey(),
        'username': 'alice',
        'origin': 'https://nova-task.duckdns.org',
        'cookie': 'nova_session=saved-token',
      };
      vault.lock();
      await tester.pumpWidget(
        MobileGate(
          accountStorage: saved,
          clientFactory: (_) => UnavailableClient(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NovaApp), findsOneWidget);
      expect(find.text('Sair da conta'), findsOneWidget);
      expect(jsonEncode(saved.data), isNot(contains('test-password')));
      await tester.tap(find.text('Sair da conta'));
      await tester.pumpAndSettle();
      expect(saved.data, isNull);
      expect(find.byType(NovaApp), findsNothing);
      expect(
        await SharedPreferencesAsync().getString('${MobileVault.prefix}alice'),
        isNotNull,
      );
      await tester.pumpWidget(
        MobileGate(key: const ValueKey('relaunch'), accountStorage: saved),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NovaApp), findsNothing);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'Chave lembrada não abre cofre de outra pessoa e não altera ciphertext',
    () async {
      final alice = await MobileVault.unlock(
        'alice',
        'test-password',
        create: true,
      );
      final bob = await MobileVault.unlock(
        'bruno',
        'other-password',
        create: true,
      );
      final key = await alice.rememberedKey();
      final original = await SharedPreferencesAsync().getString(
        '${MobileVault.prefix}bruno',
      );
      await expectLater(MobileVault.resume('bruno', key), throwsA(anything));
      expect(
        await SharedPreferencesAsync().getString('${MobileVault.prefix}bruno'),
        original,
      );
      final restored = await MobileVault.resume('alice', key);
      expect(await restored.read(), await alice.read());
      restored.lock();
      alice.lock();
      bob.lock();
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
