import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'ai_chat_tool.dart';

import '../core/assistant_engine.dart';
import '../core/focus_controller.dart';
import '../core/nova_store.dart';
import '../core/tool_id.dart';
import 'assistant_tool.dart';
import 'calculator_tool.dart';
import 'calendar_tool.dart';
import 'focus_tool.dart';
import 'notes_tool.dart';
import 'tasks_tool.dart';
import 'work_editors.dart';
import 'browser_tool.dart';
import 'network_tools.dart';
import '../core/work_file.dart';
import 'planning_tools.dart';
import 'study_tools.dart';

Widget buildToolContent(
  ToolId tool, {
  required NovaStore store,
  required FocusController focus,
  required void Function(AssistantReply) onAssistantReply,
  AssistantService? assistantService,
}) => AnimatedBuilder(
  animation: tool == ToolId.focus ? focus : store,
  builder: (context, _) {
    final content = switch (tool) {
      ToolId.docs => WorkEditor(store, FileKind.document),
      ToolId.code => WorkEditor(store, FileKind.code),
      ToolId.sheets => WorkEditor(store, FileKind.sheet),
      ToolId.files => WorkEditor(store, null),
      ToolId.browser => const BrowserTool(),
      ToolId.translate => NetworkTool(ServiceMode.translate, store),
      ToolId.connect => NetworkTool(ServiceMode.connect, store),
      ToolId.board => BoardTool(store),
      ToolId.search => SearchTool(store),
      ToolId.agenda => AgendaTool(store),
      ToolId.study => const StudyTool(),
      ToolId.tasks => TasksTool(
        store: store,
        key: const ValueKey('tasks-tool'),
      ),
      ToolId.notes => NotesTool(
        store: store,
        key: const ValueKey('notes-tool'),
      ),
      ToolId.calculator => const CalculatorTool(
        key: ValueKey('calculator-tool'),
      ),
      ToolId.calendar => CalendarTool(
        store: store,
        key: const ValueKey('calendar-tool'),
      ),
      ToolId.focus => FocusTool(
        controller: focus,
        key: const ValueKey('focus-tool'),
      ),
      ToolId.assistant => DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const TabBar(
              tabs: [
                Tab(text: 'Comandos'),
                Tab(text: 'Modelo IA'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  AssistantTool(
                    store: store,
                    focus: focus,
                    onReply: onAssistantReply,
                    service: assistantService,
                    key: const ValueKey('assistant-tool'),
                  ),
                  kIsWeb
                      ? AiChatTool(store)
                      : NetworkTool(ServiceMode.ai, store),
                ],
              ),
            ),
          ],
        ),
      ),
    };
    if (tool != ToolId.notes && tool != ToolId.assistant) return content;
    return LayoutBuilder(
      builder: (context, bounds) {
        final minHeight = 340.0 * MediaQuery.textScalerOf(context).scale(1);
        return SingleChildScrollView(
          child: SizedBox(
            height: bounds.maxHeight < minHeight ? minHeight : bounds.maxHeight,
            child: content,
          ),
        );
      },
    );
  },
);
