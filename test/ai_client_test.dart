import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nova_task/core/ai_client.dart';

void main() {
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
