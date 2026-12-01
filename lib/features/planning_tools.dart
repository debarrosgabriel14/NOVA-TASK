import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/nova_store.dart';

String shortDay(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
String stage(TaskItem t) => t.done
    ? 'Concluídas'
    : t.inProgress
    ? 'Em andamento'
    : 'A fazer';
const stages = ['A fazer', 'Em andamento', 'Concluídas'];

Future<String?> askText(BuildContext context, String label) async {
  String value = '';
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(label),
      content: TextField(
        autofocus: true,
        maxLines: 5,
        onChanged: (s) => value = s,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, value),
          child: const Text('Adicionar'),
        ),
      ],
    ),
  );
}

class BoardTool extends StatefulWidget {
  const BoardTool(this.store, {super.key});
  final NovaStore store;
  @override
  State<BoardTool> createState() => _BoardState();
}

class _BoardState extends State<BoardTool> {
  bool sort = false;
  Future<void> action(TaskItem t, String key) async {
    final s = widget.store;
    if (stages.contains(key)) {
      s.setTaskStage(
        t.id,
        done: key == stages[2],
        inProgress: key == stages[1],
      );
    } else if (key == 'Duplicar') {
      s.addTask(t.title, priority: t.priority);
    } else if (key == 'Agendar no calendário') {
      final date = await chooseDay(context, DateTime.now());
      if (date != null && mounted) {
        s.addEvent(t.title, date);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Compromisso adicionado ao calendário.'),
          ),
        );
      }
    } else {
      s.changePriority(t.id, TaskPriority.values.byName(key));
    }
  }

  Widget lane(String name) {
    final tasks = widget.store.tasks.where((t) => stage(t) == name).toList();
    if (sort) {
      tasks.sort((a, b) {
        final p = b.priority.index.compareTo(a.priority.index);
        return p != 0 ? p : a.createdAt.compareTo(b.createdAt);
      });
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$name · ${tasks.length}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (tasks.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text('Nenhuma tarefa'),
              ),
            for (final t in tasks)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.title),
                subtitle: Text(['Baixa', 'Normal', 'Alta'][t.priority.index]),
                trailing: PopupMenuButton<String>(
                  tooltip: 'Ações: ${t.title}',
                  onSelected: (v) => action(t, v),
                  itemBuilder: (_) => [
                    for (final v in stages.where((x) => x != name))
                      PopupMenuItem(value: v, child: Text('Mover para $v')),
                    for (final p in TaskPriority.values)
                      PopupMenuItem(
                        value: p.name,
                        child: Text(
                          'Prioridade: ${['baixa', 'normal', 'alta'][p.index]}',
                        ),
                      ),
                    for (final v in ['Duplicar', 'Agendar no calendário'])
                      PopupMenuItem(value: v, child: Text(v)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (c, box) => ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Wrap(
          spacing: 8,
          children: [
            ActionChip(
              label: const Text('Adicionar lista'),
              onPressed: () async {
                final value = await askText(context, 'Uma tarefa por linha');
                if (value == null || !context.mounted) return;
                final lines = value
                    .split('\n')
                    .map((x) => x.trim())
                    .where((x) => x.isNotEmpty)
                    .toList();
                if (lines.any((x) => x.length > 240)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Use até 240 caracteres por tarefa.'),
                    ),
                  );
                  return;
                }
                for (final line in lines) {
                  widget.store.addTask(line);
                }
              },
            ),
            FilterChip(
              label: const Text('Ordenar por prioridade'),
              selected: sort,
              onSelected: (v) => setState(() => sort = v),
            ),
          ],
        ),
        if (box.maxWidth >= 760)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final name in stages) Expanded(child: lane(name))],
          )
        else
          ...stages.map(lane),
      ],
    ),
  );
}

Future<DateTime?> chooseDay(BuildContext c, DateTime initial) => showDatePicker(
  context: c,
  initialDate: initial,
  firstDate: DateTime(1900),
  lastDate: DateTime(9999, 12, 31),
);

class SearchTool extends StatefulWidget {
  const SearchTool(this.store, {super.key});
  final NovaStore store;
  @override
  State<SearchTool> createState() => _SearchState();
}

class _SearchState extends State<SearchTool> {
  String query = '';
  String fold(String s) {
    var v = s.toLowerCase();
    const groups = ['áàâã', 'éê', 'í', 'óôõ', 'úü', 'ç'];
    for (var i = 0; i < groups.length; i++) {
      v = v.replaceAll(RegExp('[${groups[i]}]'), 'aeiouc'[i]);
    }
    return v;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final entries = <({String title, String info, String kind})>[
      for (final t in s.tasks) (title: t.title, info: stage(t), kind: 'Tarefa'),
      for (final n in s.notes) (title: n.title, info: n.body, kind: 'Nota'),
      for (final e in s.events)
        (
          title: e.title,
          info: '${shortDay(e.date)} ${e.time ?? ''}',
          kind: 'Compromisso',
        ),
    ];
    final q = fold(query.trim());
    final hits = q.isEmpty
        ? entries.take(0)
        : entries.where((x) => fold('${x.title} ${x.info}').contains(q));
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        TextField(
          decoration: const InputDecoration(
            labelText: 'Buscar tarefas, notas e compromissos',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => query = v),
        ),
        if (q.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text('${hits.length} resultado(s)'),
          ),
        for (final h in hits)
          ListTile(
            title: Text(h.title),
            subtitle: Text(
              '${h.kind} · ${h.info}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => showDialog<void>(
              context: context,
              builder: (c) => AlertDialog(
                title: Text(h.title),
                content: SingleChildScrollView(child: SelectableText(h.info)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Fechar'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class AgendaTool extends StatelessWidget {
  const AgendaTool(this.store, {super.key});
  final NovaStore store;
  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final events = store.events.where((e) => !e.date.isBefore(today)).toList()
      ..sort((a, b) {
        final d = a.date.compareTo(b.date);
        return d != 0 ? d : (a.time ?? '').compareTo(b.time ?? '');
      });
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          'Próximos compromissos',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (events.isEmpty)
          const Text(
            'Adicione um compromisso no Calendário ou agende uma tarefa no Kanban.',
          ),
        for (final e in events)
          ListTile(
            title: Text(e.title),
            subtitle: Text('${shortDay(e.date)} · ${e.time ?? 'Dia inteiro'}'),
            trailing: PopupMenuButton<String>(
              tooltip: 'Alterar compromisso',
              itemBuilder: (_) => [
                for (final v in ['Reagendar', 'Duplicar em outra data'])
                  PopupMenuItem(value: v, child: Text(v)),
              ],
              onSelected: (v) async {
                final date = await chooseDay(context, e.date);
                if (date == null || !context.mounted) return;
                if (v == 'Reagendar') {
                  store.rescheduleEvent(e.id, date);
                } else {
                  store.addEvent(e.title, date, time: e.time);
                }
              },
            ),
          ),
      ],
    );
  }
}
