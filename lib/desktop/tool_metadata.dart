import 'package:material_ui/material_ui.dart';

import '../core/tool_id.dart';

extension ToolMetadata on ToolId {
  String get label => switch (this) {
    ToolId.tasks => 'Tarefas',
    ToolId.notes => 'Notas',
    ToolId.calculator => 'Calculadora',
    ToolId.calendar => 'Calendário',
    ToolId.focus => 'Foco',
    ToolId.assistant => 'Assistente',
  };
  String get caption => switch (this) {
    ToolId.tasks => 'Um passo de cada vez',
    ToolId.notes => 'Espaço para suas ideias',
    ToolId.calculator => 'Contas sem complicação',
    ToolId.calendar => 'Planeje seus próximos dias',
    ToolId.focus => 'Tempo para o que importa',
    ToolId.assistant => 'Comandos locais, sem IA',
  };
  IconData get icon => switch (this) {
    ToolId.tasks => Icons.checklist_rounded,
    ToolId.notes => Icons.edit_note_rounded,
    ToolId.calculator => Icons.calculate_outlined,
    ToolId.calendar => Icons.calendar_month_outlined,
    ToolId.focus => Icons.timelapse_rounded,
    ToolId.assistant => Icons.auto_awesome_outlined,
  };
  Color get color => switch (this) {
    ToolId.tasks => const Color(0xFF4F68DF),
    ToolId.notes => const Color(0xFFB57A2E),
    ToolId.calculator => const Color(0xFF63728C),
    ToolId.calendar => const Color(0xFF9B5EA6),
    ToolId.focus => const Color(0xFF258B79),
    ToolId.assistant => const Color(0xFF6F5BC4),
  };
}
