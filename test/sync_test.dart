import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nova_task/core/ai_client.dart';
import 'package:nova_task/core/local_repository.dart';
import 'package:nova_task/core/nova_store.dart';
import 'package:nova_task/core/sync_controller.dart';

http.Response reply(String body, int status, {Map<String, String>? headers}) =>
    http.Response.bytes(
      utf8.encode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8', ...?headers},
    );

class FakeAccount {
  Map<String, dynamic>? document;
  int revision = 0;
  bool offline = false, race = false;
  String name = 'gabriel';
  Future<void> Function()? duringUpload;
  final requests = <http.Request>[];

  AiClient client({bool native = false}) => AiClient(
    nativeSession: native,
    origin: Uri.parse('https://nova.example'),
    client: MockClient((request) async {
      requests.add(request);
      if (offline) throw Exception('offline');
      Map<String, dynamic> identity() => {
        'username': name,
        'serverId': 'server-test',
      };
      if (request.url.path == '/api/login') {
        return reply(
          jsonEncode(identity()),
          200,
          headers: {'set-cookie': 'nova_session=abc123; HttpOnly'},
        );
      }
      if (request.url.path == '/api/me') {
        return reply(jsonEncode(identity()), 200);
      }
      if (request.method == 'GET') {
        return reply(
          jsonEncode({
            ...identity(),
            'revision': revision,
            'document': document,
          }),
          200,
        );
      }
      final data = jsonDecode(request.body) as Map;
      if (race) {
        race = false;
        revision++;
      }
      if (data['revision'] != revision || data['username'] != name) {
        return reply('{"error":"Conflito"}', 409);
      }
      document = data['document'] as Map<String, dynamic>;
      revision++;
      await duringUpload?.call();
      return reply(jsonEncode({...identity(), 'revision': revision}), 200);
    }),
  );
}

