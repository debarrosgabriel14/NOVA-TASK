import 'dart:async';

import 'calculator_engine.dart';
import 'focus_controller.dart';
import 'nova_store.dart';
import 'tool_id.dart';

class AssistantReply {
  const AssistantReply(
    this.message, {
    this.openTools = const [],
    this.split = false,
  });
  final String message;
  final List<ToolId> openTools;
  final bool split;
}

/// Intentionally local and deterministic. A future AI adapter can implement
/// this contract, but must use a server-side secret and explicit allowed actions.
abstract interface class AssistantService {
  FutureOr<AssistantReply> execute(
    String input,
    NovaStore store,
    FocusController focus,
  );
}

class AssistantEngine implements AssistantService {
  static const help =
      'Esta aba executa comandos locais, mesmo offline. Para conversar com Ollama, use Modelo IA.\n\n'
      '• abrir tarefas / notas / calculadora / calendário / foco / kanban / busca / agenda / estudos\n'
      '• dividir notas e calculadora\n'
      '• tarefa Estudar matemática\n'
      '• nota Ideias para meu projeto\n'
      '• foco 25, pausar foco, continuar foco\n'
      '• calcular (12 + 8) × 3\n'
      '• resumo\n\n'
      'Não acesso arquivos externos, internet ou outros aplicativos.';

  @override
  AssistantReply execute(String input, NovaStore store, FocusController focus) {
    final raw = input.trim();
    final command = _normalize(raw);
    if (raw.length > 2000) {
      return const AssistantReply('Use um comando de até 2 mil caracteres.');
    }
    if (command.isEmpty ||
        command == 'ajuda' ||
        command == 'help' ||
        command == 'oi') {
      return const AssistantReply(help);
    }
    if (command == 'resumo') {
      final pending = store.tasks.where((t) => !t.done).length;
      return AssistantReply(
        'Você tem $pending tarefa(s) pendente(s), '
        '${store.notes.length} nota(s) e ${store.events.length} compromisso(s). '
        '${focus.completedSessions} sessão(ões) de foco concluída(s).',
      );
    }
    try {
      if (command == 'pausar foco') {
        focus.pause();
        return const AssistantReply(
          'Timer de foco pausado.',
          openTools: [ToolId.focus],
        );
      }
      if (command == 'continuar foco' || command == 'retomar foco') {
        focus.resume();
        return const AssistantReply(
          'Timer de foco em andamento.',
          openTools: [ToolId.focus],
        );
      }
      final minutes = RegExp(r'^(?:iniciar )?foco\s+(\d+)(?:\s+min(?:utos)?)?$')
          .firstMatch(command);
      if (minutes != null) {
        final value = int.tryParse(minutes.group(1)!);
        if (value == null) {
          return const AssistantReply('Escolha de 1 a 180 minutos.');
        }
        focus.start(minutes: value);
        return AssistantReply(
          'Foco iniciado por $value minutos.',
          openTools: const [ToolId.focus],
        );
      }
      final task = RegExp(
        r'^(?:criar |adicionar )?tarefa\s*:?\s+(.+)$',
        caseSensitive: false,
      ).firstMatch(raw);
      if (task != null) {
        final title = task.group(1)!.trim();
        store.addTask(title);
        return AssistantReply(
          'Tarefa criada: $title',
          openTools: const [ToolId.tasks],
        );
      }
      final note = RegExp(
        r'^(?:criar |adicionar )?nota\s*:?\s+([\s\S]+)$',
        caseSensitive: false,
      ).firstMatch(raw);
      if (note != null) {
        final body = note.group(1)!.trim();
        final line = body.split('\n').first;
        store.addNote(
          title: line.length > 80 ? '${line.substring(0, 77)}…' : line,
          body: body,
        );
        return const AssistantReply('Nota criada.', openTools: [ToolId.notes]);
      }
      final calculation = RegExp(
        r'^(?:calcular|calcule)\s+(.+)$',
        caseSensitive: false,
      ).firstMatch(raw);
      if (calculation != null) {
        final result = CalculatorEngine().evaluate(calculation.group(1)!);
        final display = formatCalculatorResult(result);
        return AssistantReply(
          'Resultado: $display',
          openTools: const [ToolId.calculator],
        );
      }
      if (command.startsWith('dividir ')) {
        final tools = _parseTools(command.substring(8));
        if (tools != null && tools.length == 2 && tools[0] != tools[1]) {
          return AssistantReply(
            'Ferramentas abertas. Em telas largas, ficam lado a lado; '
            'no celular, use a barra de ferramentas para alternar.',
            openTools: tools,
            split: true,
          );
        }
        return const AssistantReply(
          'Use, por exemplo: dividir notas e calculadora.',
        );
      }
      if (command.startsWith('abrir ') || command.startsWith('abra ')) {
        final tools = _parseTools(command.substring(command.indexOf(' ') + 1));
        if (tools != null) {
          return AssistantReply('Ferramenta(s) aberta(s).', openTools: tools);
        }
      }
    } on FormatException catch (error) {
      return AssistantReply(error.message);
    }
    return const AssistantReply(
      'Não reconheci esse comando. Digite “ajuda” para ver '
      'as ações disponíveis. Este MVP não interpreta pedidos com IA.',
    );
  }

  List<ToolId>? _parseTools(String input) {
    final result = <ToolId>[];
    for (final name in input.split(RegExp(r'\s+e\s+|\s*,\s*'))) {
      final tool = const {
        'kanban': ToolId.board,
        'connect': ToolId.connect,
        'translate': ToolId.translate,
        'code': ToolId.code,
        'files': ToolId.files,
        'browser': ToolId.browser,
        'sheets': ToolId.sheets,
        'docs': ToolId.docs,
        'busca': ToolId.search,
        'agenda': ToolId.agenda,
        'estudos': ToolId.study,
        'tasks': ToolId.tasks,
        'notes': ToolId.notes,
        'calc': ToolId.calculator,
        'calendar': ToolId.calendar,
        'focus': ToolId.focus,
        'ai': ToolId.assistant,
        'tarefas': ToolId.tasks,
        'tarefa': ToolId.tasks,
        'notas': ToolId.notes,
        'nota': ToolId.notes,
        'anotacoes': ToolId.notes,
        'calculadora': ToolId.calculator,
        'calendario': ToolId.calendar,
        'foco': ToolId.focus,
        'timer': ToolId.focus,
        'assistente': ToolId.assistant,
      }[name.trim().replaceFirst(RegExp(r'^nova +'), '')];
      if (tool == null) return null;
      if (!result.contains(tool)) result.add(tool);
    }
    return result;
  }

  String _normalize(String value) {
    var result = value.toLowerCase();
    const accents = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'é': 'e',
      'ê': 'e',
      'í': 'i',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ú': 'u',
      'ü': 'u',
      'ç': 'c',
    };
    accents.forEach((from, to) => result = result.replaceAll(from, to));
    return result.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
