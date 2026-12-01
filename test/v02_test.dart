import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_task/core/local_repository.dart';
import 'package:nova_task/core/nova_store.dart';
import 'package:nova_task/core/models.dart';
import 'package:nova_task/features/study_tools.dart';

void main() {
  test('Backup 0.1 mantém dados; etapas, prioridade e reagendamento sobrevivem à reabertura', () async {
    final repo = MemoryRepository();
    final s = NovaStore(repository: repo);
    await s.initialize();
    final id = s.addTask('Revisar');
    final event = s.addEvent('Entrega', DateTime(2027, 1, 5), time: '09:30');
    final legacy = jsonDecode(s.exportBackup());
    legacy['tasks'][0].remove('inProgress');
    await s.importBackup(jsonEncode(legacy));
    expect(s.tasks.single.inProgress, false);
    s.setTaskStage(id, done: false, inProgress: true);
    s.changePriority(id, TaskPriority.high);
    s.rescheduleEvent(event, DateTime(2027, 2, 2));
    await s.flush();
    s.dispose();
    final next = NovaStore(repository: repo);
    await next.initialize();
    expect(next.tasks.single.inProgress, true);
    expect(next.tasks.single.priority, TaskPriority.high);
    expect(next.events.single.date, DateTime(2027, 2, 2));
    expect(next.events.single.time, '09:30');
    next.toggleTask(id);
    expect(next.tasks.single.inProgress, false);
    expect(next.tasks.single.done, true);
    await next.flush();
    next.dispose();
  });
  test('Estudos: ano bissexto, conversões e pesos válidos', () {
    expect(daysBetween(DateTime(2028, 2, 28), DateTime(2028, 3, 1)), 2);
    expect(convert(1.5, 'Tempo', 'h', 'min'), 90);
    expect(weightedAverage('7,5;2\n9;1'), 8);
    expect(weightedAverage('7;0'), isNull);
    expect(displayNumber(1000), '1000');
  });
}