void main() {
  test(
    'Identificadores não colidem entre aparelhos com o mesmo relógio',
    () async {
      final a = NovaStore(
        repository: MemoryRepository(),
        now: () => DateTime(2026),
      );
      final b = NovaStore(
        repository: MemoryRepository(),
        now: () => DateTime(2026),
      );
      await a.initialize();
      await b.initialize();
      expect(a.addTask('A'), isNot(b.addTask('B')));
      await a.flush();
      await b.flush();
      a.dispose();
      b.dispose();
    },
  );

  test('Ordem visual diferente não provoca reenvio contínuo', () {
    expect(
      sameDocument(
        {
          'tasks': [
            {'id': 'a', 'title': 'A'},
            {'id': 'b', 'title': 'B'},
          ],
        },
        {
          'tasks': [
            {'id': 'b', 'title': 'B'},
            {'id': 'a', 'title': 'A'},
          ],
        },
      ),
      isTrue,
    );
  });

  Future<NovaStore> store([MemoryRepository? repository]) async {
    final s = NovaStore(repository: repository ?? MemoryRepository());
    await s.initialize();
    addTearDown(() async {
      await s.flush();
      s.dispose();
    });
    return s;
  }

  test(
    'Web e celular reúnem itens e preservam exclusões após reabrir',
    () async {
      final account = FakeAccount(), local = MemoryRepository();
      final pc = await store(), mobile = await store(local);
      pc.addTask('Criada no PC');
      final native = account.client(native: true);
      await native.login('gabriel', 'test-only-password');
      await pc.sync.connect(account.client(), expectedUsername: 'gabriel');
      await mobile.sync.connect(native, expectedUsername: 'gabriel');
      expect(mobile.tasks.single.title, 'Criada no PC');
      mobile.addNote(title: 'Anotação no celular');
      await mobile.sync.synchronize();
      await pc.sync.synchronize();
      expect(pc.notes.single.title, 'Anotação no celular');
      expect(
        account.requests.where(
          (r) => r.headers['cookie'] == 'nova_session=abc123',
        ),
        isNotEmpty,
      );
      expect(
        account.requests
            .where((r) => r.method == 'POST' && r.url.path == '/api/workspace')
            .every(
              (r) => !r.body.contains('_sync') && !r.body.contains('password'),
            ),
        isTrue,
      );
      mobile.sync.disconnect();
      final reopened = await store(MemoryRepository(local.document));
      reopened.deleteTask(reopened.tasks.single.id);
      await reopened.sync.connect(
        account.client(),
        expectedUsername: 'gabriel',
      );
      await pc.sync.synchronize();
      expect(pc.tasks, isEmpty);
      expect(pc.notes, hasLength(1));
    },
  );

  test(
    'Offline e corrida de revisão não apagam edições de nenhum lado',
    () async {
      final account = FakeAccount();
      final a = await store(), b = await store();
      await a.sync.connect(account.client(), expectedUsername: 'gabriel');
      await b.sync.connect(account.client(), expectedUsername: 'gabriel');
      account.offline = true;
      a.addTask('Offline A');
      b.addTask('Offline B');
      await a.sync.synchronize();
      expect(a.sync.message, contains('indisponível'));
      account.offline = false;
      account.race = true;
      await b.sync.synchronize();
      await a.sync.synchronize();
      await b.sync.synchronize();
      expect(a.tasks.map((t) => t.title).toSet(), {'Offline A', 'Offline B'});
      expect(b.tasks, hasLength(2));
    },
  );

  test('Conflito simultâneo de nota mantém ambas as versões', () async {
    final account = FakeAccount();
    final a = await store(), b = await store();
    final id = a.addNote(title: 'Plano', body: 'inicial');
    await a.sync.connect(account.client(), expectedUsername: 'gabriel');
    await b.sync.connect(account.client(), expectedUsername: 'gabriel');
    a.updateNote(id, body: 'edição A');
    b.updateNote(id, body: 'edição B');
    await a.sync.synchronize();
    await b.sync.synchronize();
    await a.sync.synchronize();
    expect(a.notes.map((n) => n.body).toSet(), {'edição A', 'edição B'});
    expect(b.notes, hasLength(2));
    expect(a.notes.any((n) => n.title.contains('outra versão')), isTrue);
  });

  test(
    'Alteração durante upload permanece pendente e é enviada depois',
    () async {
      final account = FakeAccount(), s = await store();
      account.duringUpload = () async {
        account.duringUpload = null;
        s.addTask('Criada durante upload');
      };
      await s.sync.connect(account.client(), expectedUsername: 'gabriel');
      expect(s.tasks.single.title, 'Criada durante upload');
      expect(account.document!['tasks'], isEmpty);
      await s.sync.synchronize();
      expect(account.document!['tasks'], hasLength(1));
    },
  );

  test(
    'Conta diferente e documento inválido não alteram o espaço local',
    () async {
      final account = FakeAccount(), s = await store();
      s.addTask('Não perder');
      await s.sync.connect(account.client(), expectedUsername: 'gabriel');
      s.sync.disconnect();
      account.name = 'outra-conta';
      await expectLater(
        s.sync.connect(account.client(), expectedUsername: 'outra-conta'),
        throwsFormatException,
      );
      expect(account.document!['tasks'], hasLength(1));
      account.name = 'gabriel';
      account.document = {
        'schemaVersion': 1,
        'tasks': [
          {'id': 'inválido'},
        ],
        'notes': [],
        'events': [],
        'files': [],
      };
      await s.sync.connect(account.client(), expectedUsername: 'gabriel');
      expect(s.tasks.single.title, 'Não perder');
      expect(s.sync.message, contains('inválid'));
    },
  );

  test('Exclusão concorrente com edição preserva a edição', () async {
    final s = await store();
    final id = s.addNote(title: 'Plano');
    final base = s.sharedDocument();
    s.updateNote(id, body: 'nova edição');
    final edited = s.sharedDocument();
    s.deleteNote(id);
    final merged = mergeDocuments(base, s.sharedDocument(), edited);
    expect((merged['notes'] as List).single['body'], 'nova edição');
  });
}
