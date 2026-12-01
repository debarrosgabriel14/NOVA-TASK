import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_task/core/local_repository.dart';
import 'package:nova_task/core/nova_store.dart';
import 'package:nova_task/core/work_file.dart';
import 'package:nova_task/features/work_editors.dart';
import 'package:nova_task/features/network_tools.dart';

void main() {
  testWidgets('Documento recuperado mostra título e item na prévia', (t) async {
    final store = NovaStore(repository: MemoryRepository());
    await store.initialize();
    store.createFile(
      'Documento.md',
      FileKind.document,
      body: '# Projeto NOVA\n- Revisar texto',
    );
    await store.flush();
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: WorkEditor(store, FileKind.document))),
    );
    await t.tap(find.text('Prévia'));
    await t.pumpAndSettle();
    expect(find.text('Projeto NOVA'), findsOneWidget);
    expect(find.text('• Revisar texto'), findsOneWidget);
    store.dispose();
  });
  testWidgets('Guia offline distingue expressão conhecida de texto livre', (
    t,
  ) async {
    final store = NovaStore(repository: MemoryRepository());
    await store.initialize();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NetworkTool(ServiceMode.translate, store)),
      ),
    );
    final field = find.widgetWithText(TextField, 'Texto a traduzir');
    await t.enterText(field, 'Obrigado');
    await t.tap(find.text('Traduzir com o guia offline'));
    await t.pumpAndSettle();
    expect(find.text('Thank you'), findsOneWidget);
    await t.enterText(field, 'Frase sem correspondência');
    await t.tap(find.text('Traduzir com o guia offline'));
    await t.pumpAndSettle();
    expect(find.textContaining('Expressão fora do guia'), findsOneWidget);
    store.dispose();
  });
}
