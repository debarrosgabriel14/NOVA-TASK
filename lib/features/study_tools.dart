import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'planning_tools.dart';

int daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
double? number(String s) {
  final n = double.tryParse(s.trim().replaceAll(',', '.'));
  return n != null && n.isFinite ? n : null;
}

String displayNumber(double n) => n
    .toStringAsFixed(4)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceFirst(RegExp(r'^$'), '0');
const units = <String, Map<String, double>>{
  'Comprimento': {'m': 1, 'km': 1000, 'cm': 0.01, 'mm': 0.001},
  'Massa': {'g': 1, 'kg': 1000, 'mg': 0.001},
  'Tempo': {'s': 1, 'min': 60, 'h': 3600, 'dia': 86400},
};
double convert(double value, String group, String from, String to) =>
    value * units[group]![from]! / units[group]![to]!;
double? weightedAverage(String input) {
  double total = 0, weights = 0;
  for (final row in input.split('\n').where((r) => r.trim().isNotEmpty)) {
    final p = row.split(';');
    if (p.length != 2) return null;
    final n = number(p.first), w = number(p.last);
    if (n == null || w == null || w <= 0) return null;
    total += n * w;
    weights += w;
  }
  return weights > 0 && (total / weights).isFinite ? total / weights : null;
}

class StudyTool extends StatefulWidget {
  const StudyTool({super.key});
  @override
  State<StudyTool> createState() => _StudyState();
}

class _StudyState extends State<StudyTool> {
  final watch = Stopwatch();
  Timer? ticker;
  final laps = <Duration>[];
  DateTime first = DateTime.now(), last = DateTime.now();
  String group = 'Comprimento', from = 'm', to = 'km', value = '', grades = '';
  @override
  void dispose() {
    ticker?.cancel();
    watch.stop();
    super.dispose();
  }

  String clock(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}.${((d.inMilliseconds % 1000) ~/ 100)}';
  Widget choices(
    String selected,
    Iterable<String> list,
    ValueChanged<String> changed,
  ) => DropdownButton<String>(
    value: selected,
    items: [for (final v in list) DropdownMenuItem(value: v, child: Text(v))],
    onChanged: (v) {
      if (v != null) changed(v);
    },
  );
  @override
  Widget build(BuildContext context) {
    final n = number(value), avg = weightedAverage(grades);
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        ExpansionTile(
          title: const Text('Cronômetro com voltas'),
          children: [
            Text(
              clock(watch.elapsed),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Wrap(
              children: [
                TextButton(
                  onPressed: () => setState(() {
                    if (watch.isRunning) {
                      watch.stop();
                      ticker?.cancel();
                    } else {
                      watch.start();
                      ticker = Timer.periodic(
                        const Duration(milliseconds: 100),
                        (_) => setState(() {}),
                      );
                    }
                  }),
                  child: Text(watch.isRunning ? 'Pausar' : 'Iniciar'),
                ),
                TextButton(
                  onPressed: watch.isRunning
                      ? () => setState(() => laps.add(watch.elapsed))
                      : null,
                  child: const Text('Marcar volta'),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    watch.stop();
                    watch.reset();
                    ticker?.cancel();
                    laps.clear();
                  }),
                  child: const Text('Zerar'),
                ),
              ],
            ),
            for (var i = laps.length - 1; i >= 0; i--)
              Text(
                'Volta ${i + 1} · ${clock(laps[i] - (i == 0 ? Duration.zero : laps[i - 1]))} · total ${clock(laps[i])}',
              ),
          ],
        ),
        ExpansionTile(
          title: const Text('Intervalo entre datas'),
          children: [
            for (final start in [true, false])
              TextButton(
                onPressed: () async {
                  final d = await chooseDay(context, start ? first : last);
                  if (d != null && mounted) {
                    setState(() {
                      if (start) {
                        first = d;
                      } else {
                        last = d;
                      }
                    });
                  }
                },
                child: Text(
                  '${start ? 'Início' : 'Fim'}: ${shortDay(start ? first : last)}',
                ),
              ),
            Text('${daysBetween(first, last)} dia(s)'),
          ],
        ),
        ExpansionTile(
          title: const Text('Conversor de unidades'),
          children: [
            choices(
              group,
              units.keys,
              (v) => setState(() {
                group = v;
                from = units[v]!.keys.first;
                to = units[v]!.keys.elementAt(1);
              }),
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Quantidade'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              onChanged: (v) => setState(() => value = v),
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              children: [
                choices(
                  from,
                  units[group]!.keys,
                  (v) => setState(() => from = v),
                ),
                const Text('para'),
                choices(to, units[group]!.keys, (v) => setState(() => to = v)),
              ],
            ),
            Text(
              n == null
                  ? 'Informe uma quantidade.'
                  : 'Resultado: ${displayNumber(convert(n, group, from, to))} $to',
            ),
          ],
        ),
        ExpansionTile(
          title: const Text('Média ponderada'),
          children: [
            TextField(
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Nota;peso por linha',
                hintText: '8;2\n6;1',
              ),
              onChanged: (v) => setState(() => grades = v),
            ),
            Text(
              avg == null
                  ? 'Use uma nota e um peso positivo por linha.'
                  : 'Média: ${displayNumber(avg)}',
            ),
          ],
        ),
      ],
    );
  }
}
