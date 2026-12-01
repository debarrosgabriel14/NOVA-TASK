import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_task/core/focus_controller.dart';
import 'package:nova_task/core/local_repository.dart';
import 'package:nova_task/core/nova_store.dart';
import 'package:nova_task/core/tool_id.dart';
import 'package:nova_task/desktop/window_controller.dart';
import 'package:nova_task/main.dart';

void main() {
  test('Mover, redimensionar, dividir e restaurar dentro dos limites', () {
    final windows = WindowController()..setSize(const Size(1120, 700));
    windows.open(ToolId.tasks);
    windows.open(ToolId.notes);
    windows.move(ToolId.tasks, const Offset(-900, -900));
    expect(windows.find(ToolId.tasks)!.bounds.topLeft, Offset.zero);
    windows.resize(ToolId.tasks, const Offset(4000, 4000));
    expect(windows.find(ToolId.tasks)!.bounds.size, windows.size);
    expect(windows.split(), isTrue);
    expect(
      windows.find(ToolId.tasks)!.bounds.right,
      lessThan(windows.find(ToolId.notes)!.bounds.left),
    );
    windows.minimize(ToolId.notes);
    expect(windows.active, ToolId.tasks);
    windows.open(ToolId.notes);
    expect(windows.active, ToolId.notes);
    windows.close(ToolId.tasks);
    windows.setSize(const Size(350, 420));
    expect(windows.split(), isFalse);
    windows.dispose();
  });
  testWidgets(
    'Cria tarefa, minimiza, restaura e alterna para a tela de celular',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      final store = NovaStore(repository: MemoryRepository());
      await store.initialize();
      final focus = FocusController(store);
      await tester.pumpWidget(NovaApp(store: store, focus: focus));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Adicionar uma tarefa...'),
        'Preparar trabalho',
      );
      await tester.tap(find.byTooltip('Adicionar tarefa'));
      await tester.pumpAndSettle();
      expect(store.tasks.single.title, 'Preparar trabalho');
      await tester.tap(find.byTooltip('Minimizar Tarefas'));
      await tester.pumpAndSettle();
      expect(find.text('Preparar trabalho'), findsNothing);
      await tester.tap(find.byTooltip('Tarefas · minimizada'));
      await tester.pumpAndSettle();
      expect(find.text('Preparar trabalho'), findsOneWidget);
      await tester.binding.setSurfaceSize(const Size(390, 780));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Fechar Tarefas'), findsOneWidget);
      expect(find.byTooltip('Fechar Notas'), findsNothing);
      await tester.tap(find.byTooltip('Abrir ferramentas'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.widgetWithText(ListTile, 'Assistente'),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.widgetWithText(ListTile, 'Assistente'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Fechar Assistente'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await store.flush();
      focus.dispose();
      store.dispose();
      await tester.binding.setSurfaceSize(null);
    },
  );
}
