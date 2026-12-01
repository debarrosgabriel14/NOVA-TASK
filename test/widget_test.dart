import 'package:material_ui/material_ui.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_task/core/focus_controller.dart';
import 'package:nova_task/core/local_repository.dart';
import 'package:nova_task/core/nova_store.dart';
import 'package:nova_task/core/tool_id.dart';
import 'package:nova_task/features/feature_factory.dart';

void main() {
  for (final size in const [Size(300, 196), Size(390, 460)]) {
    for (final tool in ToolId.values) {
      testWidgets(
        '${tool.name} fits ${size.width}x${size.height} at text 1.3',
        (tester) async {
          await tester.binding.setSurfaceSize(size);
          final store = NovaStore(repository: MemoryRepository());
          await store.initialize();
          store.addTask('Revisar meu projeto com uma descrição de teste');
          store.addNote(
            title: 'Ideias do dia',
            body: 'Primeira linha de anotação.\nSegunda linha.',
          );
          store.addEvent('Compromisso de teste', DateTime.now(), time: '14:00');
          await store.flush();
          final focus = FocusController(store);
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('pt', 'BR'),
              supportedLocales: const [Locale('pt', 'BR')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              theme: ThemeData(
                useMaterial3: true,
                inputDecorationTheme: const InputDecorationTheme(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                ),
              ),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.3)),
                child: child!,
              ),
              home: Scaffold(
                body: buildToolContent(
                  tool,
                  store: store,
                  focus: focus,
                  onAssistantReply: (_) {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          focus.dispose();
          await store.flush();
          store.dispose();
          await tester.binding.setSurfaceSize(null);
        },
      );
    }
  }
}
