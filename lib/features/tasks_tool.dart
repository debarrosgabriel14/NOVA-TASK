import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/nova_store.dart';
import 'feature_support.dart';

class TasksTool extends StatefulWidget {
  const TasksTool({required this.store, super.key});
  final NovaStore store;
  @override
  State<TasksTool> createState() => _TasksToolState();
}

class _TasksToolState extends State<TasksTool> {
  final _input = TextEditingController();
  int _filter = 0;
  TaskPriority _priority = TaskPriority.normal;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _add() {
    final title = _input.text.trim();
    if (title.isEmpty) return;
    widget.store.addTask(title, priority: _priority);
    _input.clear();
  }

  Future<void> _rename(TaskItem task) async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) => _RenameTaskDialog(title: task.title),
    );
    if (result != null && result.trim().isNotEmpty) {
      widget.store.updateTaskTitle(task.id, result.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasks = widget.store.tasks
        .where(
          (task) => _filter == 0 || (_filter == 1 ? !task.done : task.done),
        )
        .toList();
    final done = widget.store.tasks.where((task) => task.done).length;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FeatureHeading(
            'Minha lista',
            '${widget.store.tasks.length - done} pendentes · $done concluídas',
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    hintText: 'Adicionar uma tarefa...',
                    counterText: '',
                    isDense: true,
                  ),
                  onSubmitted: (_) => _add(),
                ),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<TaskPriority>(
                tooltip: 'Prioridade da nova tarefa',
                initialValue: _priority,
                icon: Icon(
                  Icons.flag_outlined,
                  color: _priority == TaskPriority.high
                      ? Colors.orange.shade800
                      : novaMuted,
                  size: 20,
                ),
                onSelected: (value) => setState(() => _priority = value),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: TaskPriority.normal,
                    child: Text('Prioridade normal'),
                  ),
                  PopupMenuItem(
                    value: TaskPriority.high,
                    child: Text('Prioridade alta'),
                  ),
                  PopupMenuItem(
                    value: TaskPriority.low,
                    child: Text('Prioridade baixa'),
                  ),
                ],
              ),
              IconButton.filled(
                onPressed: _add,
                tooltip: 'Adicionar tarefa',
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final entry in const {
                  0: 'Todas',
                  1: 'Pendentes',
                  2: 'Concluídas',
                }.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        entry.value,
                        style: const TextStyle(fontSize: 11),
                      ),
                      selected: _filter == entry.key,
                      onSelected: (_) => setState(() => _filter = entry.key),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          tasks.isEmpty
              ? FeatureEmpty(
                  icon: Icons.check_circle_outline,
                  title: _filter == 2
                      ? 'Você está começando.'
                      : 'Tudo em ordem por aqui.',
                  message: _filter == 2
                      ? 'As tarefas concluídas aparecerão aqui.'
                      : 'Adicione uma tarefa e transforme uma ideia em próximo passo.',
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    return Container(
                      decoration: BoxDecoration(
                        color: task.done
                            ? const Color(0xFFF7F9FC)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: novaBorder),
                      ),
                      child: Row(
                        children: [
                          Checkbox(
                            value: task.done,
                            onChanged: (_) => widget.store.toggleTask(task.id),
                            semanticLabel: 'Concluir ${task.title}',
                          ),
                          Expanded(
                            child: InkWell(
                              onTap: () => _rename(task),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      task.title,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: task.done ? novaMuted : novaInk,
                                        decoration: task.done
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    if (task.priority == TaskPriority.high &&
                                        !task.done)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 4),
                                        child: Text(
                                          'PRIORIDADE ALTA',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFFB76A11),
                                            letterSpacing: .6,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Opções da tarefa',
                            icon: const Icon(
                              Icons.more_horiz,
                              size: 18,
                              color: novaMuted,
                            ),
                            onSelected: (value) {
                              if (value == 'edit') {
                                _rename(task);
                              } else {
                                widget.store.deleteTask(task.id);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Editar'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Excluir'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}

class _RenameTaskDialog extends StatefulWidget {
  const _RenameTaskDialog({required this.title});
  final String title;
  @override
  State<_RenameTaskDialog> createState() => _RenameTaskDialogState();
}

class _RenameTaskDialogState extends State<_RenameTaskDialog> {
  late final TextEditingController _title;
  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.title);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Editar tarefa'),
    content: TextField(
      controller: _title,
      autofocus: true,
      maxLength: 200,
      decoration: const InputDecoration(labelText: 'O que precisa fazer?'),
      onSubmitted: (value) => Navigator.pop(context, value),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _title.text),
        child: const Text('Salvar'),
      ),
    ],
  );
}
