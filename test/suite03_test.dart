import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_task/core/work_file.dart';
import 'package:nova_task/core/calculator_engine.dart';
import 'package:nova_task/core/local_repository.dart';
import 'package:nova_task/core/nova_store.dart';

void main() {
  test('Fórmulas encadeadas, referências vazias e ciclos', () {
    final g = SheetGrid({'A1': '5', 'B1': '=A1*2', 'C1': '=B1+A1+D1'});
    expect(g.value('C1'), '15');
    g.cells['A1'] = '=C1';
    expect(g.value('C1'), '#CICLO');
    g.cells['A1'] = 'abc';
    expect(g.value('B1'), '#VALOR');
  });
  test('Funções científicas e precedência', () {
    final c = CalculatorEngine();
    expect(c.evaluate('sqrt(81)+cos(pi)'), 8);
    expect(c.evaluate('log(100)'), closeTo(2, 0.000001));
    expect(() => c.evaluate('ln(-1)'), throwsFormatException);
  });
  test(
    'Docs, código e planilha sobrevivem ao backup e backups antigos abrem',
    () async {
      final s = NovaStore(repository: MemoryRepository());
      await s.initialize();
      final old = jsonDecode(s.exportBackup())..remove('files');
      await s.importBackup(jsonEncode(old));
      s.createFile('Ideias.md', FileKind.document, body: '# Título');
      s.createFile('main.dart', FileKind.code, body: 'void main() {}');
      s.createFile('Notas.sheet', FileKind.sheet, body: '{"A1":"=2+3"}');
      final original = s.exportBackup();
      final target = NovaStore(repository: MemoryRepository());
      await target.initialize();
      await target.importBackup(original);
      expect(target.files.length, 3);
      final bad = jsonDecode(original);
      bad['files'][2]['body'] = '{"A999":""}';
      await expectLater(
        target.importBackup(jsonEncode(bad)),
        throwsFormatException,
      );
      expect(target.exportBackup(), original);
      await s.flush();
      s.dispose();
      target.dispose();
    },
  );
}
