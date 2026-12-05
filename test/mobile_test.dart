import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nova_task/core/ai_client.dart';
import 'package:nova_task/core/mobile_vault.dart';
import 'package:nova_task/core/nova_store.dart';
import 'package:nova_task/core/local_repository.dart';
import 'package:nova_task/features/mobile_gate.dart';
import 'package:nova_task/core/remembered_account.dart';

class NoSavedAccount extends RememberedAccount {
  @override
  Future<Map<String, dynamic>?> read() async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );
  test(
    'Cofre móvel preserva dados, recusa senha errada e isola usuários',
    () async {
      final prefs = SharedPreferencesAsync();
      final a = await MobileVault.unlock(
        'alice',
        'senha-local-123',
        create: true,
        preferences: prefs,
      );
      final store = NovaStore(repository: a);
      await store.initialize();
      expect(store.storageError, isNull);
      store.addTask('Tarefa privada');
      await store.flush();
      final raw = await prefs.getString('${MobileVault.prefix}alice');
      expect(raw, isNot(contains('Tarefa privada')));
      expect(raw, isNot(contains('senha-local-123')));
      await expectLater(
        MobileVault.unlock('alice', 'senha-incorreta', preferences: prefs),
        throwsFormatException,
      );
      expect(await prefs.getString('${MobileVault.prefix}alice'), raw);
      final reopened = await MobileVault.unlock(
        'alice',
        'senha-local-123',
        preferences: prefs,
      );
      expect(await reopened.read(), contains('Tarefa privada'));
      final b = await MobileVault.unlock(
        'bruno',
        'outra-senha-123',
        create: true,
        preferences: prefs,
      );
      expect(await b.read(), isNot(contains('Tarefa privada')));
      store.dispose();
      a.lock();
      reopened.lock();
      b.lock();
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Migração aceita backup antigo e detecta adulteração do cofre',
    () async {
      final prefs = SharedPreferencesAsync();
      final old = NovaStore(repository: MemoryRepository());
      await old.initialize();
      old.addNote(title: 'Nota antiga', body: 'Preservada');
      final backup = old.exportBackup();
      old.dispose();
      final v = await MobileVault.unlock(
        'migracao',
        'senha-local-123',
        create: true,
        initialDocument: backup,
        preferences: prefs,
      );
      final store = NovaStore(repository: v);
      await store.initialize();
      expect(store.notes.single.title, 'Nota antiga');
      final data = jsonDecode(
        (await prefs.getString('${MobileVault.prefix}migracao'))!,
      ) as Map;
      final box = base64Decode(data['box'] as String);
      box[20] ^= 1;
      data['box'] = base64Encode(box);
      await prefs.setString('${MobileVault.prefix}migracao', jsonEncode(data));
      await expectLater(v.read(), throwsA(anything));
      store.dispose();
      v.lock();
    },
    timeout: const Timeout(Duration(minutes: 1)),
  );
  test('Sessão móvel autentica, envia cookie só à origem e encerra', () async {
    final requests = <http.Request>[];
    final client = AiClient(
      origin: Uri.parse('https://nova.example'),
      nativeSession: true,
      client: MockClient((r) async {
        requests.add(r);
        expect(r.followRedirects, isFalse);
        expect(r.headers['Origin'], 'https://nova.example');
        if (r.url.path == '/api/login') {
          return http.Response(
            '{"username":"alice"}',
            200,
            headers: {
              'set-cookie':
                  'nova_session=test-session; HttpOnly; Secure; Path=/',
            },
          );
        }
        expect(r.headers['Cookie'], 'nova_session=test-session');
        return http.Response(
          r.url.path == '/api/models'
              ? '{"models":["local:1b"]}'
              : '{"ok":true}',
          200,
        );
      }),
    );
    await client.login('alice', 'senha-do-servidor');
    expect(await client.models(), ['local:1b']);
    await client.logout();
    client.close();
    expect(requests.map((r) => r.url.path), [
      '/api/login',
      '/api/models',
      '/api/logout',
    ]);
    expect(requests[1].body, isEmpty);
  });
  test('Login móvel nunca envia senha por HTTP', () async {
    var called = false;
    final client = AiClient(
      origin: Uri.parse('http://nova.example'),
      nativeSession: true,
      client: MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      }),
    );
    await expectLater(
      client.login('alice', 'senha-do-servidor'),
      throwsFormatException,
    );
    expect(called, isFalse);
    client.close();
  });
  testWidgets(
    'Entrada local cabe em celular compacto e permite ver os campos',
    (tester) async {
      tester.view.physicalSize = const Size(390, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MobileGate(accountStorage: NoSavedAccount()));
      await tester.pumpAndSettle();
      expect(find.text('Entrar na mesma conta do PC'), findsOneWidget);
      expect(find.text('Manter conectado neste aparelho'), findsOneWidget);
      await tester.ensureVisible(find.text('Criar conta'));
      await tester.tap(find.text('Criar conta'));
      await tester.pumpAndSettle();
      expect(find.text('Confirmar senha'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
