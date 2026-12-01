import 'package:material_ui/material_ui.dart';

import '../core/nova_store.dart';
import 'feature_support.dart';

const _monthNames = [
  'Janeiro',
  'Fevereiro',
  'Março',
  'Abril',
  'Maio',
  'Junho',
  'Julho',
  'Agosto',
  'Setembro',
  'Outubro',
  'Novembro',
  'Dezembro',
];

class CalendarTool extends StatefulWidget {
  const CalendarTool({required this.store, super.key});
  final NovaStore store;
  @override
  State<CalendarTool> createState() => _CalendarToolState();
}

class _CalendarToolState extends State<CalendarTool> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selected = DateTime(now.year, now.month, now.day);
    _month = DateTime(now.year, now.month);
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  void _moveMonth(int amount) => setState(() {
    _month = DateTime(_month.year, _month.month + amount);
    _selected = _month;
  });

  Future<void> _addEvent() async {
    final result = await showDialog<(String, String?)>(
      context: context,
      builder: (_) => _NewEventDialog(date: _selected),
    );
    if (result != null) {
      widget.store.addEvent(result.$1, _selected, time: result.$2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final offset = _month.weekday - 1;
    final monthDays = DateTime(_month.year, _month.month + 1, 0).day;
    final cells = ((offset + monthDays) / 7).ceil() * 7;
    final events =
        widget.store.events
            .where((event) => _sameDay(event.date, _selected))
            .toList()
          ..sort((a, b) => (a.time ?? '').compareTo(b.time ?? ''));
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_monthNames[_month.month - 1]} ${_month.year}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: novaInk,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _moveMonth(-1),
                tooltip: 'Mês anterior',
                icon: const Icon(Icons.chevron_left, size: 21),
              ),
              IconButton(
                onPressed: () => _moveMonth(1),
                tooltip: 'Próximo mês',
                icon: const Icon(Icons.chevron_right, size: 21),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() {
                final now = DateTime.now();
                _selected = DateTime(now.year, now.month, now.day);
                _month = DateTime(now.year, now.month);
              }),
              icon: const Icon(Icons.today_outlined, size: 15),
              label: const Text('Hoje', style: TextStyle(fontSize: 12)),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final day in const ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'])
                Expanded(
                  child: Center(
                    child: Text(
                      day,
                      style: const TextStyle(
                        color: novaMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 3,
              crossAxisSpacing: 3,
              childAspectRatio: 1.1,
            ),
            itemBuilder: (context, index) {
              final day = index - offset + 1;
              if (day < 1 || day > monthDays) return const SizedBox.shrink();
              final date = DateTime(_month.year, _month.month, day);
              final selected = _sameDay(date, _selected);
              final today = _sameDay(date, DateTime.now());
              final hasEvents = widget.store.events.any(
                (event) => _sameDay(event.date, date),
              );
              return Semantics(
                label:
                    '${shortDate(date)}${hasEvents ? ', com compromissos' : ''}',
                selected: selected,
                button: true,
                child: Material(
                  color: selected
                      ? novaBlue
                      : today
                      ? const Color(0xFFEEF1FF)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _selected = date),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$day',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: selected || today
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: selected ? Colors.white : novaInk,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasEvents
                                ? (selected ? Colors.white : novaBlue)
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const Divider(height: 28, color: novaBorder),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_selected.day} de ${_monthNames[_selected.month - 1].toLowerCase()}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: novaInk,
                  ),
                ),
              ),
              IconButton.filledTonal(
                onPressed: _addEvent,
                tooltip: 'Adicionar compromisso',
                icon: const Icon(Icons.add, size: 18),
              ),
            ],
          ),
          if (events.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Dia livre por enquanto. Reserve um tempo para o que importa.',
                style: TextStyle(color: novaMuted, fontSize: 12, height: 1.5),
              ),
            ),
          for (final event in events)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.only(left: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7FF),
                borderRadius: BorderRadius.circular(12),
                border: const Border(
                  left: BorderSide(color: novaBlue, width: 3),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.time ?? 'Dia inteiro',
                            style: const TextStyle(
                              color: novaBlue,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            event.title,
                            style: const TextStyle(
                              color: novaInk,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      if (await confirmRemoval(
                        context,
                        title: 'Excluir compromisso?',
                        message: 'Remover “${event.title}” do calendário?',
                      )) {
                        widget.store.deleteEvent(event.id);
                      }
                    },
                    tooltip: 'Excluir compromisso',
                    icon: const Icon(Icons.close, color: novaMuted, size: 16),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          const Text(
            'Calendário local · sem notificações ou sincronização',
            style: TextStyle(color: novaMuted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _NewEventDialog extends StatefulWidget {
  const _NewEventDialog({required this.date});
  final DateTime date;
  @override
  State<_NewEventDialog> createState() => _NewEventDialogState();
}

class _NewEventDialogState extends State<_NewEventDialog> {
  final _title = TextEditingController();
  TimeOfDay? _time;
  String? _error;
  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Dê um nome ao compromisso.');
      return;
    }
    final time = _time == null
        ? null
        : '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}';
    Navigator.pop(context, (_title.text.trim(), time));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Novo compromisso'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(shortDate(widget.date), style: const TextStyle(color: novaMuted)),
        const SizedBox(height: 16),
        TextField(
          controller: _title,
          autofocus: true,
          maxLength: 200,
          decoration: InputDecoration(
            labelText: 'Título',
            hintText: 'Ex.: Revisar meu projeto',
            errorText: _error,
          ),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 8),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () async {
                final value = await showTimePicker(
                  context: context,
                  initialTime: _time ?? const TimeOfDay(hour: 9, minute: 0),
                );
                if (value != null && mounted) setState(() => _time = value);
              },
              icon: const Icon(Icons.schedule, size: 18),
              label: Text(
                _time == null
                    ? 'Dia inteiro · escolher horário'
                    : '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}',
              ),
            ),
            if (_time != null)
              IconButton(
                onPressed: () => setState(() => _time = null),
                tooltip: 'Remover horário',
                icon: const Icon(Icons.close, size: 16),
              ),
          ],
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _save, child: const Text('Adicionar')),
    ],
  );
}
