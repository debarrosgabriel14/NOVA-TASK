import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nova_task/core/ai_client.dart';

void main() {
  test(
    'Cadastro lembrado usa o PC e restaura somente a sessão HTTPS',
    () async {
      var registered = false;
      final service = AiClient(
        origin: Uri.parse('https://nova.example'),
        nativeSession: true,
        client: MockClient((r) async {
          expect(r.url.path, '/api/register');
          expect(jsonDecode(r.body), {
            'username': 'alice',
            'password': 'test-password',
            'remember': true,
          });
          registered = true;
          return http.Response(
            '{}',
            200,
            headers: {
              'set-cookie': 'nova_session=protected-token; Secure; HttpOnly',
            },
          );
        }),
      );
      await service.login(
        'alice',
        'test-password',
        register: true,
        remember: true,
      );
      expect(registered, isTrue);
      final copy = service.copySession();
      service.close();
      expect(copy.sessionCookie, 'nova_session=protected-token');
      expect(
        () => copy.restoreSession('nova_session=bad\r\nCookie: other'),
        throwsFormatException,
      );
      copy.close();
      final insecure = AiClient(
        origin: Uri.parse('http://nova.example'),
        nativeSession: true,
      );
      expect(
        () => insecure.restoreSession('nova_session=protected-token'),
        throwsFormatException,
      );
      insecure.close();
    },
  );
  test(
    'Conversa envia contexto somente quando solicitado e preserva histórico',
    () async {
      final bodies = <Map<String, dynamic>>[];
      final service = AiClient(
        origin: Uri.parse('https://nova.example'),
        client: MockClient((r) async {
          expect(r.url.toString(), 'https://nova.example/api/ai');
          bodies.add(jsonDecode(r.body) as Map<String, dynamic>);
          return http.Response(
            jsonEncode({'response': 'Vamos organizar.'}),
            200,
          );
        }),
      );
      addTearDown(service.close);
      final history = [
        {'role': 'user', 'content': 'Meu plano'},
        {'role': 'assistant', 'content': 'Qual prazo?'},
        {'role': 'user', 'content': 'Amanhã'},
      ];
      expect(await service.chat(history), 'Vamos organizar.');
      expect(bodies.first['messages'], history);
      expect(bodies.first['context'], '');
      await service.chat(history, context: 'Revisar texto');
      expect(bodies.last['context'], 'Revisar texto');
    },
  );
  test('Falhas do servidor não são apresentadas como resposta de IA', () async {
    final service = AiClient(
      origin: Uri.parse('https://nova.example'),
      client: MockClient(
        (_) async =>
            http.Response(jsonEncode({'error': 'Ollama indisponível'}), 503),
      ),
    );
    addTearDown(service.close);
    await expectLater(
      service.chat([
        {'role': 'user', 'content': 'Oi'},
      ]),
      throwsFormatException,
    );
  });
}
